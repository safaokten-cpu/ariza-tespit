import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService extends ChangeNotifier {
  AuthService();

  /// OAuth scope requested for Gemini API access using the user's own Google account.
  /// Note: Requires an Android OAuth 2.0 Client ID (package name + SHA-1) and
  /// Generative Language API enabled in Google Cloud Console.
  static const List<String> geminiScopes = [
    'https://www.googleapis.com/auth/generative-language.retriever',
  ];

  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  bool _initialized = false;
  bool _isLoading = false;
  GoogleSignInAccount? _account;
  String? _lastError;

  GoogleSignInAccount? get currentAccount => _account;
  bool get isSignedIn => _account != null;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;
  String get displayName =>
      _account?.displayName ?? _account?.email ?? 'Google Kullanıcısı';
  String get email => _account?.email ?? '';
  String? get photoUrl => _account?.photoUrl;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _googleSignIn.initialize();
      final attempt = _googleSignIn.attemptLightweightAuthentication();
      if (attempt != null) {
        _account = await attempt;
      }
    } catch (e) {
      debugPrint('Google Sign-In init warning: $e');
    }
    notifyListeners();
  }

  Future<bool> signIn() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();

    try {
      await init();
      final account = await _googleSignIn.authenticate(
        scopeHint: geminiScopes,
      );
      _account = account;
      _isLoading = false;
      notifyListeners();
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        _lastError = null;
      } else {
        _lastError = 'Google girişi yapılamadı: ${e.description ?? e.code.name}';
      }
    } catch (e) {
      _lastError =
          'Google girişi sırasında hata oluştu. Google Cloud OAuth/SHA-1 ayarlarının tanımlı olduğundan emin olun.';
      debugPrint('Google Sign-In error: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> signOut() async {
    _isLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      debugPrint('Google Sign-Out error: $e');
    } finally {
      _account = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Returns OAuth Bearer authorization headers for calling Gemini API
  /// under the signed-in Google account.
  Future<Map<String, String>?> getGeminiAuthHeaders({
    bool promptIfNecessary = true,
  }) async {
    final account = _account;
    if (account == null) return null;
    try {
      return await account.authorizationClient.authorizationHeaders(
        geminiScopes,
        promptIfNecessary: promptIfNecessary,
      );
    } catch (e) {
      _lastError = 'Gemini OAuth yetkisi alınamadı: $e';
      notifyListeners();
      return null;
    }
  }
}
