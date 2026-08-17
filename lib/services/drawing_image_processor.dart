import 'dart:collection';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_background_remover/image_background_remover.dart';
import 'package:path_provider/path_provider.dart';

class DrawingImageProcessor {
  const DrawingImageProcessor();

  static const version = 5;
  static const fileMarker = '_processor_v5.png';

  Future<String> process({
    required String sourcePath,
    required String creationId,
  }) async {
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory('${documents.path}/dibujos/procesadas');
    await directory.create(recursive: true);
    final outputPath = '${directory.path}/$creationId$fileMarker';

    final intelligentResult = await _tryIntelligentCutout(
      sourcePath: sourcePath,
      outputPath: outputPath,
    );
    if (intelligentResult != null) return intelligentResult;

    return Isolate.run(() => _processInBackground(sourcePath, outputPath));
  }

  static bool isCurrentResult(String path) => path.endsWith(fileMarker);

  static img.Image processDecodedImage(img.Image decoded) {
    var image = img.bakeOrientation(decoded);
    const maxSide = 1200;
    if (image.width > maxSide || image.height > maxSide) {
      image = image.width >= image.height
          ? img.copyResize(image, width: maxSide)
          : img.copyResize(image, height: maxSide);
    }
    image = _cropDetectedPaper(image);
    _removePaperBackground(image);
    _removeBorderConnectedBackground(image);
    return _cropToDrawing(image);
  }
}

Future<String?> _tryIntelligentCutout({
  required String sourcePath,
  required String outputPath,
}) async {
  try {
    final sourceBytes = await File(sourcePath).readAsBytes();
    await BackgroundRemover.instance.initializeOrt();
    final cutoutBytes = await BackgroundRemover.instance.removeBgBytes(
      sourceBytes,
      threshold: 0.42,
    );
    final decoded = img.decodePng(cutoutBytes);
    if (decoded == null) return null;
    final oriented = img.bakeOrientation(decoded);
    if (!_isReliableCutout(oriented)) return null;
    final cropped = _cropToDrawing(oriented);
    await File(outputPath).writeAsBytes(img.encodePng(cropped, level: 6));
    return outputPath;
  } catch (error, stackTrace) {
    debugPrint('Recorte inteligente no disponible: $error');
    debugPrintStack(stackTrace: stackTrace);
    return null;
  }
}

bool _isReliableCutout(img.Image image) {
  var left = image.width;
  var right = -1;
  var top = image.height;
  var bottom = -1;
  var foreground = 0;
  var edgeForeground = 0;
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      if (image.getPixel(x, y).a < 120) continue;
      foreground++;
      left = math.min(left, x);
      right = math.max(right, x);
      top = math.min(top, y);
      bottom = math.max(bottom, y);
      if (x < image.width * .025 || x >= image.width * .975 ||
          y < image.height * .025 || y >= image.height * .975) {
        edgeForeground++;
      }
    }
  }
  if (right < left || foreground == 0) return false;
  final area = image.width * image.height;
  final ratio = foreground / area;
  final boxRatio = ((right - left + 1) * (bottom - top + 1)) / area;
  if (ratio < .003 || ratio > .72 || boxRatio > .94) return false;
  if (edgeForeground / foreground > .18) return false;
  return true;
}

Future<String> _processInBackground(
  String sourcePath,
  String outputPath,
) async {
  final decoded = img.decodeImage(await File(sourcePath).readAsBytes());
  if (decoded == null) {
    throw const FormatException('No se pudo leer la fotografía.');
  }
  final image = DrawingImageProcessor.processDecodedImage(decoded);
  await File(outputPath).writeAsBytes(img.encodePng(image, level: 6));
  return outputPath;
}

img.Image _cropDetectedPaper(img.Image image) {
  final sampleStep = math.max(1, math.max(image.width, image.height) ~/ 300);
  final gridWidth = (image.width / sampleStep).ceil();
  final gridHeight = (image.height / sampleStep).ceil();
  final mask = Uint8List(gridWidth * gridHeight);
  for (var gy = 0; gy < gridHeight; gy++) {
    for (var gx = 0; gx < gridWidth; gx++) {
      final x = math.min(image.width - 1, gx * sampleStep + sampleStep ~/ 2);
      final y = math.min(image.height - 1, gy * sampleStep + sampleStep ~/ 2);
      if (_looksLikePaper(image.getPixel(x, y))) mask[gy * gridWidth + gx] = 1;
    }
  }

  final visited = Uint8List(mask.length);
  final queue = Queue<int>();
  var bestCount = 0;
  var bestLeft = 0;
  var bestRight = gridWidth - 1;
  var bestTop = 0;
  var bestBottom = gridHeight - 1;
  for (var start = 0; start < mask.length; start++) {
    if (mask[start] == 0 || visited[start] != 0) continue;
    visited[start] = 1;
    queue.add(start);
    var count = 0;
    var left = gridWidth;
    var right = 0;
    var top = gridHeight;
    var bottom = 0;
    while (queue.isNotEmpty) {
      final index = queue.removeFirst();
      final x = index % gridWidth;
      final y = index ~/ gridWidth;
      count++;
      left = math.min(left, x);
      right = math.max(right, x);
      top = math.min(top, y);
      bottom = math.max(bottom, y);
      void visit(int next) {
        if (mask[next] == 0 || visited[next] != 0) return;
        visited[next] = 1;
        queue.add(next);
      }

      if (x > 0) visit(index - 1);
      if (x + 1 < gridWidth) visit(index + 1);
      if (y > 0) visit(index - gridWidth);
      if (y + 1 < gridHeight) visit(index + gridWidth);
    }
    if (count > bestCount) {
      bestCount = count;
      bestLeft = left;
      bestRight = right;
      bestTop = top;
      bestBottom = bottom;
    }
  }

  if (bestCount < gridWidth * gridHeight * 0.12) return image;
  final left = math.max(0, bestLeft * sampleStep);
  final top = math.max(0, bestTop * sampleStep);
  final right = math.min(image.width - 1, (bestRight + 1) * sampleStep - 1);
  final bottom = math.min(image.height - 1, (bestBottom + 1) * sampleStep - 1);
  if (right - left < image.width * 0.35 || bottom - top < image.height * 0.35) {
    return image;
  }
  return img.copyCrop(
    image,
    x: left,
    y: top,
    width: right - left + 1,
    height: bottom - top + 1,
  );
}

void _removePaperBackground(img.Image image) {
  final paperLuminance = _estimatePaperLuminance(image);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final pixel = image.getPixel(x, y);
      final values = _colorValues(pixel);
      final alpha = _foregroundAlpha(
        paperLuminance - values.luminance,
        values.chroma,
      );
      image.setPixelRgba(x, y, pixel.r, pixel.g, pixel.b, alpha);
    }
  }
}

void _removeBorderConnectedBackground(img.Image image) {
  final visited = Uint8List(image.width * image.height);
  final queue = Queue<int>();

  void add(int x, int y) {
    final index = y * image.width + x;
    if (visited[index] != 0) return;
    visited[index] = 1;
    if (image.getPixel(x, y).a < 215) queue.add(index);
  }

  for (var x = 0; x < image.width; x++) {
    add(x, 0);
    add(x, image.height - 1);
  }
  for (var y = 1; y < image.height - 1; y++) {
    add(0, y);
    add(image.width - 1, y);
  }

  while (queue.isNotEmpty) {
    final index = queue.removeFirst();
    final x = index % image.width;
    final y = index ~/ image.width;
    visited[index] = 2;
    final pixel = image.getPixel(x, y);
    image.setPixelRgba(x, y, pixel.r, pixel.g, pixel.b, 0);
    if (x > 0) add(x - 1, y);
    if (x + 1 < image.width) add(x + 1, y);
    if (y > 0) add(x, y - 1);
    if (y + 1 < image.height) add(x, y + 1);
  }

  for (var y = 1; y < image.height - 1; y++) {
    for (var x = 1; x < image.width - 1; x++) {
      final index = y * image.width + x;
      if (visited[index] == 2) continue;
      final touchesBackground =
          visited[index - 1] == 2 ||
          visited[index + 1] == 2 ||
          visited[index - image.width] == 2 ||
          visited[index + image.width] == 2;
      if (!touchesBackground) continue;
      final pixel = image.getPixel(x, y);
      final softenedAlpha = (pixel.a * 0.72).round();
      image.setPixelRgba(x, y, pixel.r, pixel.g, pixel.b, softenedAlpha);
    }
  }
}

double _estimatePaperLuminance(img.Image image) {
  final histogram = List<int>.filled(256, 0);
  var count = 0;
  final step = math.max(1, math.max(image.width, image.height) ~/ 400);
  for (var y = 0; y < image.height; y += step) {
    for (var x = 0; x < image.width; x += step) {
      final values = _colorValues(image.getPixel(x, y));
      if (values.chroma <= 28 && values.luminance >= 150) {
        histogram[values.luminance.round().clamp(0, 255)]++;
        count++;
      }
    }
  }
  if (count == 0) return 245;
  final target = (count * 0.72).round();
  var accumulated = 0;
  for (var value = 0; value < histogram.length; value++) {
    accumulated += histogram[value];
    if (accumulated >= target) return value.toDouble();
  }
  return 245;
}

int _foregroundAlpha(double darkness, double chroma) {
  if (darkness <= 12 && chroma <= 18) return 0;
  if (darkness >= 48 || chroma >= 42) return 255;
  final darknessAlpha = ((darkness - 12) / 36 * 255).clamp(0, 255);
  final colorAlpha = ((chroma - 18) / 24 * 255).clamp(0, 255);
  return math.max(darknessAlpha, colorAlpha).round();
}

img.Image _cropToDrawing(img.Image image) {
  var left = image.width;
  var right = -1;
  var top = image.height;
  var bottom = -1;
  var foregroundPixels = 0;
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      if (image.getPixel(x, y).a < 90) continue;
      foregroundPixels++;
      left = math.min(left, x);
      right = math.max(right, x);
      top = math.min(top, y);
      bottom = math.max(bottom, y);
    }
  }
  if (foregroundPixels < image.width * image.height * 0.002 || right < left) {
    return image;
  }
  final paddingX = math.max(12, ((right - left + 1) * 0.08).round());
  final paddingY = math.max(12, ((bottom - top + 1) * 0.08).round());
  left = math.max(0, left - paddingX);
  right = math.min(image.width - 1, right + paddingX);
  top = math.max(0, top - paddingY);
  bottom = math.min(image.height - 1, bottom + paddingY);
  return img.copyCrop(
    image,
    x: left,
    y: top,
    width: right - left + 1,
    height: bottom - top + 1,
  );
}

bool _looksLikePaper(img.Pixel pixel) {
  final values = _colorValues(pixel);
  return values.luminance >= 165 && values.chroma <= 52;
}

_ColorValues _colorValues(img.Pixel pixel) {
  final red = pixel.r.toDouble();
  final green = pixel.g.toDouble();
  final blue = pixel.b.toDouble();
  final minimum = math.min(red, math.min(green, blue));
  final maximum = math.max(red, math.max(green, blue));
  return _ColorValues(
    red * 0.299 + green * 0.587 + blue * 0.114,
    maximum - minimum,
  );
}

class _ColorValues {
  const _ColorValues(this.luminance, this.chroma);
  final double luminance;
  final double chroma;
}
