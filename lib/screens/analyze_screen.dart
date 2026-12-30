import 'package:flutter/material.dart';

import '../models/troubleshooting_case.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/diagnosis_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/media_picker_section.dart';
import 'case_checklist_screen.dart';
import 'data_packs_screen.dart';
import 'login_screen.dart';
import 'settings_screen.dart';

class AnalyzeScreen extends StatefulWidget {
  const AnalyzeScreen({
    super.key,
    required this.settings,
    required this.auth,
    required this.onCaseCreated,
  });

  final SettingsService settings;
  final AuthService auth;
  final VoidCallback onCaseCreated;

  @override
  State<AnalyzeScreen> createState() => _AnalyzeScreenState();
}

class _AnalyzeScreenState extends State<AnalyzeScreen> {
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _tagController = TextEditingController();
  List<String> _imagePaths = [];
  List<String> _recentTags = [];
  String? _audioPath;
  bool _isAnalyzing = false;
  int _installedPackCount = 0;

  static const _quickExamples = [
    '3 fazlı asenkron yıldız/üçgen bağlantılı motor çalışmıyor',
    '3 faz motor çok amper çekiyor, termik röle atıyor',
    'Kontaktör A2 ucu kontrol, bobin çekmiyor veya zırıldıyor',
    'Kaçak akım rölesi (RCD) kaldırınca hemen atıyor',
  ];

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  @override
  void dispose() {
    _descController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _refreshStatus() async {
    final counts = await DatabaseService.instance.getInstalledCategoryCounts();
    final tags = await DatabaseService.instance.getRecentEquipmentTags();
    if (mounted) {
      setState(() {
        _installedPackCount = counts.values.where((c) => c > 0).length;
        _recentTags = tags;
      });
    }
  }

  Future<void> _openLogin() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          settings: widget.settings,
          auth: widget.auth,
          isModal: true,
        ),
      ),
    );
    await _refreshStatus();
    if (mounted) setState(() {});
  }

  Future<void> _openDataPacks() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DataPacksScreen()),
    );
    await _refreshStatus();
    widget.onCaseCreated();
  }

  Future<void> _showAuthOrPackPrompt(String message) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.cloud_off_rounded, color: AppTheme.safetyAmber),
            SizedBox(width: 8),
            Expanded(child: Text('Veri Paketi veya Giriş Gerekli')),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _openDataPacks();
            },
            child: const Text('Veri Paketi Yükle'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              _openLogin();
            },
            icon: const Icon(Icons.login_rounded, size: 18),
            label: const Text('Google ile Giriş'),
          ),
        ],
      ),
    );
  }

  Future<void> _analyze() async {
    final text = _descController.text.trim();
    if (text.isEmpty && _imagePaths.isEmpty && _audioPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen bir görsel ekleyin veya arıza durumunu yazın.'),
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isAnalyzing = true);

    try {
      final service = DiagnosisService(widget.settings, widget.auth);
      final effectiveText =
          text.isEmpty ? 'Eklenen görsel/ses üzerinden arıza tespiti' : text;
      final payload = await service.analyzeIssue(
        description: effectiveText,
        imagePaths: _imagePaths,
        audioPath: _audioPath,
        round: 1,
      );

      final now = DateTime.now();
      final newCase = TroubleshootingCase(
        title: payload.title,
        probableFault: payload.probableFault,
        riskLevel: payload.riskLevel,
        safetyAlert: payload.safetyAlert,
        summary: payload.summary,
        mediaNotes: payload.mediaNotes,
        userDescription: effectiveText,
        imagePaths: _imagePaths,
        equipmentTag: _tagController.text.trim(),
        audioPath: _audioPath,
        mode: payload.mode,
        status: CaseStatus.open,
        steps: payload.steps,
        rounds: [
          FollowUpRound(
            round: 1,
            createdAt: now,
            userFeedback: effectiveText,
            imagePaths: _imagePaths,
            audioPath: _audioPath,
            mode: payload.mode,
            summary: payload.summary,
          ),
        ],
        recommendedTools: payload.recommendedTools,
        createdAt: now,
        updatedAt: now,
      );

      final insertedId = await DatabaseService.instance.insertCase(newCase);
      final savedCase = newCase.copyWith(id: insertedId);
      widget.onCaseCreated();
      await _refreshStatus();

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CaseChecklistScreen(
            initialCase: savedCase,
            settings: widget.settings,
            auth: widget.auth,
          ),
        ),
      );
      widget.onCaseCreated();
    } on AuthOrPackRequiredException catch (e) {
      if (!mounted) return;
      await _showAuthOrPackPrompt(e.message);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Analiz sırasında hata oluştu: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isAnalyzing = false);
      }
    }
  }

  void _clearForm() {
    setState(() {
      _descController.clear();
      _tagController.clear();
      _imagePaths = [];
      _audioPath = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasInput = _descController.text.trim().isNotEmpty ||
        _tagController.text.trim().isNotEmpty ||
        _imagePaths.isNotEmpty ||
        _audioPath != null;
    final hasOnlineAi = widget.auth.isSignedIn || widget.settings.hasApiKey;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.auth, widget.settings]),
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child:
                      Icon(Icons.bolt_rounded, color: scheme.primary, size: 22),
                ),
                const SizedBox(width: 10),
                const Text('Arıza Tespit'),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: _openLogin,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: (hasOnlineAi
                              ? AppTheme.successGreen
                              : _installedPackCount > 0
                                  ? AppTheme.primaryBlue
                                  : AppTheme.safetyAmber)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          hasOnlineAi
                              ? Icons.auto_awesome_rounded
                              : _installedPackCount > 0
                                  ? Icons.offline_pin_rounded
                                  : Icons.login_rounded,
                          size: 14,
                          color: hasOnlineAi
                              ? AppTheme.successGreen
                              : _installedPackCount > 0
                                  ? AppTheme.primaryBlue
                                  : AppTheme.safetyAmber,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          hasOnlineAi
                              ? 'Gemini AI'
                              : _installedPackCount > 0
                                  ? '$_installedPackCount Paket'
                                  : 'Giriş Yap',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: hasOnlineAi
                                ? AppTheme.successGreen
                                : _installedPackCount > 0
                                    ? AppTheme.primaryBlue
                                    : AppTheme.safetyAmber,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SettingsScreen(
                        settings: widget.settings,
                        auth: widget.auth,
                      ),
                    ),
                  );
                  await _refreshStatus();
                },
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'Ayarlar',
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Text(
                'Görseli yükle (üzerinde kırmızı daire/ok çizebilirsin), arıza durumunu yaz. Onay kutucuklu çözüm listesini çıkarayım.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),

              MediaPickerSection(
                imagePaths: _imagePaths,
                audioPath: _audioPath,
                onImagesChanged: (imgs) => setState(() => _imagePaths = imgs),
                onAudioChanged: (aud) => setState(() => _audioPath = aud),
              ),
              const SizedBox(height: 16),

              // Makine / Pano Etiketi (isteğe bağlı)
              TextField(
                controller: _tagController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Makine / Pano Etiketi (isteğe bağlı)',
                  hintText: 'Örn: Kompresör-2, Fırın Panosu, Pompa-1',
                  prefixIcon: Icon(Icons.label_outline_rounded),
                ),
              ),
              if (_recentTags.isNotEmpty) ...[
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _recentTags
                        .map(
                          (tag) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                tag,
                                style: const TextStyle(fontSize: 12),
                              ),
                              onPressed: () {
                                setState(() {
                                  _tagController.text = tag;
                                });
                              },
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
              const SizedBox(height: 14),

              Text(
                'Arıza Durumu',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _descController,
                maxLines: 4,
                minLines: 3,
                textInputAction: TextInputAction.newline,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText:
                      'Örn: 3 fazlı asenkron yıldız/üçgen bağlantılı motor çalışmıyor veya çok amper çekiyor...',
                ),
              ),
              const SizedBox(height: 10),

              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _quickExamples.map((example) {
                  return ActionChip(
                    label: Text(
                      example,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: () {
                      setState(() {
                        _descController.text = example;
                        _descController.selection = TextSelection.fromPosition(
                          TextPosition(offset: example.length),
                        );
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton.icon(
                  onPressed: _isAnalyzing ? null : _analyze,
                  icon: _isAnalyzing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        )
                      : const Icon(Icons.troubleshoot_rounded, size: 22),
                  label: Text(
                    _isAnalyzing
                        ? 'Analiz ediliyor...'
                        : 'Analiz Et ve Adımları Oluştur',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              if (hasInput && !_isAnalyzing) ...[
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: _clearForm,
                    icon: const Icon(Icons.clear_all_rounded, size: 18),
                    label: const Text('Formu temizle'),
                  ),
                ),
              ],

              if (!hasOnlineAi && _installedPackCount == 0) ...[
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: AppTheme.safetyAmber,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Çevrimdışı veri paketi yüklü değil',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Online Gemini AI yardımı için Google hesabınızla giriş yapın ya da internetsiz kullanım için kategori veri paketlerini yükleyin.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: _openLogin,
                              icon: const Icon(Icons.login_rounded, size: 18),
                              label: const Text('Google Girişi'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _openDataPacks,
                              icon: const Icon(
                                Icons.download_for_offline_outlined,
                                size: 18,
                              ),
                              label: const Text('Veri Paketleri'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
