import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted app settings.
class SettingsProvider extends ChangeNotifier {
  static const String _speechRateKey = 'settings_speech_rate';
  static const String _pitchKey = 'settings_pitch';

  double _speechRate = 0.5;
  double _pitch = 1.0;
  bool _initialized = false;

  double get speechRate => _speechRate;
  double get pitch => _pitch;

  Future<void> initialize() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    _speechRate = prefs.getDouble(_speechRateKey) ?? 0.5;
    _pitch = prefs.getDouble(_pitchKey) ?? 1.0;
    _initialized = true;
    notifyListeners();
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate.clamp(0.1, 1.0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_speechRateKey, _speechRate);
    notifyListeners();
  }

  Future<void> setPitch(double pitch) async {
    _pitch = pitch.clamp(0.5, 2.0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_pitchKey, _pitch);
    notifyListeners();
  }
}
