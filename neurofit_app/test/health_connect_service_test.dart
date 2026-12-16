import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurofit_app/services/health_connect_service.dart';

void main() {
  test('Health Connect reports unavailable on unsupported platforms', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    expect(await HealthConnectService().isAvailable(), isFalse);
  });
}
