import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HabitProvider extends ChangeNotifier {
  static const String _keyStreak = 'nf_habit_streak';
  static const String _keyBestStreak = 'nf_habit_best_streak';
  static const String _keyLastActiveDate = 'nf_habit_last_active_date';
  static const String _keyWaterMl = 'nf_habit_water_ml';
  static const String _keyWaterDate = 'nf_habit_water_date';
  static const String _keyMobilityDone = 'nf_habit_mobility_done';
  static const String _keyMobilityDate = 'nf_habit_mobility_date';
  static const String _keySleepHours = 'nf_habit_sleep_hours';

  int _currentStreak = 5;
  int _bestStreak = 12;
  int _waterMl = 2250;
  final int _waterGoalMl = 3000;
  bool _mobilityDone = false;
  double _sleepHours = 7.5;
  final double _sleepGoalHours = 8.0;
  final Set<int> _activeWeekdays = {1, 2, 3, 5}; // 1=Mon .. 7=Sun

  int get currentStreak => _currentStreak;
  int get bestStreak => _bestStreak;
  int get waterMl => _waterMl;
  int get waterGoalMl => _waterGoalMl;
  double get waterProgress => (_waterMl / _waterGoalMl).clamp(0.0, 1.0);
  bool get mobilityDone => _mobilityDone;
  double get sleepHours => _sleepHours;
  double get sleepGoalHours => _sleepGoalHours;
  double get sleepProgress => (_sleepHours / _sleepGoalHours).clamp(0.0, 1.0);
  Set<int> get activeWeekdays => _activeWeekdays;

  HabitProvider() {
    _loadFromPrefs();
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = _dateString(DateTime.now());

      _currentStreak = prefs.getInt(_keyStreak) ?? 5;
      _bestStreak = prefs.getInt(_keyBestStreak) ?? 12;

      final waterDate = prefs.getString(_keyWaterDate);
      if (waterDate == todayStr) {
        _waterMl = prefs.getInt(_keyWaterMl) ?? 2250;
      } else {
        _waterMl = 0;
      }

      final mobilityDate = prefs.getString(_keyMobilityDate);
      if (mobilityDate == todayStr) {
        _mobilityDone = prefs.getBool(_keyMobilityDone) ?? false;
      } else {
        _mobilityDone = false;
      }

      _sleepHours = prefs.getDouble(_keySleepHours) ?? 7.5;

      final currentWeekday = DateTime.now().weekday;
      _activeWeekdays.add(currentWeekday);

      notifyListeners();
    } catch (_) {
      // Keep sensible in-memory defaults
    }
  }

  Future<void> addWater([int ml = 250]) async {
    _waterMl = (_waterMl + ml).clamp(0, 5000);
    _checkStreak();
    notifyListeners();
    _saveToPrefs();
  }

  Future<void> resetWater() async {
    _waterMl = 0;
    notifyListeners();
    _saveToPrefs();
  }

  Future<void> toggleMobility() async {
    _mobilityDone = !_mobilityDone;
    _checkStreak();
    notifyListeners();
    _saveToPrefs();
  }

  Future<void> setSleep(double hours) async {
    _sleepHours = hours.clamp(0.0, 16.0);
    notifyListeners();
    _saveToPrefs();
  }

  void recordWorkoutCompletion() {
    final currentWeekday = DateTime.now().weekday;
    _activeWeekdays.add(currentWeekday);
    _checkStreak(forceIncrement: true);
    notifyListeners();
    _saveToPrefs();
  }

  void _checkStreak({bool forceIncrement = false}) {
    final currentWeekday = DateTime.now().weekday;
    _activeWeekdays.add(currentWeekday);

    if (forceIncrement) {
      _currentStreak++;
      if (_currentStreak > _bestStreak) {
        _bestStreak = _currentStreak;
      }
    }
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = _dateString(DateTime.now());

      await prefs.setInt(_keyStreak, _currentStreak);
      await prefs.setInt(_keyBestStreak, _bestStreak);
      await prefs.setString(_keyLastActiveDate, todayStr);
      await prefs.setInt(_keyWaterMl, _waterMl);
      await prefs.setString(_keyWaterDate, todayStr);
      await prefs.setBool(_keyMobilityDone, _mobilityDone);
      await prefs.setString(_keyMobilityDate, todayStr);
      await prefs.setDouble(_keySleepHours, _sleepHours);
    } catch (_) {}
  }

  String _dateString(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}
