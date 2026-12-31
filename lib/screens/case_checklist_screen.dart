import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_strings.dart';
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
import 'settings_screen.dart';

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
        title: Text(AppStrings.t('step_note_title')),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: InputDecoration(hintText: AppStrings.t('step_note_hint')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(AppStrings.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: Text(AppStrings.t('save')),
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
        SnackBar(content: Text(AppStrings.t('pdf_error', {'e': e}))),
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
                        AppStrings.t('issue_resolved_btn'),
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
                    decoration: InputDecoration(
                      labelText: AppStrings.t('resolution_note_label'),
                      hintText: AppStrings.t('resolution_note_hint'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  MediaPickerSection(
                    imagePaths: afterImages,
                    audioPath: null,
                    compact: true,
                    showAudio: false,
                    photoTitle: AppStrings.t('after_photo_title'),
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
                      title: Text(
                        AppStrings.t('save_to_team_pack'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(AppStrings.t('save_to_team_pack_sub')),
                    ),
                    if (saveToLibrary) ...[
                      const SizedBox(height: 8),
                      DropdownButtonFormField<FaultCategory>(
                        initialValue: selectedCategory,
                        decoration: InputDecoration(labelText: AppStrings.t('guide_category_label')),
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
                        decoration: InputDecoration(labelText: AppStrings.t('guide_title_label')),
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
                      label: Text(AppStrings.t('close_as_resolved')),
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

    String? savedCode;
    if (saveToLibrary && !_caseItem.savedToLibrary) {
      final savedGuide = await DatabaseService.instance.saveCustomGuideFromCase(
        caseItem: updated,
        category: selectedCategory,
        customTitle: guideTitle,
      );
      updated = updated.copyWith(savedToLibrary: true);
      savedCode = savedGuide.code;
    }

    await _persist(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          savedCode != null
              ? AppStrings.t('resolved_saved_with_code', {'c': savedCode})
              : AppStrings.t('resolved_saved_msg'),
        ),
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
                        AppStrings.t('followup_title', {'n': _caseItem.currentRound + 1}),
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
                    AppStrings.t('followup_desc'),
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
                    decoration: InputDecoration(
                      labelText: AppStrings.t('followup_label'),
                      hintText: AppStrings.t('followup_hint'),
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
                      label: Text(AppStrings.t('get_new_steps')),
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
        followUpFeedback: feedback.isEmpty ? AppStrings.t('extra_media_sent') : feedback,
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
                feedback.isEmpty ? AppStrings.t('extra_media_sent') : feedback,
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
            AppStrings.t('new_steps_added', {'r': nextRound, 'n': payload.steps.length}),
          ),
        ),
      );
    } on AuthOrPackRequiredException catch (e) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(AppStrings.t('auth_or_pack_title')),
          content: Text(e.message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DataPacksScreen()),
                );
              },
              child: Text(AppStrings.t('install_data_pack')),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SettingsScreen(settings: widget.settings, auth: widget.auth),
                  ),
                );
              },
              icon: const Icon(Icons.key_rounded, size: 18),
              label: Text(AppStrings.t('add_key')),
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
        subject: '${AppStrings.t('app_title')}: ${_caseItem.title}',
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
        title: Text(AppStrings.t('case_title')),
        actions: [
          IconButton(
            onPressed: _openHandsFree,
            icon: const Icon(Icons.record_voice_over_outlined),
            tooltip: AppStrings.t('hands_free_tooltip'),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.share_outlined),
            tooltip: AppStrings.t('share_pdf_tooltip'),
            onSelected: (val) {
              if (val == 'pdf') {
                _sharePdf();
              } else {
                _shareCase();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'text',
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.chat_outlined),
                  title: Text(AppStrings.t('share_text_menu')),
                ),
              ),
              PopupMenuItem(
                value: 'pdf',
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.picture_as_pdf_outlined),
                  title: Text(AppStrings.t('share_pdf_menu')),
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
                          _badge(AppStrings.t('risk_badge', {'v': _caseItem.riskLevel}), riskColor),
                          _badge(
                            _caseItem.mode == 'gemini'
                                ? 'Gemini AI'
                                : AppStrings.t('offline_engine'),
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
                        AppStrings.t('probable_cause_prefix', {'v': _caseItem.probableFault}),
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
                                ? AppStrings.t('photos_before')
                                : AppStrings.t('attached_images'),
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
                            AppStrings.t('photos_after'),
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
                                  ? AppStrings.t('stop_audio')
                                  : AppStrings.t('play_audio'),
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
                    AppStrings.t('checklist_heading'),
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
                                ? AppStrings.t('round_1_label')
                                : AppStrings.t('round_n_label', {'n': roundNum}),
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
                      Row(
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            color: AppTheme.successGreen,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            AppStrings.t('case_resolved_banner'),
                            style: const TextStyle(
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
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 14),
                        Text(AppStrings.t('preparing_steps')),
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
                  label: Text(AppStrings.t('reopen_case')),
                )
              : Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            _isAnalyzingFollowUp ? null : _openFollowUpSheet,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(AppStrings.t('open_status')),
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
                        label: Text(AppStrings.t('issue_resolved_btn')),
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
                                  AppStrings.t('expected_prefix', {'v': step.expectedValue}),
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
                            AppStrings.t('note_prefix', {'v': step.userNote}),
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
                                  ? AppStrings.t('issue_here_btn')
                                  : AppStrings.t('mark_issue_btn'),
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
                                  ? AppStrings.t('add_note_btn')
                                  : AppStrings.t('edit_note_btn'),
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
