import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../l10n/app_strings.dart';

enum _MarkupTool { circle, arrow, freehand }

class _MarkupShape {
  _MarkupShape({
    required this.tool,
    required this.color,
    required this.points,
    required this.strokeWidth,
  });

  final _MarkupTool tool;
  final Color color;
  final List<Offset> points; // normalized [0..1] in image space
  final double strokeWidth;
}

class ImageMarkupScreen extends StatefulWidget {
  const ImageMarkupScreen({super.key, required this.imagePath});

  final String imagePath;

  @override
  State<ImageMarkupScreen> createState() => _ImageMarkupScreenState();
}

class _ImageMarkupScreenState extends State<ImageMarkupScreen> {
  ui.Image? _decodedImage;
  bool _loading = true;
  bool _saving = false;

  _MarkupTool _tool = _MarkupTool.circle;
  Color _color = const Color(0xFFEF4444);
  final List<_MarkupShape> _shapes = [];
  _MarkupShape? _activeShape;

  static const _palette = [
    Color(0xFFEF4444), // Kırmızı
    Color(0xFFF59E0B), // Sarı/Amber
    Color(0xFF10B981), // Yeşil
    Color(0xFF38BDF8), // Mavi
  ];

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    try {
      final bytes = await File(widget.imagePath).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      if (mounted) {
        setState(() {
          _decodedImage = frame.image;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.t('photo_load_err', {'e': e}))),
        );
      }
    }
  }

  Offset _toNormalized(Offset localPos, Size displaySize) {
    final dx = (localPos.dx / displaySize.width).clamp(0.0, 1.0);
    final dy = (localPos.dy / displaySize.height).clamp(0.0, 1.0);
    return Offset(dx, dy);
  }

  void _onPanStart(DragStartDetails details, Size displaySize) {
    final norm = _toNormalized(details.localPosition, displaySize);
    setState(() {
      _activeShape = _MarkupShape(
        tool: _tool,
        color: _color,
        points: [norm],
        strokeWidth: 0.008, // relative to min dimension
      );
    });
  }

  void _onPanUpdate(DragUpdateDetails details, Size displaySize) {
    final active = _activeShape;
    if (active == null) return;
    final norm = _toNormalized(details.localPosition, displaySize);
    setState(() {
      if (active.tool == _MarkupTool.freehand) {
        active.points.add(norm);
      } else {
        if (active.points.length == 1) {
          active.points.add(norm);
        } else {
          active.points[1] = norm;
        }
      }
    });
  }

  void _onPanEnd(DragEndDetails _) {
    final active = _activeShape;
    if (active == null) return;
    setState(() {
      if (active.points.length >= 2) {
        _shapes.add(active);
      }
      _activeShape = null;
    });
  }

  Future<void> _saveAnnotated() async {
    final img = _decodedImage;
    if (img == null) return;
    setState(() => _saving = true);

    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final fullSize = Size(img.width.toDouble(), img.height.toDouble());
      canvas.drawImage(img, Offset.zero, Paint());

      for (final shape in _shapes) {
        _drawShape(canvas, shape, fullSize);
      }

      final picture = recorder.endRecording();
      final rendered = await picture.toImage(img.width, img.height);
      final byteData =
          await rendered.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception('Görüntü oluşturulamadı');
      }

      final appDir = await getApplicationDocumentsDirectory();
      final mediaDir = Directory(p.join(appDir.path, 'ariza_media'));
      if (!await mediaDir.exists()) {
        await mediaDir.create(recursive: true);
      }
      final outPath = p.join(
        mediaDir.path,
        'marked_${DateTime.now().microsecondsSinceEpoch}.png',
      );
      await File(outPath).writeAsBytes(byteData.buffer.asUint8List());

      if (!mounted) return;
      Navigator.of(context).pop(outPath);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t('save_err', {'e': e}))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final img = _decodedImage;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(AppStrings.t('markup_title')),
        actions: [
          IconButton(
            onPressed: _shapes.isEmpty
                ? null
                : () => setState(() => _shapes.removeLast()),
            icon: const Icon(Icons.undo_rounded),
            tooltip: AppStrings.t('undo'),
          ),
          IconButton(
            onPressed:
                _shapes.isEmpty ? null : () => setState(() => _shapes.clear()),
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: AppStrings.t('clear'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              onPressed: _saving || img == null ? null : _saveAnnotated,
              child: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(AppStrings.t('save')),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : img == null
              ? const Center(
                  child: Text(
                    AppStrings.t('photo_open_err'),
                    style: const TextStyle(color: Colors.white70),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final aspect = img.width / img.height;
                            var w = constraints.maxWidth;
                            var h = w / aspect;
                            if (h > constraints.maxHeight) {
                              h = constraints.maxHeight;
                              w = h * aspect;
                            }
                            final displaySize = Size(w, h);
                            return GestureDetector(
                              onPanStart: (d) => _onPanStart(d, displaySize),
                              onPanUpdate: (d) => _onPanUpdate(d, displaySize),
                              onPanEnd: _onPanEnd,
                              child: SizedBox(
                                width: w,
                                height: h,
                                child: CustomPaint(
                                  painter: _MarkupPainter(
                                    image: img,
                                    shapes: [
                                      ..._shapes,
                                      if (_activeShape != null) _activeShape!,
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Container(
                        color: const Color(0xFF111827),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _toolChip(
                                  _MarkupTool.circle,
                                  Icons.circle_outlined,
                                  AppStrings.t('tool_circle'),
                                ),
                                const SizedBox(width: 8),
                                _toolChip(
                                  _MarkupTool.arrow,
                                  Icons.north_east_rounded,
                                  AppStrings.t('tool_arrow'),
                                ),
                                const SizedBox(width: 8),
                                _toolChip(
                                  _MarkupTool.freehand,
                                  Icons.gesture_rounded,
                                  AppStrings.t('tool_draw'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: _palette.map((c) {
                                final selected = c == _color;
                                return GestureDetector(
                                  onTap: () => setState(() => _color = c),
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: c,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: selected
                                            ? Colors.white
                                            : Colors.transparent,
                                        width: 3,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _toolChip(_MarkupTool tool, IconData icon, String label) {
    final selected = _tool == tool;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 18,
        color: selected ? Colors.black : Colors.white,
      ),
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _tool = tool),
    );
  }
}

class _MarkupPainter extends CustomPainter {
  _MarkupPainter({required this.image, required this.shapes});

  final ui.Image image;
  final List<_MarkupShape> shapes;

  @override
  void paint(Canvas canvas, Size size) {
    paintImage(
      canvas: canvas,
      rect: Offset.zero & size,
      image: image,
      fit: BoxFit.fill,
    );
    for (final shape in shapes) {
      _drawShape(canvas, shape, size);
    }
  }

  @override
  bool shouldRepaint(covariant _MarkupPainter oldDelegate) => true;
}

void _drawShape(Canvas canvas, _MarkupShape shape, Size size) {
  if (shape.points.length < 2) return;
  final minDim = math.min(size.width, size.height);
  final paint = Paint()
    ..color = shape.color
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(3.0, minDim * shape.strokeWidth)
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Offset denorm(Offset n) => Offset(n.dx * size.width, n.dy * size.height);

  switch (shape.tool) {
    case _MarkupTool.circle:
      final p1 = denorm(shape.points[0]);
      final p2 = denorm(shape.points[1]);
      final rect = Rect.fromPoints(p1, p2);
      canvas.drawOval(rect, paint);
    case _MarkupTool.arrow:
      final p1 = denorm(shape.points[0]);
      final p2 = denorm(shape.points[1]);
      canvas.drawLine(p1, p2, paint);
      final angle = math.atan2(p2.dy - p1.dy, p2.dx - p1.dx);
      final headLen = math.max(16.0, minDim * 0.045);
      final a1 = Offset(
        p2.dx - headLen * math.cos(angle - math.pi / 6),
        p2.dy - headLen * math.sin(angle - math.pi / 6),
      );
      final a2 = Offset(
        p2.dx - headLen * math.cos(angle + math.pi / 6),
        p2.dy - headLen * math.sin(angle + math.pi / 6),
      );
      canvas.drawLine(p2, a1, paint);
      canvas.drawLine(p2, a2, paint);
    case _MarkupTool.freehand:
      final path = Path();
      final first = denorm(shape.points.first);
      path.moveTo(first.dx, first.dy);
      for (var i = 1; i < shape.points.length; i++) {
        final pt = denorm(shape.points[i]);
        path.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(path, paint);
  }
}
