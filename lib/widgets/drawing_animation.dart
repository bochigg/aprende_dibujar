import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/dibujo.dart';

class DrawingAnimation extends StatefulWidget {
  const DrawingAnimation({
    super.key,
    required this.imagePath,
    required this.animationType,
    this.replaySignal = 0,
  });

  final String imagePath;
  final AnimationType animationType;
  final int replaySignal;

  @override
  State<DrawingAnimation> createState() => _DrawingAnimationState();
}

class _DrawingAnimationState extends State<DrawingAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant DrawingAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.replaySignal != widget.replaySignal) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return ClipRect(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final t = Curves.easeInOut.transform(_controller.value);
              final movement = _movement(
                widget.animationType,
                t,
                constraints.maxWidth,
                constraints.maxHeight,
              );
              return Stack(
                fit: StackFit.expand,
                children: [
                  _AnimatedBackdrop(type: widget.animationType, progress: t),
                  Center(
                    child: Transform.translate(
                      offset: movement.offset,
                      child: Transform.rotate(
                        angle: movement.rotation,
                        child: Transform.scale(
                          scaleX: movement.scaleX,
                          scaleY: movement.scaleY,
                          child: RepaintBoundary(child: child),
                        ),
                      ),
                    ),
                  ),
                  if (widget.animationType == AnimationType.rocket && t < 0.3)
                    Center(
                      child: Text(
                        t < 0.10
                            ? '3'
                            : t < 0.20
                            ? '2'
                            : '1',
                        style: const TextStyle(
                          fontSize: 76,
                          fontWeight: FontWeight.w900,
                          color: Colors.deepOrange,
                          shadows: [Shadow(color: Colors.white, blurRadius: 8)],
                        ),
                      ),
                    ),
                ],
              );
            },
            child: Image.file(
              File(widget.imagePath),
              width: constraints.maxWidth * 0.48,
              height: constraints.maxHeight * 0.52,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => const Icon(
                Icons.broken_image_rounded,
                size: 96,
                color: Colors.white,
              ),
            ),
          ),
        );
      },
    );
  }
}

_Movement _movement(AnimationType type, double t, double width, double height) {
  final wave = math.sin(t * math.pi * 4);
  switch (type) {
    case AnimationType.swim:
      return _Movement(
        offset: Offset((t - 0.5) * width * 1.25, wave * height * 0.055),
        rotation: wave * 0.055,
      );
    case AnimationType.drive:
      return _Movement(
        offset: Offset((t - 0.5) * width * 1.35, -wave.abs() * 7),
        rotation: wave * 0.012,
      );
    case AnimationType.fly:
      return _Movement(
        offset: Offset(
          (t - 0.5) * width * 1.2,
          math.sin(t * math.pi * 2) * height * 0.18,
        ),
        rotation: math.cos(t * math.pi * 2) * 0.14,
      );
    case AnimationType.rocket:
      final launch = t < 0.3 ? 0.0 : (t - 0.3) / 0.7;
      return _Movement(
        offset: Offset(wave * 4, height * 0.28 - launch * height * 1.15),
        scaleX: 1 + wave.abs() * 0.025,
        scaleY: 1 - wave.abs() * 0.015,
      );
    case AnimationType.jump:
      final jump = math.sin(t * math.pi).abs();
      return _Movement(
        offset: Offset((t - 0.5) * width * 0.35, -jump * height * 0.32),
        rotation: wave * 0.035,
        scaleX: 1 + (1 - jump) * 0.05,
        scaleY: 1 - (1 - jump) * 0.04,
      );
    case AnimationType.bounce:
    case AnimationType.walk:
      return _Movement(
        offset: Offset((t - 0.5) * width * 0.4, -wave.abs() * height * 0.08),
        rotation: wave * 0.045,
      );
    case AnimationType.float:
      return _Movement(
        offset: Offset(wave * width * 0.04, math.cos(t * math.pi * 2) * 24),
        rotation: wave * 0.04,
      );
    case AnimationType.spin:
      return _Movement(rotation: t * math.pi * 2, scaleX: 0.95, scaleY: 0.95);
    case AnimationType.defaultAnimation:
      return _Movement(
        offset: Offset((t - 0.5) * width * 0.5, -wave.abs() * 18),
        rotation: wave * 0.06,
      );
  }
}

class _Movement {
  const _Movement({
    this.offset = Offset.zero,
    this.rotation = 0,
    this.scaleX = 1,
    this.scaleY = 1,
  });

  final Offset offset;
  final double rotation;
  final double scaleX;
  final double scaleY;
}

class _AnimatedBackdrop extends StatelessWidget {
  const _AnimatedBackdrop({required this.type, required this.progress});

  final AnimationType type;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final colors = switch (type) {
      AnimationType.swim => const [Color(0xFF81D4FA), Color(0xFF0277BD)],
      AnimationType.drive => const [Color(0xFFB3E5FC), Color(0xFF81C784)],
      AnimationType.fly => const [Color(0xFF90CAF9), Color(0xFFE3F2FD)],
      AnimationType.rocket => const [Color(0xFF311B92), Color(0xFF09051E)],
      _ => const [Color(0xFFFFE082), Color(0xFFFFAB91)],
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
      child: CustomPaint(painter: _DecorationPainter(type, progress)),
    );
  }
}

class _DecorationPainter extends CustomPainter {
  _DecorationPainter(this.type, this.progress);

  final AnimationType type;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    if (type == AnimationType.swim) {
      paint.color = Colors.white.withValues(alpha: 0.45);
      for (var i = 0; i < 9; i++) {
        final x = size.width * ((i * 0.17 + progress * 0.08) % 1);
        final y = size.height * (0.15 + ((i * 0.13 - progress * 0.4) % 0.75));
        canvas.drawCircle(Offset(x, y), 4 + i % 3 * 3, paint);
      }
    } else if (type == AnimationType.rocket) {
      paint.color = Colors.white.withValues(alpha: 0.75);
      for (var i = 0; i < 24; i++) {
        canvas.drawCircle(
          Offset(
            size.width * ((i * 37) % 100) / 100,
            size.height * ((i * 61) % 100) / 100,
          ),
          i.isEven ? 1.5 : 2.5,
          paint,
        );
      }
    } else if (type == AnimationType.drive) {
      paint.color = const Color(0xFF616161);
      canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.74, size.width, size.height * 0.26),
        paint,
      );
      paint.color = Colors.white;
      for (var i = 0; i < 6; i++) {
        final x = ((i / 6 + progress) % 1) * size.width;
        canvas.drawRect(Rect.fromLTWH(x, size.height * 0.86, 42, 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DecorationPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.type != type;
}
