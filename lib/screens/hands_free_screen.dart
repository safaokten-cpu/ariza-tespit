import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/troubleshooting_case.dart';
import '../theme/app_theme.dart';

class HandsFreeScreen extends StatefulWidget {
  const HandsFreeScreen({
    super.key,
    required this.caseItem,
    required this.onStepsUpdated,
  });

  final TroubleshootingCase caseItem;
  final Future<void> Function(List<ChecklistStepItem> updatedSteps) onStepsUpdated;

  @override
  State<HandsFreeScreen> createState() => _HandsFreeScreenState();
}

class _HandsFreeScreenState extends State<HandsFreeScreen> {
  final FlutterTts _tts = FlutterTts();
  late List<ChecklistStepItem> _steps;
  int _index = 0;
  bool _speaking = false;
  bool _autoRead = true;

  @override
  void initState() {
    super.initState();
    _steps = [...widget.caseItem.steps];
    // Start at the first unchecked step if available.
    final firstUnchecked = _steps.indexWhere((s) => !s.isChecked);
    _index = firstUnchecked >= 0 ? firstUnchecked : 0;
    _initTts();
  }

  Future<void> _initTts() async {
    try {
      await _tts.setLanguage('tr-TR');
      await _tts.setSpeechRate(0.46);
      await _tts.setPitch(1.0);
      _tts.setStartHandler(() {
        if (mounted) setState(() => _speaking = true);
      });
      _tts.setCompletionHandler(() {
        if (mounted) setState(() => _speaking = false);
      });
      _tts.setCancelHandler(() {
        if (mounted) setState(() => _speaking = false);
      });
      _tts.setErrorHandler((_) {
        if (mounted) setState(() => _speaking = false);
      });
      if (_autoRead && _steps.isNotEmpty) {
        await _speakCurrent();
      }
    } catch (_) {
      // TTS gracefully falls back to visual-only card if voice pack missing.
    }
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  Future<void> _speakCurrent() async {
    if (_steps.isEmpty) return;
    final step = _steps[_index];
    final buf = StringBuffer()
      ..write('Adım ${_index + 1}. ${step.title}. ${step.instruction}.');
    if (step.expectedValue.isNotEmpty) {
      buf.write(' Beklenen değer: ${step.expectedValue}.');
    }
    if (step.warning != null && step.warning!.isNotEmpty) {
      buf.write(' Dikkat: ${step.warning}.');
    }
    try {
      await _tts.stop();
      await _tts.speak(buf.toString());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Cihazda Türkçe sesli okuma motoru bulunamadı.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> _goTo(int newIndex) async {
    if (newIndex < 0 || newIndex >= _steps.length) return;
    setState(() => _index = newIndex);
    if (_autoRead) {
      await _speakCurrent();
    }
  }

  Future<void> _markDoneAndNext() async {
    final updated = [..._steps];
    updated[_index] = updated[_index].copyWith(isChecked: true);
    setState(() => _steps = updated);
    await widget.onStepsUpdated(updated);

    if (_index < _steps.length - 1) {
      await _goTo(_index + 1);
    } else {
      await _stopSpeaking();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tüm kontrol adımları tamamlandı!')),
      );
      Navigator.of(context).pop();
    }
  }

  Future<void> _markIssueHere() async {
    final updated = [..._steps];
    final curr = updated[_index];
    updated[_index] = curr.copyWith(
      foundIssue: !curr.foundIssue,
      isChecked: true,
    );
    setState(() => _steps = updated);
    await widget.onStepsUpdated(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated[_index].foundIssue
              ? 'Bu adımda sorun işaretlendi.'
              : 'Sorun işareti kaldırıldı.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (_steps.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Eller Serbest Mod')),
        body: const Center(child: Text('Gösterilecek adım yok.')),
      );
    }

    final step = _steps[_index];
    final doneCount = _steps.where((s) => s.isChecked).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Eller Serbest (Sesli)'),
        actions: [
          IconButton(
            onPressed: () {
              setState(() => _autoRead = !_autoRead);
              if (!_autoRead) _stopSpeaking();
            },
            icon: Icon(
              _autoRead ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            ),
            tooltip: _autoRead ? 'Otomatik okuma açık' : 'Otomatik okuma kapalı',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    'Adım ${_index + 1} / ${_steps.length}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$doneCount tamamlandı',
                    style: const TextStyle(
                      color: AppTheme.successGreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (_index + 1) / _steps.length,
                  minHeight: 8,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.title,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        step.instruction,
                        style: theme.textTheme.titleMedium?.copyWith(
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (step.expectedValue.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppTheme.primaryBlue.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'BEKLENEN DEĞER',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.accentCyan,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                step.expectedValue,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (step.warning != null && step.warning!.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.dangerRed.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppTheme.dangerRed.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: AppTheme.dangerRed,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  step.warning!,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.dangerRed,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text('Önceki'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _speaking ? _stopSpeaking : _speakCurrent,
                      icon: Icon(
                        _speaking
                            ? Icons.stop_rounded
                            : Icons.record_voice_over_rounded,
                      ),
                      label: Text(_speaking ? 'Sustur' : 'Tekrar Oku'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _markIssueHere,
                icon: Icon(
                  step.foundIssue
                      ? Icons.flag_rounded
                      : Icons.outlined_flag_rounded,
                ),
                label: Text(
                  step.foundIssue
                      ? 'Sorun Bu Adımda İşaretli'
                      : 'Sorun Burada İşaretle',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  foregroundColor: AppTheme.safetyAmber,
                  side: const BorderSide(color: AppTheme.safetyAmber),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _markDoneAndNext,
                icon: const Icon(Icons.check_circle_rounded, size: 24),
                label: Text(
                  _index < _steps.length - 1
                      ? 'Tamam ve Sonraki Adım'
                      : 'Tamam ve Bitir',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(60),
                  backgroundColor: AppTheme.successGreen,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
