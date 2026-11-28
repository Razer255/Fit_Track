import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/daily_activity.dart';
import '../models/user_profile.dart';
import 'platform_sensor_bridge.dart';
import 'storage_service.dart';

class ActivityTrackingService extends ChangeNotifier {
  ActivityTrackingService(this._storage, {PlatformSensorBridge? sensorBridge})
      : _sensorBridge = sensorBridge ?? PlatformSensorBridge() {
    _profile = _storage.loadProfile();
    _activityMap = _storage.loadActivityMap();
    _selectedDate = _dateOnly(DateTime.now());
    if (_profile.simulatorMode && _activityMap.isEmpty) {
      _seedSimulatedWeek();
    }
    _ensureDateExists(_selectedDate);
  }

  final StorageService _storage;
  final PlatformSensorBridge _sensorBridge;

  late UserProfile _profile;
  late Map<String, DailyActivity> _activityMap;
  late DateTime _selectedDate;

  String _pedestrianStatus = 'stopped';
  String _sensorStatusMessage = 'Simulator mode active';
  bool _healthAuthorized = false;
  bool _isSyncingHealth = false;

  UserProfile get profile => _profile;
  DateTime get selectedDate => _selectedDate;
  String get pedestrianStatus => _pedestrianStatus;
  String get sensorStatusMessage => _sensorStatusMessage;
  bool get healthAuthorized => _healthAuthorized;
  bool get isSyncingHealth => _isSyncingHealth;

  DailyActivity get todayActivity =>
      activityForDate(_dateOnly(DateTime.now()));

  DailyActivity get selectedActivity => activityForDate(_selectedDate);

  DailyActivity activityForDate(DateTime date) {
    final key = DailyActivity.formatDateKey(date);
    return _activityMap[key] ??
        DailyActivity.empty(key, restingBmr: _profile.estimatedBmrKcal);
  }

  /// Returns the 7 days (Mon..Sun) of the week containing [selectedDate].
  List<DateTime> get currentWeekDays {
    final mondayOffset = _selectedDate.weekday - DateTime.monday;
    final monday = _selectedDate.subtract(Duration(days: mondayOffset));
    return List<DateTime>.generate(7, (i) => monday.add(Duration(days: i)));
  }

  void selectDate(DateTime date) {
    _selectedDate = _dateOnly(date);
    _ensureDateExists(_selectedDate);
    notifyListeners();
  }

  Future<void> updateProfile(UserProfile updated) async {
    final simulatorToggledOn = !_profile.simulatorMode && updated.simulatorMode;
    _profile = updated;
    await _storage.saveProfile(updated);

    if (simulatorToggledOn) {
      _seedSimulatedWeek(overwriteTodayOnlyIfEmpty: true);
      _sensorStatusMessage = 'Simulator mode active';
      await _sensorBridge.stopPedometer();
    } else if (!updated.simulatorMode) {
      await startLiveSensors();
    }
    notifyListeners();
  }

  /// Logs daily calorie intake (positive KCAL) to the selected day's ring
  /// and hourly intake chart. Ring turns Green once intake >= 80% of target.
  Future<void> logCalorieIntake(int kcal) async {
    if (kcal <= 0) return;
    final key = DailyActivity.formatDateKey(_selectedDate);
    final current = activityForDate(_selectedDate);
    final hour = DateTime.now().hour.clamp(0, 23);

    final nextHourlyIntake = List<double>.from(current.hourlyIntakeCalories);
    nextHourlyIntake[hour] = nextHourlyIntake[hour] + kcal;

    _activityMap[key] = current.copyWith(
      intakeCalories: current.intakeCalories + kcal,
      hourlyIntakeCalories: nextHourlyIntake,
    );
    await _storage.saveActivityMap(_activityMap);
    notifyListeners();
  }

  Future<void> resetIntakeForSelectedDay() async {
    final key = DailyActivity.formatDateKey(_selectedDate);
    final current = activityForDate(_selectedDate);
    _activityMap[key] = current.copyWith(
      intakeCalories: 0,
      hourlyIntakeCalories: List<double>.filled(24, 0),
    );
    await _storage.saveActivityMap(_activityMap);
    notifyListeners();
  }

  Future<void> resetStepsForSelectedDay() async {
    final key = DailyActivity.formatDateKey(_selectedDate);
    final current = activityForDate(_selectedDate);
    _activityMap[key] = current.copyWith(
      steps: 0,
      distanceKm: 0,
      flightsClimbed: 0,
      activeMinutes: 0,
      activeCalories: 0,
      totalCalories: _profile.estimatedBmrKcal,
      hourlyCalories: List<double>.filled(24, 0),
      hourlySteps: List<double>.filled(24, 0),
    );
    await _storage.saveActivityMap(_activityMap);
    notifyListeners();
  }

  Future<void> startLiveSensors() async {
    if (_profile.simulatorMode) {
      _sensorStatusMessage = 'Simulator mode active';
      notifyListeners();
      return;
    }

    _sensorStatusMessage = await _sensorBridge.startPedometer(
      onStepCount: _onPedometerStepCount,
      onPedestrianStatus: (status) {
        _pedestrianStatus = status;
        notifyListeners();
      },
      onError: (err) {
        _sensorStatusMessage = err;
        notifyListeners();
      },
    );
    notifyListeners();
  }

  Future<void> syncWithSystemHealth() async {
    _isSyncingHealth = true;
    notifyListeners();

    try {
      final result = await _sensorBridge.syncTodayHealth();
      _healthAuthorized = result.authorized;
      _sensorStatusMessage = result.statusMessage;
      if (!result.authorized) {
        return;
      }

      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);
      final todayKey = DailyActivity.formatDateKey(midnight);
      final existing = activityForDate(midnight);

      final mergedSteps = math.max(existing.steps, result.steps);
      final computedKcal = result.activeCalories > 0
          ? result.activeCalories.round()
          : (mergedSteps * _profile.kcalPerStep).round();
      final computedDistanceKm = result.distanceMeters > 0
          ? result.distanceMeters / 1000.0
          : (mergedSteps * _profile.strideLengthMeters) / 1000.0;
      final computedTotal = result.totalCalories > 0
          ? result.totalCalories.round()
          : _profile.estimatedBmrKcal + computedKcal;

      final nextHourlySteps = List<double>.from(existing.hourlySteps);
      if (mergedSteps > existing.steps) {
        final hr = now.hour.clamp(0, 23);
        nextHourlySteps[hr] += (mergedSteps - existing.steps);
      }

      _activityMap[todayKey] = existing.copyWith(
        steps: mergedSteps,
        activeCalories: math.max(existing.activeCalories, computedKcal),
        totalCalories: computedTotal,
        distanceKm: math.max(existing.distanceKm, computedDistanceKm),
        flightsClimbed:
            math.max(existing.flightsClimbed, result.flights.round()),
        activeMinutes:
            math.max(existing.activeMinutes, (mergedSteps / 100).round()),
        hourlyCalories: result.activeCalories > 0 &&
                result.hourlyCalories.length == 24
            ? result.hourlyCalories
            : existing.hourlyCalories,
        hourlySteps: nextHourlySteps,
      );
      await _storage.saveActivityMap(_activityMap);
    } finally {
      _isSyncingHealth = false;
      notifyListeners();
    }
  }

  /// Simulator action: adds realistic movement (steps/flights/active burn)
  /// to the currently selected date.
  Future<void> addSimulatedActivity({
    required int stepsToAdd,
    int flightsToAdd = 0,
    int extraActiveMinutes = 0,
  }) async {
    final key = DailyActivity.formatDateKey(_selectedDate);
    final current = activityForDate(_selectedDate);
    final hour = DateTime.now().hour.clamp(0, 23);

    final addedKcal =
        (stepsToAdd * _profile.kcalPerStep) + (flightsToAdd * 3.5);
    final addedDistKm = (stepsToAdd * _profile.strideLengthMeters) / 1000.0;
    final addedMins = extraActiveMinutes > 0
        ? extraActiveMinutes
        : math.max(1, (stepsToAdd / 95).round());

    final nextHourly = List<double>.from(current.hourlyCalories);
    nextHourly[hour] = nextHourly[hour] + addedKcal;

    final nextHourlySteps = List<double>.from(current.hourlySteps);
    nextHourlySteps[hour] = nextHourlySteps[hour] + stepsToAdd;

    final nextActive = current.activeCalories + addedKcal.round();
    _activityMap[key] = current.copyWith(
      steps: current.steps + stepsToAdd,
      activeCalories: nextActive,
      totalCalories: _profile.estimatedBmrKcal + nextActive,
      distanceKm: current.distanceKm + addedDistKm,
      flightsClimbed: current.flightsClimbed + flightsToAdd,
      activeMinutes: current.activeMinutes + addedMins,
      hourlyCalories: nextHourly,
      hourlySteps: nextHourlySteps,
    );
    await _storage.saveActivityMap(_activityMap);
    notifyListeners();
  }

  Future<void> resetSelectedDay() async {
    final key = DailyActivity.formatDateKey(_selectedDate);
    _activityMap[key] = DailyActivity.empty(
      key,
      restingBmr: _profile.estimatedBmrKcal,
    );
    await _storage.saveActivityMap(_activityMap);
    notifyListeners();
  }

  Future<void> _onPedometerStepCount(int bootSteps) async {
    final now = DateTime.now();
    final todayKey = DailyActivity.formatDateKey(now);
    final baseline = _storage.loadPedometerBaseline();

    int baselineBootSteps;
    if (baseline == null ||
        baseline['dateKey'] != todayKey ||
        (baseline['baselineBootSteps'] as int) > bootSteps) {
      baselineBootSteps = bootSteps;
      await _storage.savePedometerBaseline(todayKey, baselineBootSteps);
    } else {
      baselineBootSteps = baseline['baselineBootSteps'] as int;
    }

    final stepsToday = math.max(0, bootSteps - baselineBootSteps);
    final current = activityForDate(now);
    final deltaSteps = math.max(0, stepsToday - current.steps);
    if (deltaSteps == 0 && current.steps > 0) return;

    final hour = now.hour.clamp(0, 23);
    final deltaKcal = deltaSteps * _profile.kcalPerStep;
    final nextHourly = List<double>.from(current.hourlyCalories);
    nextHourly[hour] = nextHourly[hour] + deltaKcal;

    final nextHourlySteps = List<double>.from(current.hourlySteps);
    nextHourlySteps[hour] = nextHourlySteps[hour] + deltaSteps;

    final activeKcal = (stepsToday * _profile.kcalPerStep).round();
    final distanceKm = (stepsToday * _profile.strideLengthMeters) / 1000.0;

    _activityMap[todayKey] = current.copyWith(
      steps: stepsToday,
      activeCalories: math.max(current.activeCalories, activeKcal),
      totalCalories: _profile.estimatedBmrKcal +
          math.max(current.activeCalories, activeKcal),
      distanceKm: math.max(current.distanceKm, distanceKm),
      activeMinutes: math.max(current.activeMinutes, (stepsToday / 100).round()),
      hourlyCalories: nextHourly,
      hourlySteps: nextHourlySteps,
    );
    await _storage.saveActivityMap(_activityMap);
    notifyListeners();
  }

  void _seedSimulatedWeek({bool overwriteTodayOnlyIfEmpty = false}) {
    final now = _dateOnly(DateTime.now());
    final mondayOffset = now.weekday - DateTime.monday;
    final monday = now.subtract(Duration(days: mondayOffset));

    // Mix of >=80% (Green) and <80% (Red) days for both KCAL and Steps;
    // today starts around 64% (Red) for both rings so quick actions flip Green.
    final intakeRatios = <double>[0.90, 0.86, 0.68, 0.95, 0.82, 0.64, 0.88];
    final stepRatios = <double>[0.85, 0.94, 0.62, 1.05, 0.72, 0.88, 0.62];

    for (var i = 0; i < 7; i++) {
      final day = monday.add(Duration(days: i));
      if (day.isAfter(now)) continue;
      final key = DailyActivity.formatDateKey(day);
      if (overwriteTodayOnlyIfEmpty && _activityMap.containsKey(key)) continue;

      final isToday = key == DailyActivity.formatDateKey(now);
      final intakeRatio = isToday ? 0.64 : intakeRatios[i % intakeRatios.length];
      final intakeKcal =
          ((_profile.dailyCalorieGoal * intakeRatio) / 10).round() * 10;

      final stepRatio = isToday ? 0.62 : stepRatios[i % stepRatios.length];
      final steps = (_profile.dailyStepGoal * stepRatio).round();
      final activeKcal = (steps * _profile.kcalPerStep).round();
      final distKm = (steps * _profile.strideLengthMeters) / 1000.0;
      final flights = isToday ? 4 : (4 + i * 2);
      final activeMins = math.max(12, (steps / 98).round());

      final hourlyBurn = List<double>.filled(24, 0);
      final hourlySteps = List<double>.filled(24, 0);
      final hourlyIntake = List<double>.filled(24, 0);
      final mealHours = isToday ? [8, 13, 17] : [8, 13, 17, 20];
      final mealWeights = isToday ? [0.30, 0.42, 0.28] : [0.24, 0.34, 0.14, 0.28];
      for (var m = 0; m < mealHours.length; m++) {
        hourlyIntake[mealHours[m]] =
            (intakeKcal * mealWeights[m]).roundToDouble();
      }

      final activeHours = isToday
          ? [7, 8, 9, 12, 13, 17, 18]
          : [7, 8, 12, 13, 17, 18, 19, 20];
      final burnWeights = [0.08, 0.14, 0.10, 0.16, 0.12, 0.22, 0.18, 0.10];
      for (var h = 0; h < activeHours.length; h++) {
        final hr = activeHours[h];
        if (isToday && hr > DateTime.now().hour && DateTime.now().hour >= 8) {
          continue;
        }
        final w = burnWeights[h % burnWeights.length];
        hourlyBurn[hr] = (activeKcal * w).roundToDouble();
        hourlySteps[hr] = (steps * w).roundToDouble();
      }

      _activityMap[key] = DailyActivity(
        dateKey: key,
        intakeCalories: intakeKcal,
        activeCalories: activeKcal,
        totalCalories: _profile.estimatedBmrKcal + activeKcal,
        steps: steps,
        distanceKm: distKm,
        flightsClimbed: flights,
        activeMinutes: activeMins,
        hourlyCalories: hourlyBurn,
        hourlyIntakeCalories: hourlyIntake,
        hourlySteps: hourlySteps,
      );
    }
    _storage.saveActivityMap(_activityMap);
  }

  void _ensureDateExists(DateTime date) {
    final key = DailyActivity.formatDateKey(date);
    _activityMap.putIfAbsent(
      key,
      () => DailyActivity.empty(key, restingBmr: _profile.estimatedBmrKcal),
    );
  }

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  @override
  void dispose() {
    _sensorBridge.stopPedometer();
    super.dispose();
  }
}
