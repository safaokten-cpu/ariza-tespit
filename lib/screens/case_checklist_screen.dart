import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/fault_guide.dart';
import '../models/troubleshooting_case.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/diagnosis_service.dart';
import '../services/pdf_report_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/media_picker_section.dart';
import 'data_packs_screen.dart';
import 'hands_free_screen.dart';
import 'login_screen.dart';

class CaseChecklistScreen extends StatefulWidget {
  const CaseChecklistScreen({
    super.key,
    required this.initialCase,
    required this.settings,
    required this.auth,
  });

  final TroubleshootingCase initialCase;
  final SettingsService settings;
  final AuthService auth;

  @override
  State<CaseChecklistScreen> createState() => _CaseChecklistScreenState();
}

class _CaseChecklistScreenState extends State<CaseChecklistScreen> {
  late TroubleshootingCase _caseItem;
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  bool _isAnalyzingFollowUp = false;

  @override
  void initState() {
    super.initState();
    _caseItem = widget.initialCase;
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() => _isPlaying = state == PlayerState.playing);
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _persist(TroubleshootingCase updated) async {
    setState(() => _caseItem = updated);
    if (updated.id != null) {
      await DatabaseService.instance.updateCase(updated);
    }
  }

  Future<void> _toggleStep(ChecklistStepItem step) async {
    final updatedSteps = _caseItem.steps.map((s) {
      if (s.id == step.id) {
        return s.copyWith(isChecked: !s.isChecked);
      }
      return s;
    }).toList();
    await _persist(_caseItem.copyWith(steps: updatedSteps));
  }

  Future<void> _toggleFoundIssue(ChecklistStepItem step) async {
    final updatedSteps = _caseItem.steps.map((s) {
      if (s.id == step.id) {
        final next = !s.foundIssue;
        return s.copyWith(foundIssue: next, isChecked: next ? true : s.isChecked);
      }
      return s;
    }).toList();
    await _persist(_caseItem.copyWith(steps: updatedSteps));
  }

  Future<void> _editStepNote(ChecklistStepItem step) async {
    final controller = TextEditingController(text: step.userNote);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Adım Notu / Ölçüm'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Örn. L1-L2 = 398V, A2 ucu gevşekti sıkıldı...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved == null) return;
    final updatedSteps = _caseItem.steps.map((s) {
      if (s.id == step.id) {
        return s.copyWith(userNote: saved);
      }
      return s;
    }).toList();
    await _persist(_caseItem.copyWith(steps: updatedSteps));
  }

  Future<void> _openHandsFree() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HandsFreeScreen(
          caseItem: _caseItem,
          onStepsUpdated: (updatedSteps) async {
            await _persist(_caseItem.copyWith(steps: updatedSteps));
          },
        ),
      ),
    );
  }

  Future<void> _sharePdf() async {
    try {
      await PdfReportService.generateAndShareReport(_caseItem);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF oluşturulamadı: $e')),
      );
    }
  }

  Future<void> _openResolveDialog() async {
    final noteCtrl = TextEditingController(text: _caseItem.resolutionNote);
    final guideTitleCtrl = TextEditingController(text: _caseItem.title);
    var afterImages = [..._caseItem.afterImagePaths];
    var saveToLibrary = !_caseItem.savedToLibrary;
    var selectedCategory = FaultCategory.motorDrive;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        color: AppTheme.successGreen,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Arıza Çözüldü',
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: noteCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Çözüm Notu (isteğe bağlı)',
                      hintText:
                          'Örn. Kontaktör A2 kablosu yenilendi, motor akımı 14.2A normal.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  MediaPickerSection(
                    imagePaths: afterImages,
                    audioPath: null,
                    compact: true,
                    showAudio: false,
                    photoTitle: 'Tamir Sonrası Fotoğraf (Sonra — isteğe bağlı)',
                    onImagesChanged: (imgs) =>
                        setSheetState(() => afterImages = imgs),
                    onAudioChanged: (_) {},
                  ),
                  const SizedBox(height: 10),
                  if (!_caseItem.savedToLibrary) ...[
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: saveToLibrary,
                      onChanged: (v) =>
                          setSheetState(() => saveToLibrary = v),
                      title: const Text(
                        'Çevrimdışı ekip paketine kaydet',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Çözülen bu arızayı ekibin offline rehber kütüphanesine ekler.',
                      ),
                    ),
                    if (saveToLibrary) ...[
                      const SizedBox(height: 8),
                      DropdownButtonFormField<FaultCategory>(
                        initialValue: selectedCategory,
                        decoration: const InputDecoration(
                          labelText: 'Rehber Kategorisi',
                        ),
                        items: FaultCategory.values
                            .map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(c.label),
                              ),
                            )
                            .toList(),
                        onChanged: (c) {
                          if (c != null) {
                            setSheetState(() => selectedCategory = c);
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: guideTitleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Rehber Başlığı',
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.successGreen,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Çözüldü Olarak Kapat'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    final note = noteCtrl.text.trim();
    final guideTitle = guideTitleCtrl.text.trim();
    noteCtrl.dispose();
    guideTitleCtrl.dispose();
    if (confirmed != true) return;

    var updated = _caseItem.copyWith(
      status: CaseStatus.resolved,
      resolutionNote: note,
      afterImagePaths: afterImages,
      resolvedAt: DateTime.now(),
    );

    String? extraMsg;
    if (saveToLibrary && !_caseItem.savedToLibrary) {
      final savedGuide = await DatabaseService.instance.saveCustomGuideFromCase(
        caseItem: updated,
        category: selectedCategory,
        customTitle: guideTitle,
      );
      updated = updated.copyWith(savedToLibrary: true);
      extraMsg = ' ve "${savedGuide.code}" koduyla ekip paketine eklendi';
    }

    await _persist(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Arıza çözüldü olarak kaydedildi${extraMsg ?? ''}.'),
      ),
    );
  }

  Future<void> _reopenCase() async {
    await _persist(_caseItem.copyWith(status: CaseStatus.open));
  }

  Future<void> _openFollowUpSheet() async {
    final feedbackController = TextEditingController();
    List<String> newImages = [];
    String? newAudio;

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.refresh_rounded,
                          color: AppTheme.safetyAmber),
                      const SizedBox(width: 8),
                      Text(
                        'Sorun Devam Ediyor (${_caseItem.currentRound + 1}. Tur)',
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ne ölçtünüz veya hangi değişiklik oldu? Yeni fotoğraf/ses ekleyip devam edebilirsiniz.',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  MediaPickerSection(
                    imagePaths: newImages,
                    audioPath: newAudio,
                    compact: true,
                    onImagesChanged: (imgs) =>
                        setSheetState(() => newImages = imgs),
                    onAudioChanged: (aud) =>
                        setSheetState(() => newAudio = aud),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: feedbackController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Son ölçüm / gözlem',
                      hintText:
                          'Örn. Gerilimler 400V dengeli, A2 sağlam ama üçgen kontaktör çekince termik atıyor.',
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        if (feedbackController.text.trim().isEmpty &&
                            newImages.isEmpty &&
                            newAudio == null) {
                          return;
                        }
                        Navigator.of(ctx).pop(true);
                      },
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text('Yeni Adımları Getir'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    final feedback = feedbackController.text.trim();
    feedbackController.dispose();
    if (submitted != true) return;

    setState(() => _isAnalyzingFollowUp = true);
    try {
      final service = DiagnosisService(widget.settings, widget.auth);
      final nextRound = _caseItem.currentRound + 1;
      final payload = await service.analyzeIssue(
        description: _caseItem.userDescription,
        imagePaths: [..._caseItem.imagePaths, ...newImages],
        audioPath: newAudio ?? _caseItem.audioPath,
        round: nextRound,
        followUpFeedback: feedback.isEmpty ? 'Ek görsel/ses gönderildi' : feedback,
        previousSteps: _caseItem.steps,
      );

      final updated = _caseItem.copyWith(
        status: CaseStatus.open,
        mode: payload.mode,
        imagePaths: [..._caseItem.imagePaths, ...newImages],
        steps: [..._caseItem.steps, ...payload.steps],
        rounds: [
          ..._caseItem.rounds,
          FollowUpRound(
            round: nextRound,
            createdAt: DateTime.now(),
            userFeedback:
                feedback.isEmpty ? 'Ek görsel/ses gönderildi' : feedback,
            imagePaths: newImages,
            audioPath: newAudio,
            mode: payload.mode,
            summary: payload.summary,
          ),
        ],
      );
      await _persist(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$nextRound. tur için ${payload.steps.length} yeni kontrol adımı eklendi.',
          ),
        ),
      );
    } on AuthOrPackRequiredException catch (e) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Veri Paketi veya Giriş Gerekli'),
          content: Text(e.message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DataPacksScreen()),
                );
              },
              child: const Text('Veri Paketi Yükle'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LoginScreen(
                      settings: widget.settings,
                      auth: widget.auth,
                      isModal: true,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Google ile Giriş'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isAnalyzingFollowUp = false);
      }
    }
  }

  Future<void> _shareCase() async {
    await SharePlus.instance.share(
      ShareParams(
        text: _caseItem.toShareText(),
        subject: 'Arıza Tespit: ${_caseItem.title}',
      ),
    );
  }

  Future<void> _toggleAudio() async {
    final path = _caseItem.audioPath;
    if (path == null) return;
    if (_isPlaying) {
      await _player.stop();
    } else {
      await _player.play(DeviceFileSource(path));
    }
  }

  void _previewImage(String path) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(child: Image.file(File(path))),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filled(
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _riskColor(String risk) {
    final lower = risk.toLowerCase();
    if (lower.contains('kritik')) return AppTheme.dangerRed;
    if (lower.contains('yüksek') || lower.contains('yuksek')) {
      return AppTheme.safetyAmber;
    }
    if (lower.contains('düşük') || lower.contains('dusuk')) {
      return AppTheme.successGreen;
    }
    return AppTheme.primaryBlue;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final riskColor = _riskColor(_caseItem.riskLevel);
    final roundNumbers =
        _caseItem.steps.map((s) => s.round).toSet().toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Arıza Yönlendirme'),
        actions: [
          IconButton(
            onPressed: _openHandsFree,
            icon: const Icon(Icons.record_voice_over_outlined),
            tooltip: 'Eller Serbest (Sesli Okuma)',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Paylaş / PDF Rapor',
            onSelected: (val) {
              if (val == 'pdf') {
                _sharePdf();
              } else {
                _shareCase();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'text',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.chat_outlined),
                  title: Text('WhatsApp / Metin Paylaş'),
                ),
              ),
              PopupMenuItem(
                value: 'pdf',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.picture_as_pdf_outlined),
                  title: Text('PDF Rapor Oluştur & Paylaş'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            children: [
              // Üst Özet Kartı
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _badge(
                            _caseItem.status.label,
                            _caseItem.isResolved
                                ? AppTheme.successGreen
                                : AppTheme.primaryBlue,
                          ),
                          _badge('Risk: ${_caseItem.riskLevel}', riskColor),
                          _badge(
                            _caseItem.mode == 'gemini'
                                ? 'Gemini AI'
                                : 'Çevrimdışı Motor',
                            _caseItem.mode == 'gemini'
                                ? AppTheme.accentCyan
                                : AppTheme.safetyAmber,
                          ),
                          if (_caseItem.equipmentTag.trim().isNotEmpty)
                            _badge(
                              '# ${_caseItem.equipmentTag.trim()}',
                              AppTheme.accentCyan,
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _caseItem.title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Muhtemel sebep: ${_caseItem.probableFault}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: scheme.primary,
                        ),
                      ),
                      if (_caseItem.summary.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          _caseItem.summary,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      if (_caseItem.mediaNotes.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.image_search_rounded,
                                  size: 18, color: scheme.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _caseItem.mediaNotes,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_caseItem.recommendedTools.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _caseItem.recommendedTools
                              .map(
                                (t) => Chip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(
                                    Icons.build_outlined,
                                    size: 14,
                                  ),
                                  label: Text(
                                    t,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Ekli Fotoğraflar (Önce / Sonra) ve Ses
              if (_caseItem.imagePaths.isNotEmpty ||
                  _caseItem.afterImagePaths.isNotEmpty ||
                  _caseItem.audioPath != null) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_caseItem.imagePaths.isNotEmpty) ...[
                          Text(
                            _caseItem.afterImagePaths.isNotEmpty
                                ? 'Arıza Anı (Önce)'
                                : 'Ekli Görseller',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _photoStrip(_caseItem.imagePaths, scheme),
                        ],
                        if (_caseItem.afterImagePaths.isNotEmpty) ...[
                          if (_caseItem.imagePaths.isNotEmpty)
                            const SizedBox(height: 10),
                          Text(
                            'Tamir Sonrası (Sonra)',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.successGreen,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _photoStrip(_caseItem.afterImagePaths, scheme),
                        ],
                        if (_caseItem.audioPath != null) ...[
                          if (_caseItem.imagePaths.isNotEmpty ||
                              _caseItem.afterImagePaths.isNotEmpty)
                            const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _toggleAudio,
                            icon: Icon(
                              _isPlaying ? Icons.stop : Icons.play_arrow,
                            ),
                            label: Text(
                              _isPlaying
                                  ? 'Ses notunu durdur'
                                  : 'Ses notunu dinle',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Güvenlik Uyarısı
              if (_caseItem.safetyAlert.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.dangerRed.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.dangerRed.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppTheme.dangerRed,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _caseItem.safetyAlert,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // İlerleme Çubuğu
              Row(
                children: [
                  Text(
                    'Adım Adım Kontrol Listesi',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_caseItem.checkedCount} / ${_caseItem.totalCount}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.successGreen,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _caseItem.progress,
                  minHeight: 8,
                  color: AppTheme.successGreen,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 14),

              // Turlara Göre Onay Kutucuklu Adımlar
              for (final roundNum in roundNumbers) ...[
                if (roundNumbers.length > 1) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            roundNum == 1
                                ? '1. Tur — İlk Teşhis'
                                : '$roundNum. Tur — Takip Yönlendirmesi',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(child: Divider()),
                      ],
                    ),
                  ),
                ],
                ..._caseItem.steps
                    .where((s) => s.round == roundNum)
                    .map(_buildStepCard),
              ],

              // Çözüm Notu (Kapatıldıysa)
              if (_caseItem.isResolved) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.successGreen.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            color: AppTheme.successGreen,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Bu arıza çözüldü',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.successGreen,
                            ),
                          ),
                        ],
                      ),
                      if (_caseItem.resolutionNote.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(_caseItem.resolutionNote),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),

          if (_isAnalyzingFollowUp)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 14),
                        Text('Yeni kontrol adımları hazırlanıyor...'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: theme.navigationBarTheme.backgroundColor,
            border: Border(
              top: BorderSide(color: scheme.outlineVariant),
            ),
          ),
          child: _caseItem.isResolved
              ? OutlinedButton.icon(
                  onPressed: _reopenCase,
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Kaydı Yeniden Aç'),
                )
              : Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            _isAnalyzingFollowUp ? null : _openFollowUpSheet,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Devam Ediyor'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          foregroundColor: AppTheme.safetyAmber,
                          side: const BorderSide(color: AppTheme.safetyAmber),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed:
                            _isAnalyzingFollowUp ? null : _openResolveDialog,
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Arıza Çözüldü'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.successGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildStepCard(ChecklistStepItem step) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final borderColor = step.foundIssue
        ? AppTheme.safetyAmber
        : step.isChecked
            ? AppTheme.successGreen.withValues(alpha: 0.6)
            : scheme.outlineVariant;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: theme.cardTheme.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: borderColor,
            width: step.foundIssue ? 1.8 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _toggleStep(step),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 10, 14, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.scale(
                  scale: 1.15,
                  child: Checkbox(
                    value: step.isChecked,
                    onChanged: (_) => _toggleStep(step),
                    activeColor: step.foundIssue
                        ? AppTheme.safetyAmber
                        : AppTheme.successGreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 2),
                      Text(
                        step.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          decoration: step.isChecked && !step.foundIssue
                              ? TextDecoration.lineThrough
                              : null,
                          color: step.isChecked && !step.foundIssue
                              ? scheme.onSurfaceVariant
                              : null,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        step.instruction,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.35,
                          color: step.isChecked && !step.foundIssue
                              ? scheme.onSurfaceVariant
                              : null,
                        ),
                      ),
                      if (step.expectedValue.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.speed_rounded,
                                size: 15,
                                color: AppTheme.accentCyan,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Beklenen: ${step.expectedValue}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (step.warning != null && step.warning!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 15,
                              color: AppTheme.dangerRed,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                step.warning!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.dangerRed,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (step.userNote.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest
                                .withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Not: ${step.userNote}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton.icon(
                            onPressed: () => _toggleFoundIssue(step),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              foregroundColor: step.foundIssue
                                  ? AppTheme.safetyAmber
                                  : scheme.onSurfaceVariant,
                            ),
                            icon: Icon(
                              step.foundIssue
                                  ? Icons.flag_rounded
                                  : Icons.outlined_flag_rounded,
                              size: 16,
                            ),
                            label: Text(
                              step.foundIssue
                                  ? 'Sorun Burada'
                                  : 'Sorunu İşaretle',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _editStepNote(step),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              foregroundColor: scheme.onSurfaceVariant,
                            ),
                            icon: const Icon(Icons.edit_note_rounded, size: 17),
                            label: Text(
                              step.userNote.trim().isEmpty
                                  ? 'Not Ekle'
                                  : 'Notu Düzenle',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _photoStrip(List<String> paths, ColorScheme scheme) {
    return SizedBox(
      height: 78,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: paths.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final path = paths[i];
          return GestureDetector(
            onTap: () => _previewImage(path),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(
                File(path),
                width: 78,
                height: 78,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: 78,
                  height: 78,
                  color: scheme.surfaceContainerHighest,
                  child: const Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
