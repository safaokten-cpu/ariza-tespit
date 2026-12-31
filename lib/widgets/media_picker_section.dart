import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../l10n/app_strings.dart';
import '../screens/image_markup_screen.dart';
import '../theme/app_theme.dart';

class MediaPickerSection extends StatefulWidget {
  const MediaPickerSection({
    super.key,
    required this.imagePaths,
    required this.audioPath,
    required this.onImagesChanged,
    required this.onAudioChanged,
    this.compact = false,
    this.showAudio = true,
    this.photoTitle,
  });

  final List<String> imagePaths;
  final String? audioPath;
  final ValueChanged<List<String>> onImagesChanged;
  final ValueChanged<String?> onAudioChanged;
  final bool compact;
  final bool showAudio;
  final String? photoTitle;

  @override
  State<MediaPickerSection> createState() => _MediaPickerSectionState();
}

class _MediaPickerSectionState extends State<MediaPickerSection> {
  final ImagePicker _imagePicker = ImagePicker();
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  bool _isRecording = false;
  bool _isPlaying = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  StreamSubscription<PlayerState>? _playerSub;

  @override
  void initState() {
    super.initState();
    _playerSub = _player.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() => _isPlaying = state == PlayerState.playing);
      }
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _playerSub?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<String> _persistFile(String sourcePath, String prefix) async {
    final appDir = await getApplicationDocumentsDirectory();
    final mediaDir = Directory(p.join(appDir.path, 'ariza_media'));
    if (!await mediaDir.exists()) {
      await mediaDir.create(recursive: true);
    }
    final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final targetPath = p.join(
      mediaDir.path,
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}$ext',
    );
    final copied = await File(sourcePath).copy(targetPath);
    return copied.path;
  }

  Future<void> _pickFromCamera() async {
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (file == null) return;
      final saved = await _persistFile(file.path, 'img');
      widget.onImagesChanged([...widget.imagePaths, saved]);
    } catch (e) {
      _showError(AppStrings.t('cam_err', {'e': e}));
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final files = await _imagePicker.pickMultiImage(
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (files.isEmpty) return;
      final savedList = <String>[];
      for (final file in files) {
        savedList.add(await _persistFile(file.path, 'img'));
      }
      widget.onImagesChanged([...widget.imagePaths, ...savedList]);
    } catch (e) {
      _showError(AppStrings.t('gal_err', {'e': e}));
    }
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      await _stopRecording();
    } else {
      await _startRecording();
    }
  }

  Future<void> _startRecording() async {
    try {
      final allowed = await _recorder.hasPermission();
      if (!allowed) {
        _showError(AppStrings.t('mic_denied'));
        return;
      }
      final appDir = await getApplicationDocumentsDirectory();
      final mediaDir = Directory(p.join(appDir.path, 'ariza_media'));
      if (!await mediaDir.exists()) {
        await mediaDir.create(recursive: true);
      }
      final outPath = p.join(
        mediaDir.path,
        'aud_${DateTime.now().microsecondsSinceEpoch}.m4a',
      );
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000),
        path: outPath,
      );
      setState(() {
        _isRecording = true;
        _recordSeconds = 0;
      });
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() => _recordSeconds++);
        }
      });
    } catch (e) {
      _showError(AppStrings.t('rec_start_err', {'e': e}));
    }
  }

  Future<void> _stopRecording() async {
    _recordTimer?.cancel();
    try {
      final path = await _recorder.stop();
      if (mounted) {
        setState(() => _isRecording = false);
      }
      if (path != null && path.isNotEmpty) {
        widget.onAudioChanged(path);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRecording = false);
      }
      _showError(AppStrings.t('rec_stop_err', {'e': e}));
    }
  }

  Future<void> _pickAudioFile() async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.audio,
      );
      if (picked == null || picked.path == null) return;
      final saved = await _persistFile(picked.path!, 'aud');
      widget.onAudioChanged(saved);
    } catch (e) {
      _showError(AppStrings.t('aud_pick_err', {'e': e}));
    }
  }

  Future<void> _togglePlay() async {
    final path = widget.audioPath;
    if (path == null) return;
    try {
      if (_isPlaying) {
        await _player.stop();
      } else {
        await _player.play(DeviceFileSource(path));
      }
    } catch (e) {
      _showError(AppStrings.t('aud_play_err', {'e': e}));
    }
  }

  void _removeImage(int index) {
    final updated = [...widget.imagePaths]..removeAt(index);
    widget.onImagesChanged(updated);
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  String _formatDuration(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _previewImage(String path) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image.file(File(path), fit: BoxFit.contain),
            ),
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

  Future<void> _markupImage(int index) async {
    final originalPath = widget.imagePaths[index];
    final markedPath = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ImageMarkupScreen(imagePath: originalPath),
      ),
    );
    if (markedPath == null || markedPath.isEmpty) return;
    final updated = [...widget.imagePaths];
    updated[index] = markedPath;
    widget.onImagesChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Fotoğraf Ekleme Kartı
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(widget.compact ? 12 : 16),
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.imagePaths.isEmpty
                  ? scheme.outlineVariant
                  : scheme.primary.withValues(alpha: 0.6),
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.photo_camera_outlined,
                      size: 20, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.imagePaths.isEmpty
                          ? (widget.photoTitle ??
                              AppStrings.t('add_photo_title'))
                          : AppStrings.t('added_photos', {'n': widget.imagePaths.length}),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.imagePaths.isNotEmpty) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: widget.compact ? 76 : 96,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: widget.imagePaths.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final path = widget.imagePaths[index];
                      final size = widget.compact ? 76.0 : 96.0;
                      return Stack(
                        children: [
                          GestureDetector(
                            onTap: () => _previewImage(path),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(path),
                                width: size,
                                height: size,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  width: size,
                                  height: size,
                                  color: scheme.surfaceContainerHighest,
                                  child: const Icon(Icons.broken_image_outlined),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => _removeImage(index),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  color: Colors.black87,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => _markupImage(index),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppTheme.dangerRed,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1.2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.edit_rounded,
                                  size: 13,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickFromCamera,
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: Text(AppStrings.t('camera')),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickFromGallery,
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(AppStrings.t('gallery')),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (widget.showAudio) ...[
          const SizedBox(height: 12),
          // İsteğe Bağlı Ses Notu
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: widget.compact ? 12 : 14,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: theme.cardTheme.color,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _isRecording
                    ? AppTheme.dangerRed
                    : widget.audioPath != null
                        ? AppTheme.successGreen.withValues(alpha: 0.6)
                        : scheme.outlineVariant,
              ),
            ),
            child: widget.audioPath != null && !_isRecording
                ? Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: _togglePlay,
                        icon: Icon(_isPlaying ? Icons.stop : Icons.play_arrow),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.t('audio_added'),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              p.basename(widget.audioPath!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          _player.stop();
                          widget.onAudioChanged(null);
                        },
                        icon: const Icon(Icons.delete_outline),
                        tooltip: AppStrings.t('remove_audio'),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Icon(
                        _isRecording ? Icons.mic : Icons.mic_none_outlined,
                        size: 20,
                        color: _isRecording
                            ? AppTheme.dangerRed
                            : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _isRecording
                              ? AppStrings.t('recording', {'t': _formatDuration(_recordSeconds)})
                              : AppStrings.t('audio_optional'),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: _isRecording ? AppTheme.dangerRed : null,
                            fontWeight: _isRecording ? FontWeight.w700 : null,
                          ),
                        ),
                      ),
                      if (!_isRecording)
                        IconButton(
                          onPressed: _pickAudioFile,
                          icon: const Icon(Icons.attach_file, size: 20),
                          tooltip: AppStrings.t('pick_audio'),
                        ),
                      TextButton.icon(
                        onPressed: _toggleRecording,
                        icon: Icon(
                          _isRecording
                              ? Icons.stop_circle
                              : Icons.fiber_manual_record,
                          size: 18,
                          color:
                              _isRecording ? AppTheme.dangerRed : scheme.primary,
                        ),
                        label: Text(_isRecording ? AppStrings.t('stop_btn') : AppStrings.t('record_btn')),
                      ),
                    ],
                  ),
          ),
        ],
      ],
    );
  }
}
