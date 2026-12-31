import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import 'database_service.dart';

class SettingsService extends ChangeNotifier {
  static const _kThemeMode = 'theme_mode';
  static const _kGeminiModel = 'gemini_model';
  static const _kGeminiApiKey = 'gemini_api_key';
  static const _kOnboardingDone = 'onboarding_done';
  static const _kAppLanguage = 'app_language';

  static const String defaultModel = 'gemini-3.8-flash';

  /// Derleme sırasında --dart-define ile verilir; kaynak kodda yazmaz.
  static const String _builtInKey = String.fromEnvironment('GEMINI_API_KEY');

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(),
  );

  SharedPreferences? _prefs;
  ThemeMode _themeMode = ThemeMode.dark;
  AppLanguage _language = AppLanguage.tr;
  String _geminiModel = defaultModel;
  String _apiKey = '';
  bool _onboardingDone = false;
  bool _loaded = false;

  ThemeMode get themeMode => _themeMode;
  AppLanguage get language => _language;
  String get geminiModel => _geminiModel;
  String get userApiKey => _apiKey;
  bool get hasUserApiKey => _apiKey.trim().isNotEmpty;
  String get apiKey => hasUserApiKey ? _apiKey : _builtInKey.trim();
  bool get hasApiKey => apiKey.isNotEmpty;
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
    // Kapatılan eski modeli kayıtlı bırakma.
    if (_geminiModel == 'gemini-2.5-flash') _geminiModel = defaultModel;
    _onboardingDone = _prefs?.getBool(_kOnboardingDone) ?? false;
    final savedLang = _prefs?.getString(_kAppLanguage);
    if (savedLang != null && savedLang.isNotEmpty) {
      _language = AppLanguage.fromCode(savedLang);
    } else {
      final sysCode = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      _language = AppLanguage.fromCode(sysCode);
    }
    AppStrings.setLanguage(_language);
    try {
      _apiKey = await _secureStorage.read(key: _kGeminiApiKey) ?? '';
    } catch (_) {
      _apiKey = _prefs?.getString(_kGeminiApiKey) ?? '';
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage lang) async {
    _language = lang;
    AppStrings.setLanguage(lang);
    await _prefs?.setString(_kAppLanguage, lang.code);
    try {
      await DatabaseService.instance.syncBuiltInPacksForLanguage(lang.code);
    } catch (_) {
      // Safe guard if DB is not initialized yet.
    }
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
