import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

class RecortarFotoPage extends StatefulWidget {
  const RecortarFotoPage({super.key, required this.fotoPath});

  static const repeatResult = '__repeat_photo__';

  final String fotoPath;

  @override
  State<RecortarFotoPage> createState() => _RecortarFotoPageState();
}

class _RecortarFotoPageState extends State<RecortarFotoPage> {
  ui.Image? _image;
  double _scale = 0;
  Offset _offset = Offset.zero;
  double _startScale = 1;
  Offset _startOffset = Offset.zero;
  Offset _imagePointAtGestureStart = Offset.zero;
  bool _saving = false;
  Size? _lastViewport;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    final bytes = await File(widget.fotoPath).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    codec.dispose();
    if (!mounted) {
      frame.image.dispose();
      return;
    }
    setState(() => _image = frame.image);
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Rect _cropRect(Size viewport) {
    final width = math.min(viewport.width - 32, 430.0);
    final height = math.min(viewport.height - 32, width * 1.15);
    return Rect.fromCenter(
      center: Offset(viewport.width / 2, viewport.height / 2),
      width: width,
      height: height,
    );
  }

  void _initializeTransform(Size viewport) {
    final image = _image;
    if (image == null || (_scale > 0 && _lastViewport == viewport)) return;
    final crop = _cropRect(viewport);
    final minScale = math.max(
      crop.width / image.width,
      crop.height / image.height,
    );
    _scale = minScale;
    _offset = Offset(
      crop.center.dx - image.width * _scale / 2,
      crop.center.dy - image.height * _scale / 2,
    );
    _lastViewport = viewport;
  }

  double _minimumScale(Rect crop) {
    final image = _image!;
    return math.max(crop.width / image.width, crop.height / image.height);
  }

  Offset _constrainedOffset(Offset candidate, double scale, Rect crop) {
    final image = _image!;
    final minX = crop.right - image.width * scale;
    final maxX = crop.left;
    final minY = crop.bottom - image.height * scale;
    final maxY = crop.top;
    return Offset(
      candidate.dx.clamp(minX, maxX),
      candidate.dy.clamp(minY, maxY),
    );
  }

  void _onScaleStart(ScaleStartDetails details) {
    _startScale = _scale;
    _startOffset = _offset;
    _imagePointAtGestureStart =
        (details.localFocalPoint - _startOffset) / _startScale;
  }

  void _onScaleUpdate(ScaleUpdateDetails details, Rect crop) {
    final minScale = _minimumScale(crop);
    final nextScale = (_startScale * details.scale).clamp(
      minScale,
      minScale * 6,
    );
    final candidate =
        details.localFocalPoint - _imagePointAtGestureStart * nextScale;
    setState(() {
      _scale = nextScale;
      _offset = _constrainedOffset(candidate, nextScale, crop);
    });
  }

  Future<void> _confirm(Rect crop) async {
    if (_saving) return;
    setState(() => _saving = true);
    final image = _image!;
    final sourceX = ((crop.left - _offset.dx) / _scale).clamp(
      0,
      image.width.toDouble(),
    );
    final sourceY = ((crop.top - _offset.dy) / _scale).clamp(
      0,
      image.height.toDouble(),
    );
    final sourceWidth = (crop.width / _scale).clamp(1, image.width - sourceX);
    final sourceHeight = (crop.height / _scale).clamp(
      1,
      image.height - sourceY,
    );
    final inputPath = widget.fotoPath;
    final dot = inputPath.lastIndexOf('.');
    final base = dot > 0 ? inputPath.substring(0, dot) : inputPath;
    final outputPath = '${base}_recortada.jpg';

    try {
      final result = await _cropPhoto(
        inputPath,
        outputPath,
        sourceX.round(),
        sourceY.round(),
        sourceWidth.round(),
        sourceHeight.round(),
      );
      if (mounted) Navigator.of(context).pop(result);
    } on Object catch (error, stackTrace) {
      debugPrint('Error al recortar la fotografía: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo recortar la foto. Intentá nuevamente.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF17131D),
      appBar: AppBar(
        title: const Text('Encajá tu dibujo'),
        backgroundColor: const Color(0xFF7E57C2),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: _image == null
                ? const Center(child: CircularProgressIndicator())
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final viewport = constraints.biggest;
                      _initializeTransform(viewport);
                      final crop = _cropRect(viewport);
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onScaleStart: _onScaleStart,
                        onScaleUpdate: (details) =>
                            _onScaleUpdate(details, crop),
                        child: CustomPaint(
                          size: viewport,
                          painter: _CropPreviewPainter(
                            image: _image!,
                            imageOffset: _offset,
                            imageScale: _scale,
                            cropRect: crop,
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              child: Column(
                children: [
                  const Text(
                    'Mové y ampliá la foto hasta que sólo el dibujo quede dentro del cuadro.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _saving
                              ? null
                              : () =>
                                    Navigator.of(context)
                                        .pop(RecortarFotoPage.repeatResult),
                          icon: const Icon(Icons.camera_alt_rounded),
                          label: const Text('Repetir foto'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _saving || _image == null
                              ? null
                              : () => _confirm(_cropRect(_lastViewport!)),
                          icon: _saving
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.check_rounded),
                          label: const Text('Usar recorte'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<String> _cropPhoto(
  String inputPath,
  String outputPath,
  int x,
  int y,
  int width,
  int height,
) async {
  final inputFile = File(inputPath);
  if (!await inputFile.exists()) {
    throw FileSystemException('La fotografía original no existe.', inputPath);
  }
  final decoded = img.decodeImage(await inputFile.readAsBytes());
  if (decoded == null) throw const FormatException('Imagen inválida.');
  final oriented = img.bakeOrientation(decoded);
  final safeX = x.clamp(0, oriented.width - 1);
  final safeY = y.clamp(0, oriented.height - 1);
  final safeWidth = width.clamp(1, oriented.width - safeX);
  final safeHeight = height.clamp(1, oriented.height - safeY);
  final cropped = img.copyCrop(
    oriented,
    x: safeX,
    y: safeY,
    width: safeWidth,
    height: safeHeight,
  );
  final outputFile = File(outputPath);
  await outputFile.parent.create(recursive: true);
  await outputFile.writeAsBytes(
    img.encodeJpg(cropped, quality: 92),
    flush: true,
  );
  if (!await outputFile.exists() || await outputFile.length() == 0) {
    throw FileSystemException(
      'El archivo recortado no pudo guardarse.',
      outputPath,
    );
  }
  return outputPath;
}

class _CropPreviewPainter extends CustomPainter {
  const _CropPreviewPainter({
    required this.image,
    required this.imageOffset,
    required this.imageScale,
    required this.cropRect,
  });

  final ui.Image image;
  final Offset imageOffset;
  final double imageScale;
  final Rect cropRect;

  @override
  void paint(Canvas canvas, Size size) {
    final destination = Rect.fromLTWH(
      imageOffset.dx,
      imageOffset.dy,
      image.width * imageScale,
      image.height * imageScale,
    );
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      destination,
      Paint()..filterQuality = FilterQuality.medium,
    );

    final overlay = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(cropRect, const Radius.circular(18)));
    canvas.drawPath(
      overlay,
      Paint()..color = Colors.black.withValues(alpha: 0.64),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(cropRect, const Radius.circular(18)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _CropPreviewPainter oldDelegate) =>
      oldDelegate.imageOffset != imageOffset ||
      oldDelegate.imageScale != imageScale ||
      oldDelegate.cropRect != cropRect ||
      oldDelegate.image != image;
}
