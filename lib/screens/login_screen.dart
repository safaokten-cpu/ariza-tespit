import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'data_packs_screen.dart';
import 'home_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.settings,
    required this.auth,
    this.isModal = false,
  });

  final SettingsService settings;
  final AuthService auth;
  final bool isModal;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  int _installedPackCount = 0;

  @override
  void initState() {
    super.initState();
    _refreshPacks();
  }

  Future<void> _refreshPacks() async {
    final counts = await DatabaseService.instance.getInstalledCategoryCounts();
    if (mounted) {
      setState(() {
        _installedPackCount = counts.values.where((c) => c > 0).length;
      });
    }
  }

  Future<void> _goToApp() async {
    await widget.settings.setOnboardingDone(true);
    if (!mounted) return;
    if (widget.isModal) {
      Navigator.of(context).pop(true);
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HomeShell(settings: widget.settings, auth: widget.auth),
        ),
      );
    }
  }

  Future<void> _handleGoogleSignIn() async {
    final ok = await widget.auth.signIn();
    if (!mounted) return;
    if (ok) {
      await _goToApp();
    }
  }

  Future<void> _openDataPacks() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DataPacksScreen()),
    );
    await _refreshPacks();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.auth,
      builder: (context, _) {
        return Scaffold(
          appBar: widget.isModal
              ? AppBar(title: const Text('Google ile Giriş'))
              : null,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Logo ve Başlık
                      Center(
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: scheme.primary.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Icon(
                            Icons.bolt_rounded,
                            size: 40,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Arıza Tespit',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Elektrik & elektronik arızalarda görsel, ses ve metinle adım adım yönlendirme.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Google ile Giriş Kartı (Gemini AI)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.auto_awesome_rounded,
                                    color: scheme.primary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Gemini AI Destekli Analiz',
                                    style:
                                        theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Fotoğraf ve ses kayıtlarını çevrimiçi Gemini AI ile analiz etmek için Google hesabınızla giriş yapın. Giriş yaptığınız hesabın kendi OAuth yetkisi kullanılır.',
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 16),
                              if (widget.auth.isSignedIn) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppTheme.successGreen
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppTheme.successGreen
                                          .withValues(alpha: 0.4),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.verified_user_outlined,
                                        color: AppTheme.successGreen,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              widget.auth.displayName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            Text(
                                              widget.auth.email,
                                              style: theme.textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: _goToApp,
                                  child: const Text('Uygulamaya Devam Et'),
                                ),
                              ] else ...[
                                SizedBox(
                                  height: 50,
                                  child: FilledButton.icon(
                                    onPressed: widget.auth.isLoading
                                        ? null
                                        : _handleGoogleSignIn,
                                    icon: widget.auth.isLoading
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.login_rounded,
                                            size: 20,
                                          ),
                                    label: Text(
                                      widget.auth.isLoading
                                          ? 'Giriş yapılıyor...'
                                          : 'Google ile Giriş Yap',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    style: FilledButton.styleFrom(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              if (widget.auth.lastError != null) ...[
                                const SizedBox(height: 10),
                                Text(
                                  widget.auth.lastError!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.dangerRed,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Çevrimdışı Kullanım Seçeneği (Zorunlu Değil)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.offline_bolt_rounded,
                                    color: AppTheme.safetyAmber,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Giriş Yapmadan Çevrimdışı Çalış',
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _installedPackCount > 0
                                    ? 'Telefonda $_installedPackCount kategori veri paketi yüklü.'
                                    : 'Henüz çevrimdışı veri paketi yüklü değil. İnternetsiz kullanım için kategori paketlerini indirebilirsiniz.',
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _openDataPacks,
                                icon: const Icon(
                                  Icons.download_for_offline_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  _installedPackCount > 0
                                      ? 'Veri Paketlerini Yönet'
                                      : 'Veri Paketlerini Yükle',
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _goToApp,
                                child: const Text('Şimdilik Atla ve Başla'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
