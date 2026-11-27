import 'dart:async';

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
  bool get isMobilePlatform => false;

  Future<String> startPedometer({
    required FutureOr<void> Function(int bootSteps) onStepCount,
    required void Function(String status) onPedestrianStatus,
    required void Function(String error) onError,
  }) async {
    return 'Web preview active — use Simulator controls on Summary tab';
  }

  Future<void> stopPedometer() async {}

  Future<HealthSyncResult> syncTodayHealth() async {
    return const HealthSyncResult(
      authorized: false,
      statusMessage: 'Health Connect / Apple Health requires Android or iOS',
    );
  }
}
