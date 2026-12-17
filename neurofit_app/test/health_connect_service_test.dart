import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:neurofit_app/services/health_connect_service.dart';

void main() {
  test('maps Health Connect source app attribution to brand badges', () {
    expect(HealthConnectService.mapSourceBrand('com.fitbit.FitbitMobile', ''),
        'Fitbit');
    expect(HealthConnectService.mapSourceBrand('com.garmin.android.apps', ''),
        'Garmin');
    expect(
        HealthConnectService.mapSourceBrand('com.sec.android.app.shealth', ''),
        'Samsung Health');
    expect(
        HealthConnectService.mapSourceBrand(
            'com.google.android.apps.fitness', ''),
        'Google Fit');
    expect(HealthConnectService.mapSourceBrand('other.app', 'Unknown'),
        'Health Connect');
  });
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_health');
  final granted = <String>{};
  final requestCalls = <List<String>>[];

  setUp(() {
    granted.clear();
    requestCalls.clear();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'hasPermissions':
          final types = (call.arguments as Map)['types'] as List;
          return types.every((type) => granted.contains(type));
        case 'requestAuthorization':
          final types =
              ((call.arguments as Map)['types'] as List).cast<String>();
          requestCalls.add(types);
          return true;
        default:
          return null;
      }
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('uses existing Health Connect grants without requesting again',
      () async {
    granted
        .addAll(HealthConnectService.readTypes.keys.map((type) => type.name));
    final service = HealthConnectService(health: Health());

    expect(await service.requestPermissions(), isTrue);
    expect(service.hasAllPermissions, isTrue);
    expect(service.grantedPermissionCount, service.requestedPermissionCount);
    expect(requestCalls, isEmpty);
  });

  test('keeps partial grants usable and requests only missing signals',
      () async {
    final hrv = HealthDataType.HEART_RATE_VARIABILITY_RMSSD.name;
    granted.add(hrv);
    final service = HealthConnectService(health: Health());

    expect(await service.requestPermissions(), isTrue);
    expect(service.hasAnyPermission, isTrue);
    expect(service.hasAllPermissions, isFalse);
    expect(service.grantedPermissionCount, 1);
    expect(requestCalls.single, isNot(contains(hrv)));
  });

  test('returns denied when no Health Connect signal permission is granted',
      () async {
    final service = HealthConnectService(health: Health());

    expect(await service.requestPermissions(), isFalse);
    expect(service.hasAnyPermission, isFalse);
    expect(service.grantedPermissionCount, 0);
  });

  test('reports unavailable on unsupported platforms without prompting',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final service = HealthConnectService(health: Health());

    expect(await service.isAvailable(), isFalse);
    expect(await service.requestPermissions(), isFalse);
    expect(requestCalls, isEmpty);
  });

  test('refresh removes permissions revoked during the session', () async {
    granted
        .addAll(HealthConnectService.readTypes.keys.map((type) => type.name));
    final service = HealthConnectService(health: Health());
    expect(await service.refreshPermissions(), isTrue);
    expect(service.hasAllPermissions, isTrue);

    granted.clear();
    expect(await service.refreshPermissions(), isFalse);
    expect(service.grantedPermissionCount, 0);
  });
}
