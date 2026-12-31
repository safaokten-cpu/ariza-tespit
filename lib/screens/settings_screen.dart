import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'data_packs_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.auth,
  });

  final SettingsService settings;
  final AuthService auth;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _keyController;
  late final TextEditingController _modelController;
  bool _obscureKey = true;
  Map<String, int> _stats = const {'guides': 0, 'cases': 0, 'resolved': 0};

  @override
  void initState() {
    super.initState();
    _keyController = TextEditingController(text: widget.settings.userApiKey);
    _modelController = TextEditingController(text: widget.settings.geminiModel);
    _loadStats();
  }

  @override
  void dispose() {
    _keyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    final s = await DatabaseService.instance.getStats();
    if (mounted) {
      setState(() => _stats = s);
    }
  }

  static const _keyUrl = 'https://aistudio.google.com/apikey';

  Future<void> _openKeyPage() async {
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(_keyUrl),
          mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok) await _copyKeyUrl();
  }

  Future<void> _copyKeyUrl() async {
    await Clipboard.setData(const ClipboardData(text: _keyUrl));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bağlantı kopyalandı.')),
    );
  }

  Widget _keyHelp() {
    const steps = [
      'Aşağıdaki “Anahtar sayfasını aç” düğmesine basın.',
      'Google (Gmail) hesabınızla giriş yapın. 18 yaşından büyük olmalısınız.',
      'Kullanım koşulları çıkarsa okuyup onaylayın.',
      '“Create API key” (API anahtarı oluştur) yazısına basın. Proje sorarsa hazır olanı seçin veya yeni proje oluşturun.',
      'Oluşan uzun yazının yanındaki kopyala simgesine basın.',
      'Uygulamaya dönün, “Gemini API Anahtarı” kutusuna yapıştırıp Kaydet’e basın.',
    ];
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      leading: const Icon(Icons.help_outline_rounded),
      title: const Text('Yeni Gemini API anahtarı almak için tıkla'),
      children: [
        const Text(
          'API anahtarı, uygulamanın yapay zekayı sizin adınıza kullanmasını sağlayan şifre gibi bir yazıdır.',
        ),
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('${i + 1}. ${steps[i]}'),
          ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _openKeyPage,
          icon: const Icon(Icons.open_in_new_rounded, size: 18),
          label: const Text('Anahtar sayfasını aç'),
        ),
        TextButton(
          onPressed: _copyKeyUrl,
          child: const Text('Bağlantıyı kopyala'),
        ),
        const Text(
          'Ücretsiz kullanımın sınırı vardır. Ücretsiz katmanda gönderdikleriniz Google tarafından ürünlerini geliştirmek için kullanılabilir; özel bilgi göndermeyin. Kart bilgisi eklemeyin, anahtarınızı kimseyle paylaşmayın.',
        ),
      ],
    );
  }

  Future<void> _saveAiSettings() async {
    await widget.settings.setApiKey(_keyController.text);
    await widget.settings.setGeminiModel(_modelController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Gemini ayarları kaydedildi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.auth, widget.settings]),
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Ayarlar')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Çevrimdışı Veri Paketleri
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.download_for_offline_outlined,
                    color: scheme.primary,
                  ),
                  title: const Text(
                    'Çevrimdışı Veri Paketleri',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Yüklü rehber sayısı: ${_stats['guides']}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const DataPacksScreen(),
                      ),
                    );
                    await _loadStats();
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Model ve İsteğe Bağlı API Anahtarı
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.auto_awesome_rounded,
                              color: scheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Gemini Yapay Zeka',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Online analiz için kendi Gemini API anahtarınızı yapıştırıp Kaydet’e basın.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _modelController,
                        decoration: const InputDecoration(
                          labelText: 'Model Adı',
                          hintText: SettingsService.defaultModel,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _keyController,
                        obscureText: _obscureKey,
                        decoration: InputDecoration(
                          labelText: 'Gemini API Anahtarı',
                          hintText: 'Anahtarı buraya yapıştırın',
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscureKey = !_obscureKey),
                            icon: Icon(
                              _obscureKey
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _saveAiSettings,
                              icon: const Icon(Icons.save_outlined, size: 18),
                              label: const Text('Kaydet'),
                            ),
                          ),
                          if (widget.settings.hasUserApiKey) ...[
                            const SizedBox(width: 10),
                            OutlinedButton(
                              onPressed: () async {
                                _keyController.clear();
                                await _saveAiSettings();
                              },
                              child: const Text('Sil'),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      _keyHelp(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Görünüm / Tema
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.palette_outlined, color: scheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Görünüm',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Koyu'),
                            icon: Icon(Icons.dark_mode_outlined),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Açık'),
                            icon: Icon(Icons.light_mode_outlined),
                          ),
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('Sistem'),
                            icon: Icon(Icons.brightness_auto_outlined),
                          ),
                        ],
                        selected: {widget.settings.themeMode},
                        onSelectionChanged: (sel) async {
                          await widget.settings.setThemeMode(sel.first);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Cihaz İçi Veritabanı Özeti
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.storage_rounded, color: scheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Yerel Veritabanı',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _statBox(context, '${_stats['cases']}', 'Kayıt'),
                          const SizedBox(width: 8),
                          _statBox(context, '${_stats['resolved']}', 'Çözülen'),
                          const SizedBox(width: 8),
                          _statBox(context, '${_stats['guides']}', 'Rehber'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.safetyAmber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.safetyAmber.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppTheme.safetyAmber,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Bu uygulama teknik ön teşhis ve kontrol listesi desteği sunar. Elektrik ve yüksek gerilim müdahaleleri yalnızca yetkili personel tarafından ve uygun KKD/LOTO prosedürleriyle yapılmalıdır.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statBox(BuildContext context, String value, String label) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
