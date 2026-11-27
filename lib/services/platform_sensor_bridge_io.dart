import 'dart:async';
import 'dart:io' show Platform;

import 'package:health/health.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';

class HealthSyncResult {
  const HealthSyncResult({
    required this.authorized,
    required this.statusMessage,
    this.steps = 0,
    this.activeCalories = 0,
    this.totalCalories = 0,
    this.distanceMeters = 0,
    this.flights = 0,
    this.hourlyCalories = const [],
  });

  final bool authorized;
  final String statusMessage;
  final int steps;
  final double activeCalories;
  final double totalCalories;
  final double distanceMeters;
  final double flights;
  final List<double> hourlyCalories;
}

class PlatformSensorBridge {
  final Health _health = Health();
  StreamSubscription<StepCount>? _stepSub;
  StreamSubscription<PedestrianStatus>? _statusSub;

  bool get isMobilePlatform => Platform.isAndroid || Platform.isIOS;

  Future<String> startPedometer({
    required FutureOr<void> Function(int bootSteps) onStepCount,
    required void Function(String status) onPedestrianStatus,
    required void Function(String error) onError,
  }) async {
    if (!isMobilePlatform) {
      return 'Hardware pedometer unavailable on desktop — using simulator fallback';
    }

    try {
      if (Platform.isAndroid) {
        final status = await Permission.activityRecognition.request();
        if (!status.isGranted) {
          return 'Activity recognition permission needed';
        }
      }

      await stopPedometer();
      _stepSub = Pedometer.stepCountStream.listen(
        (event) => onStepCount(event.steps),
        onError: (Object err) => onError('Pedometer unavailable: $err'),
      );
      _statusSub = Pedometer.pedestrianStatusStream.listen(
        (event) => onPedestrianStatus(event.status),
        onError: (_) {},
      );
      return 'On-device pedometer active';
    } catch (e) {
      return 'Sensor init error: $e';
    }
  }

  Future<void> stopPedometer() async {
    await _stepSub?.cancel();
    await _statusSub?.cancel();
    _stepSub = null;
    _statusSub = null;
  }

  Future<HealthSyncResult> syncTodayHealth() async {
    if (!isMobilePlatform) {
      return const HealthSyncResult(
        authorized: false,
        statusMessage: 'Health Connect / HealthKit requires Android or iOS device',
      );
    }

    try {
      await _health.configure();
      final types = <HealthDataType>[
        HealthDataType.STEPS,
        HealthDataType.ACTIVE_ENERGY_BURNED,
        HealthDataType.FLIGHTS_CLIMBED,
        if (Platform.isAndroid) HealthDataType.DISTANCE_DELTA,
        if (Platform.isAndroid) HealthDataType.TOTAL_CALORIES_BURNED,
        if (Platform.isIOS) HealthDataType.DISTANCE_WALKING_RUNNING,
      ];
      final permissions =
          List<HealthDataAccess>.filled(types.length, HealthDataAccess.READ);

      final granted = await _health.requestAuthorization(
        types,
        permissions: permissions,
      );
      if (!granted) {
        return HealthSyncResult(
          authorized: false,
          statusMessage: Platform.isAndroid
              ? 'Health Connect permission not granted'
              : 'Apple Health permission not granted',
        );
      }

      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);
      final steps = await _health.getTotalStepsInInterval(midnight, now);

      final dataPoints = await _health.getHealthDataFromTypes(
        types: types.where((t) => t != HealthDataType.STEPS).toList(),
        startTime: midnight,
        endTime: now,
      );

      double activeKcal = 0;
      double totalKcal = 0;
      double distanceMeters = 0;
      double flights = 0;
      final hourly = List<double>.filled(24, 0);

      for (final point in dataPoints) {
        final val = point.value;
        if (val is! NumericHealthValue) continue;
        final numVal = val.numericValue.toDouble();
        switch (point.type) {
          case HealthDataType.ACTIVE_ENERGY_BURNED:
            activeKcal += numVal;
            final hr = point.dateFrom.hour.clamp(0, 23);
            hourly[hr] += numVal;
            break;
          case HealthDataType.TOTAL_CALORIES_BURNED:
            totalKcal += numVal;
            break;
          case HealthDataType.DISTANCE_DELTA:
          case HealthDataType.DISTANCE_WALKING_RUNNING:
            distanceMeters += numVal;
            break;
          case HealthDataType.FLIGHTS_CLIMBED:
            flights += numVal;
            break;
          default:
            break;
        }
      }

      return HealthSyncResult(
        authorized: true,
        statusMessage: Platform.isAndroid
            ? 'Synced with Google Health Connect'
            : 'Synced with Apple Health',
        steps: steps,
        activeCalories: activeKcal,
        totalCalories: totalKcal,
        distanceMeters: distanceMeters,
        flights: flights,
        hourlyCalories: hourly,
      );
    } catch (e) {
      return HealthSyncResult(
        authorized: false,
        statusMessage: 'Health sync note: $e',
      );
    }
  }
}
