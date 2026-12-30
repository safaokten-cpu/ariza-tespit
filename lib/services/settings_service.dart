import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService extends ChangeNotifier {
  static const _kThemeMode = 'theme_mode';
  static const _kGeminiModel = 'gemini_model';
  static const _kGeminiApiKey = 'gemini_api_key';
  static const _kOnboardingDone = 'onboarding_done';

  static const String defaultModel = 'gemini-2.5-flash';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(),
  );

  SharedPreferences? _prefs;
  ThemeMode _themeMode = ThemeMode.dark;
  String _geminiModel = defaultModel;
  String _apiKey = '';
  bool _onboardingDone = false;
  bool _loaded = false;

  ThemeMode get themeMode => _themeMode;
  String get geminiModel => _geminiModel;
  String get apiKey => _apiKey;
  bool get hasApiKey => _apiKey.trim().isNotEmpty;
  bool get onboardingDone => _onboardingDone;
  bool get isLoaded => _loaded;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final modeStr = _prefs?.getString(_kThemeMode) ?? 'dark';
    _themeMode = switch (modeStr) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
    _geminiModel = _prefs?.getString(_kGeminiModel) ?? defaultModel;
    _onboardingDone = _prefs?.getBool(_kOnboardingDone) ?? false;
    try {
      _apiKey = await _secureStorage.read(key: _kGeminiApiKey) ?? '';
    } catch (_) {
      _apiKey = _prefs?.getString(_kGeminiApiKey) ?? '';
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> setOnboardingDone(bool value) async {
    _onboardingDone = value;
    await _prefs?.setBool(_kOnboardingDone, value);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _prefs?.setString(_kThemeMode, switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
      ThemeMode.dark => 'dark',
    });
    notifyListeners();
  }

  Future<void> setGeminiModel(String model) async {
    final cleaned = model.trim().isEmpty ? defaultModel : model.trim();
    _geminiModel = cleaned;
    await _prefs?.setString(_kGeminiModel, cleaned);
    notifyListeners();
  }

  Future<void> setApiKey(String key) async {
    final cleaned = key.trim();
    _apiKey = cleaned;
    try {
      if (cleaned.isEmpty) {
        await _secureStorage.delete(key: _kGeminiApiKey);
      } else {
        await _secureStorage.write(key: _kGeminiApiKey, value: cleaned);
      }
    } catch (_) {
      if (cleaned.isEmpty) {
        await _prefs?.remove(_kGeminiApiKey);
      } else {
        await _prefs?.setString(_kGeminiApiKey, cleaned);
      }
    }
    notifyListeners();
  }
}
