import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class ContornoDibujoPage extends StatefulWidget {
  const ContornoDibujoPage({super.key, required this.fotoPath});

  final String fotoPath;

  @override
  State<ContornoDibujoPage> createState() => _ContornoDibujoPageState();
}

class _ContornoDibujoPageState extends State<ContornoDibujoPage> {
  ui.Image? _image;
  final List<List<Offset>> _strokes = [];
  bool _saving = false;
  Rect _imageRect = Rect.zero;
  double _scale = 1.0;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  Future<void> _loadImage() async {
    try {
      final bytes = await File(widget.fotoPath).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() => _image = frame.image);
    } catch (error) {
      debugPrint('Error al cargar la imagen para contorno: $error');
      if (mounted) {
        Navigator.of(context).pop(widget.fotoPath);
      }
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  List<Offset> get _allPoints => _strokes.expand((s) => s).toList();

  void _onPanStart(DragStartDetails details) {
    if (_image == null || _saving) return;
    setState(() {
      _strokes.add([details.localPosition]);
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_image == null || _saving || _strokes.isEmpty) return;
    setState(() {
      _strokes.last.add(details.localPosition);
    });
  }

  void _undo() {
    if (_strokes.isEmpty || _saving) return;
    setState(() {
      _strokes.removeLast();
    });
  }

  void _clear() {
    if (_strokes.isEmpty || _saving) return;
    setState(() {
      _strokes.clear();
    });
  }

  void _skip() {
    if (_saving) return;
    Navigator.of(context).pop(widget.fotoPath);
  }

  Future<void> _save() async {
    final image = _image;
    final allPoints = _allPoints;
    if (image == null || allPoints.length < 3 || _saving) return;

    setState(() => _saving = true);

    try {
      // Proyectar los puntos del viewport de pantalla a coordenadas reales de la imagen
      final imagePoints = allPoints.map((p) {
        final x = ((p.dx - _imageRect.left) / _scale).clamp(
          0.0,
          image.width.toDouble(),
        );
        final y = ((p.dy - _imageRect.top) / _scale).clamp(
          0.0,
          image.height.toDouble(),
        );
        return Offset(x, y);
      }).toList();

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      final clipPath = Path()..moveTo(imagePoints.first.dx, imagePoints.first.dy);
      for (var i = 1; i < imagePoints.length; i++) {
        clipPath.lineTo(imagePoints[i].dx, imagePoints[i].dy);
      }
      clipPath.close();

      // Recortar la imagen con el polígono trazado
      canvas.clipPath(clipPath);
      canvas.drawImage(
        image,
        Offset.zero,
        Paint()..filterQuality = FilterQuality.high,
      );

      final picture = recorder.endRecording();
      final clippedImage = await picture.toImage(image.width, image.height);
      final byteData = await clippedImage.toByteData(
        format: ui.ImageByteFormat.png,
      );
      clippedImage.dispose();

      if (byteData == null) {
        throw const FormatException('No se pudo codificar la imagen recortada.');
      }

      final dot = widget.fotoPath.lastIndexOf('.');
      final base = dot > 0
          ? widget.fotoPath.substring(0, dot)
          : widget.fotoPath;
      final outPath = '${base}_contorno.png';

      final outFile = File(outPath);
      await outFile.writeAsBytes(byteData.buffer.asUint8List(), flush: true);

      if (mounted) {
        Navigator.of(context).pop(outPath);
      }
    } catch (error, stackTrace) {
      debugPrint('Error al guardar contorno: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo aplicar el contorno. Intenta nuevamente.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPoints = _allPoints.length >= 3;

    return Scaffold(
      backgroundColor: const Color(0xFF17131D),
      appBar: AppBar(
        title: const Text('Recorta tu dibujo'),
        backgroundColor: const Color(0xFF7E57C2),
        foregroundColor: Colors.white,
        actions: [
          TextButton.icon(
            onPressed: _saving ? null : _skip,
            icon: const Icon(Icons.skip_next_rounded, color: Colors.white),
            label: const Text(
              'Omitir',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _image == null
                ? const Center(child: CircularProgressIndicator())
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final size = constraints.biggest;
                      final img = _image!;
                      final scale = math.min(
                        size.width / img.width,
                        size.height / img.height,
                      );
                      final rect = Rect.fromLTWH(
                        (size.width - img.width * scale) / 2,
                        (size.height - img.height * scale) / 2,
                        img.width * scale,
                        img.height * scale,
                      );

                      _imageRect = rect;
                      _scale = scale;

                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: _onPanStart,
                        onPanUpdate: _onPanUpdate,
                        child: CustomPaint(
                          size: size,
                          painter: _ContornoPainter(
                            image: img,
                            imageRect: rect,
                            strokes: _strokes,
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              color: const Color(0xFF221C2C),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Pasa el dedo alrededor del dibujo para conservarlo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: _strokes.isEmpty || _saving ? null : _undo,
                        icon: const Icon(Icons.undo_rounded),
                        tooltip: 'Deshacer último trazo',
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        onPressed: _strokes.isEmpty || _saving ? null : _clear,
                        icon: const Icon(Icons.delete_outline_rounded),
                        tooltip: 'Borrar contorno',
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: !hasPoints || _saving ? null : _save,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFFFB300),
                            foregroundColor: const Color(0xFF2E1C00),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: _saving
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF2E1C00),
                                  ),
                                )
                              : const Icon(Icons.check_circle_rounded),
                          label: Text(
                            hasPoints ? 'Usar contorno' : 'Dibuja el contorno',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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

class _ContornoPainter extends CustomPainter {
  const _ContornoPainter({
    required this.image,
    required this.imageRect,
    required this.strokes,
  });

  final ui.Image image;
  final Rect imageRect;
  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Dibujar la imagen base
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      imageRect,
      Paint()..filterQuality = FilterQuality.medium,
    );

    final allPoints = strokes.expand((s) => s).toList();
    if (allPoints.isEmpty) return;

    final path = Path()..moveTo(allPoints.first.dx, allPoints.first.dy);
    for (var i = 1; i < allPoints.length; i++) {
      path.lineTo(allPoints[i].dx, allPoints[i].dy);
    }

    // 2. Si hay suficientes puntos, sombrear el área exterior y resaltar el interior
    if (allPoints.length >= 3) {
      final closedPath = Path.from(path)..close();

      // Oscurecer ligeramente fuera del contorno
      final overlay = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addPath(closedPath, Offset.zero);

      canvas.drawPath(
        overlay,
        Paint()..color = Colors.black.withValues(alpha: 0.45),
      );

      // Resaltar interior
      canvas.drawPath(
        closedPath,
        Paint()
          ..color = const Color(0xFFFFD54F).withValues(alpha: 0.25)
          ..style = PaintingStyle.fill,
      );

      // Línea de cierre suave
      final closeLine = Path()
        ..moveTo(allPoints.last.dx, allPoints.last.dy)
        ..lineTo(allPoints.first.dx, allPoints.first.dy);
      canvas.drawPath(
        closeLine,
        Paint()
          ..color = const Color(0xFFFFD54F).withValues(alpha: 0.6)
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke,
      );
    }

    // 3. Dibujar el trazo principal dibujado
    final strokePaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      final strokePath = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var i = 1; i < stroke.length; i++) {
        strokePath.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(strokePath, strokePaint);
    }

    // Dibujar punto inicial destacado
    canvas.drawCircle(
      allPoints.first,
      6,
      Paint()..color = const Color(0xFFFF8F00),
    );
  }

  @override
  bool shouldRepaint(covariant _ContornoPainter oldDelegate) => true;
}
