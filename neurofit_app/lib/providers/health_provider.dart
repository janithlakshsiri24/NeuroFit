import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/biometric_data.dart';
import '../models/readiness_score.dart';
import '../services/health_connect_service.dart';
import '../training/training_store.dart';
import '../utils/readiness_calculator.dart';

enum WearableDemoPreset {
  fitbitProfile('Fitbit Profile',
      hrv: 64, restingHr: 62, sleepHours: 7.4, activeCalories: 320),
  garminRecovery('Garmin Recovery',
      hrv: 42, restingHr: 72, sleepHours: 5.8, activeCalories: 760),
  wearOsHighStrain('Wear OS High Strain',
      hrv: 28, restingHr: 82, sleepHours: 4.7, activeCalories: 1180);

  const WearableDemoPreset(
    this.label, {
    required this.hrv,
    required this.restingHr,
    required this.sleepHours,
    required this.activeCalories,
  });
  final String label;
  final double hrv;
  final int restingHr;
  final double sleepHours;
  final double activeCalories;
}

class HealthProvider extends ChangeNotifier {
  HealthProvider(
      {TrainingStore? trainingStore, HealthConnectService? healthService})
      : _training = trainingStore,
        _healthService = healthService ?? HealthConnectService();

  final HealthConnectService _healthService;

  /// Canonical store for readiness. Readiness previously lived only in the
  /// legacy workout store, so Progress, the weekly recalibration and this
  /// provider each read it from a different place.
  final TrainingStore? _training;
  ReadinessScore? _readinessScore;
  List<BiometricData> _biometricHistory = [];
  List<BiometricData> _hrvSeries = [];
  final List<ReadinessScore> _readinessHistory = [];
  bool _isLoading = false;
  bool _isConnected = false;
  bool _isAvailable = false;
  bool _platformAvailable = false;
  int _grantedHealthPermissions = 0;
  bool _syncEnabled = true;
  bool _healthDataConsent = false;
  String? _activeUserId;
  WearableDemoPreset? _demoPreset;
  bool _simulatedReadiness = false;

  ReadinessScore? get readinessScore => _readinessScore;
  List<BiometricData> get biometricHistory => _biometricHistory;
  List<BiometricData> get hrvSeries => _hrvSeries;
  List<ReadinessScore> get readinessHistory => _readinessHistory;
  bool get isLoading => _isLoading;
  bool get isConnected => _isConnected;
  bool get isAvailableOnDevice => _platformAvailable;
  bool get hasPartialHealthPermissions =>
      _grantedHealthPermissions > 0 &&
      _grantedHealthPermissions < _healthService.requestedPermissionCount;
  bool get syncEnabled => _syncEnabled && _healthDataConsent;
  bool get hasHealthDataConsent => _healthDataConsent;
  WearableDemoPreset? get demoPreset => _demoPreset;
  bool get isSimulatedReadiness => _simulatedReadiness;
  String? get readinessSourceLabel {
    if (_simulatedReadiness && _demoPreset != null) {
      return 'Simulated Demo Data · ${_demoPreset!.label}';
    }
    if (!_isConnected ||
        _healthService.sourceBrands.isEmpty ||
        _readinessScore?.score == null) {
      return null;
    }
    return 'Synced via Health Connect · ${_healthService.sourceBrands.join(', ')}';
  }

  void selectDemoPreset(WearableDemoPreset? preset) {
    _demoPreset = preset;
    _simulatedReadiness = preset != null;
    if (preset == null) {
      _readinessScore = null;
      notifyListeners();
      return;
    }
    final now = DateTime.now();
    _readinessScore = calculateLocalReadiness(
      hrv: preset.hrv,
      restingHr: preset.restingHr,
      sleepHours: preset.sleepHours,
      stress: null,
      activeCalories: preset.activeCalories,
      date: now,
    );
    notifyListeners();
  }

  Future<List<ReadinessScore>> loadReadinessHistory() async {
    final userId = TrainingStore.accountIdFor(_activeUserId ?? _currentUid);
    final stored = await _canonicalReadiness(userId);
    String dayKey(ReadinessScore score) =>
        '${score.date.year}-${score.date.month}-${score.date.day}';
    final byDate = <String, ReadinessScore>{
      for (final score in stored) dayKey(score): score,
      for (final score in _readinessHistory) dayKey(score): score,
      if (_readinessScore != null) dayKey(_readinessScore!): _readinessScore!,
    };
    return byDate.values.toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<List<ReadinessScore>> _canonicalReadiness(String userId) async {
    final training = _training;
    if (training == null) return const [];
    try {
      if (!training.ready || training.uid != userId) {
        await training.initialize(userId);
      }
      return training.readinessHistory();
    } catch (error) {
      debugPrint('Readiness history unavailable: $error');
      return const [];
    }
  }

  String get connectionStatus {
    if (!_platformAvailable) {
      return 'Install or enable Health Connect on this Android device.';
    }
    if (!_healthDataConsent) {
      return 'Health data access is not enabled. Turn on Health Connect sync in Profile.';
    }
    if (!_isAvailable || !_isConnected) {
      return 'Health permissions are not granted. Review them in Profile or Android Health Connect settings.';
    }
    if (_grantedHealthPermissions < _healthService.requestedPermissionCount) {
      return 'Some Health Connect permissions are missing. Grant the signals you want to use in Profile or Android Health Connect settings.';
    }
    if (_readinessScore?.score == null) {
      return 'No recent readiness signals are available.';
    }
    return 'Health data synced';
  }

  Future<void> initialize({String? userId}) async {
    _isLoading = true;
    notifyListeners();

    final uid = userId ?? _currentUid ?? _activeUserId;
    if (_activeUserId != null && _activeUserId != uid) {
      _readinessScore = null;
      _readinessHistory.clear();
      _biometricHistory = [];
      _hrvSeries = [];
    }
    _activeUserId = uid;
    final prefs = await SharedPreferences.getInstance();
    _healthDataConsent = uid != null
        ? prefs.getBool('neurofit_health_data_consent_$uid') ?? false
        : false;

    _platformAvailable = await _healthService.isAvailable();
    _isAvailable = _syncEnabled && _healthDataConsent && _platformAvailable;
    _isConnected = false;
    _grantedHealthPermissions = 0;
    if (_isAvailable) {
      _isConnected = await _healthService.requestPermissions();
      _grantedHealthPermissions = _healthService.grantedPermissionCount;
      if (_isConnected) await refreshReadinessScore();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> setSyncEnabled(bool enabled) async {
    _syncEnabled = enabled;
    if (!enabled) {
      _isConnected = false;
      _isAvailable = false;
      _grantedHealthPermissions = 0;
      _readinessScore = null;
      notifyListeners();
      return;
    }
    await initialize();
  }

  Future<void> setHealthDataConsent(bool accepted,
      {String? userId, bool requestPermissions = true}) async {
    final uid = userId ?? _activeUserId ?? _currentUid;
    _activeUserId = uid;
    if (uid != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('neurofit_health_data_consent_$uid', accepted);
    }
    _healthDataConsent = accepted;
    if (!accepted) {
      _isConnected = false;
      _isAvailable = false;
      _grantedHealthPermissions = 0;
      _readinessScore = null;
      _biometricHistory = [];
      _hrvSeries = [];
      notifyListeners();
      return;
    }
    if (requestPermissions) {
      await initialize(userId: uid);
    } else {
      _isAvailable = false;
      _isConnected = false;
      notifyListeners();
    }
  }

  Future<void> refreshReadinessScore() async {
    if (_simulatedReadiness) return;
    if (!_healthDataConsent) {
      _readinessScore = null;
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();
    try {
      _readinessScore = await _healthService.calculateReadinessScore();
      _simulatedReadiness = false;
      _grantedHealthPermissions = _healthService.grantedPermissionCount;
      _isConnected = _healthService.hasAnyPermission;
      if (_readinessScore?.score != null) {
        final localUserId =
            TrainingStore.accountIdFor(_activeUserId ?? _currentUid);
        final training = _training;
        if (training != null) {
          try {
            if (!training.ready || training.uid != localUserId) {
              await training.initialize(localUserId);
            }
            await training.recordReadiness(_readinessScore!);
            training.autoSync();
          } catch (error) {
            debugPrint('Readiness score could not be stored: $error');
          }
        }
      }
    } catch (_) {
      _readinessScore = null;
    }
    if (_readinessScore?.score != null) _readinessHistory.add(_readinessScore!);
    _isLoading = false;
    notifyListeners();
  }

  String? get _currentUid {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  Future<void> fetchBiometricHistory({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (!_healthDataConsent) {
      _biometricHistory = [];
      _hrvSeries = [];
      notifyListeners();
      return;
    }
    _isLoading = true;
    notifyListeners();

    try {
      _biometricHistory = await _healthService.fetchBiometricData(
        startDate: startDate,
        endDate: endDate,
      );
      _hrvSeries = await _healthService.fetchDailyHrvSeries(
        startDate: startDate,
        endDate: endDate,
      );
      _grantedHealthPermissions = _healthService.grantedPermissionCount;
      _isConnected = _healthService.hasAnyPermission;
    } catch (_) {
      _biometricHistory = [];
      _hrvSeries = [];
    }

    _isLoading = false;
    notifyListeners();
  }
}
