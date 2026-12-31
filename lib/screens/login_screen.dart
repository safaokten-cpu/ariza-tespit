import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'data_packs_screen.dart';
import 'home_shell.dart';
import 'settings_screen.dart';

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
              ? AppBar(title: const Text('Arıza Tespit'))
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

                      // Yapay zeka anahtarı kartı
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Gemini AI Destekli Analiz',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Fotoğraf ve ses analizi için bir Gemini API anahtarı ekleyin. Nasıl alınacağı ekranda anlatılıyor.',
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => SettingsScreen(
                                      settings: widget.settings,
                                      auth: widget.auth,
                                    ),
                                  ),
                                ),
                                icon: const Icon(Icons.key_rounded, size: 20),
                                label: const Text('API Anahtarı Ekle'),
                              ),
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
                                      'İnternetsiz Çalış',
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
