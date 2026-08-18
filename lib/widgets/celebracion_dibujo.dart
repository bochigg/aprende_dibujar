import 'dart:math' as math;
import 'package:flutter/material.dart';

enum _FormaParticula { rectangulo, estrella, circulo }

class _Particula {
  _Particula({
    required this.xInicial,
    required this.yInicial,
    required this.vx,
    required this.vy,
    required this.gravedad,
    required this.tamano,
    required this.color,
    required this.forma,
    required this.rotacionInicial,
    required this.velocidadRotacion,
    required this.frecuenciaOnda,
    required this.amplitudOnda,
  });

  final double xInicial;
  final double yInicial;
  final double vx;
  final double vy;
  final double gravedad;
  final double tamano;
  final Color color;
  final _FormaParticula forma;
  final double rotacionInicial;
  final double velocidadRotacion;
  final double frecuenciaOnda;
  final double amplitudOnda;
}

class CelebracionItem {
  const CelebracionItem({
    required this.titulo,
    required this.subtitulo,
    this.icono = '🎉 ⭐ 🎨',
    this.puntosGanados,
    this.esLogro = false,
    this.esEvolucion = false,
  });

  final String titulo;
  final String subtitulo;
  final String icono;
  final int? puntosGanados;
  final bool esLogro;
  final bool esEvolucion;
}

class CelebracionOverlay extends StatefulWidget {
  const CelebracionOverlay({
    super.key,
    required this.child,
    this.activo = false,
    this.titulo = '¡Muy bien!',
    this.subtitulo = '¡Dibujo completado!',
    this.puntosGanados,
    this.itemsSecuencia,
    this.duracion = const Duration(milliseconds: 2400),
    this.onFin,
  });

  final Widget child;
  final bool activo;
  final String titulo;
  final String subtitulo;
  final int? puntosGanados;
  final List<CelebracionItem>? itemsSecuencia;
  final Duration duracion;
  final VoidCallback? onFin;

  @override
  State<CelebracionOverlay> createState() => _CelebracionOverlayState();
}

class _CelebracionOverlayState extends State<CelebracionOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _badgeScaleAnimation;
  late Animation<double> _badgeOpacityAnimation;
  late Animation<double> _particulasOpacityAnimation;
  List<_Particula> _particulas = [];
  bool _mostrarCelebracion = false;
  int _indiceSecuencia = 0;
  List<CelebracionItem> _items = [];

  static const List<Color> _paletaColores = [
    Color(0xFFFFD700), // Dorado
    Color(0xFFFF5722), // Naranja fuego
    Color(0xFF4CAF50), // Verde
    Color(0xFF29B6F6), // Celeste
    Color(0xFFAB47BC), // Violeta
    Color(0xFFE91E63), // Rosa
    Color(0xFFFFEB3B), // Amarillo
    Color(0xFF26A69A), // Turquesa
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duracion,
    );

    _badgeScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.15).chain(
          CurveTween(curve: Curves.easeOutBack),
        ),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.15, end: 1.0).chain(
          CurveTween(curve: Curves.easeInOut),
        ),
        weight: 15,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.85).chain(
          CurveTween(curve: Curves.easeIn),
        ),
        weight: 20,
      ),
    ]).animate(_controller);

    _badgeOpacityAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.0).chain(
          CurveTween(curve: Curves.easeOut),
        ),
        weight: 15,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 65,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0).chain(
          CurveTween(curve: Curves.easeIn),
        ),
        weight: 20,
      ),
    ]).animate(_controller);

    _particulasOpacityAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 70,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0).chain(
          CurveTween(curve: Curves.easeIn),
        ),
        weight: 30,
      ),
    ]).animate(_controller);

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (_indiceSecuencia + 1 < _items.length) {
          _indiceSecuencia++;
          _iniciarPasoActual();
        } else {
          if (mounted) {
            setState(() => _mostrarCelebracion = false);
          }
          widget.onFin?.call();
        }
      }
    });

    _prepararItems();
    if (widget.activo) {
      _iniciarCelebracion();
    }
  }

  void _prepararItems() {
    if (widget.itemsSecuencia != null && widget.itemsSecuencia!.isNotEmpty) {
      _items = List.from(widget.itemsSecuencia!);
    } else {
      _items = [
        CelebracionItem(
          titulo: widget.titulo,
          subtitulo: widget.subtitulo,
          puntosGanados: widget.puntosGanados,
        ),
      ];
    }
  }

  void _iniciarCelebracion() {
    _prepararItems();
    _indiceSecuencia = 0;
    _mostrarCelebracion = true;
    _iniciarPasoActual();
  }

  void _iniciarPasoActual() {
    _generarParticulas();
    if (mounted) {
      setState(() {});
    }
    _controller.forward(from: 0.0);
  }

  void _generarParticulas() {
    final random = math.Random();
    const cantidad = 55;
    _particulas = List.generate(cantidad, (index) {
      final angulo = (random.nextDouble() * math.pi) + (math.pi / 2);
      final velocidad = random.nextDouble() * 320 + 220;
      final formaIndex = random.nextInt(3);
      final forma = formaIndex == 0
          ? _FormaParticula.estrella
          : (formaIndex == 1
              ? _FormaParticula.rectangulo
              : _FormaParticula.circulo);

      return _Particula(
        xInicial: 0.5 + (random.nextDouble() - 0.5) * 0.35,
        yInicial: 0.38 + (random.nextDouble() - 0.5) * 0.15,
        vx: math.cos(angulo) * velocidad,
        vy: -math.sin(angulo) * velocidad,
        gravedad: random.nextDouble() * 260 + 380,
        tamano: random.nextDouble() * 8 + 8,
        color: _paletaColores[random.nextInt(_paletaColores.length)],
        forma: forma,
        rotacionInicial: random.nextDouble() * math.pi * 2,
        velocidadRotacion: (random.nextDouble() - 0.5) * 12,
        frecuenciaOnda: random.nextDouble() * 4 + 2,
        amplitudOnda: random.nextDouble() * 18 + 6,
      );
    });
  }

  @override
  void didUpdateWidget(CelebracionOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activo && !oldWidget.activo) {
      _iniciarCelebracion();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemActual = _items.isNotEmpty && _indiceSecuencia < _items.length
        ? _items[_indiceSecuencia]
        : CelebracionItem(
            titulo: widget.titulo,
            subtitulo: widget.subtitulo,
            puntosGanados: widget.puntosGanados,
          );

    return Stack(
      children: [
        widget.child,
        if (_mostrarCelebracion)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: false,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  if (_controller.value < 0.8) {
                    _controller.animateTo(1.0, duration: const Duration(milliseconds: 150));
                  }
                },
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    return Stack(
                      children: [
                        Opacity(
                          opacity: _particulasOpacityAnimation.value,
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _ConfetiPainter(
                              progreso: _controller.value,
                              particulas: _particulas,
                            ),
                          ),
                        ),
                        Center(
                          child: Opacity(
                            opacity: _badgeOpacityAnimation.value,
                            child: Transform.scale(
                              scale: _badgeScaleAnimation.value,
                              child: _BadgeCelebracion(
                                titulo: itemActual.titulo,
                                subtitulo: itemActual.subtitulo,
                                icono: itemActual.icono,
                                puntosGanados: itemActual.puntosGanados,
                                esLogro: itemActual.esLogro,
                                esEvolucion: itemActual.esEvolucion,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _BadgeCelebracion extends StatelessWidget {
  const _BadgeCelebracion({
    required this.titulo,
    required this.subtitulo,
    this.icono = '🎉 ⭐ 🎨',
    this.puntosGanados,
    this.esLogro = false,
    this.esEvolucion = false,
  });

  final String titulo;
  final String subtitulo;
  final String icono;
  final int? puntosGanados;
  final bool esLogro;
  final bool esEvolucion;

  @override
  Widget build(BuildContext context) {
    Color borderColor = Colors.amber.shade400;
    Color titleColor = Colors.orange.shade800;

    if (esEvolucion) {
      borderColor = const Color(0xFFAB47BC);
      titleColor = const Color(0xFF7B1FA2);
    } else if (esLogro) {
      borderColor = Colors.amber.shade500;
      titleColor = Colors.amber.shade900;
    }

    return Material(
      color: Colors.transparent,
      elevation: 12,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: borderColor,
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: (esEvolucion ? Colors.purple : Colors.orange).withValues(alpha: 0.28),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              icono,
              style: TextStyle(fontSize: (esLogro || esEvolucion) ? 48 : 42),
            ),
            const SizedBox(height: 8),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: (esLogro || esEvolucion) ? 24 : 28,
                fontWeight: FontWeight.w900,
                color: titleColor,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitulo,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: esLogro ? 20 : 18,
                fontWeight: FontWeight.bold,
                color: Colors.brown.shade800,
              ),
            ),
            if (puntosGanados != null && puntosGanados! > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.amber.shade400),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🏆 ', style: TextStyle(fontSize: 16)),
                    Text(
                      '+$puntosGanados puntos',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.brown.shade900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ConfetiPainter extends CustomPainter {
  _ConfetiPainter({
    required this.progreso,
    required this.particulas,
  });

  final double progreso;
  final List<_Particula> particulas;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progreso * 2.2;

    for (final p in particulas) {
      final xCentro = p.xInicial * size.width;
      final yCentro = p.yInicial * size.height;

      final onda = math.sin(progreso * math.pi * 2 * p.frecuenciaOnda) * p.amplitudOnda;
      final x = xCentro + (p.vx * t * 0.8) + onda;
      final y = yCentro + (p.vy * t) + (0.5 * p.gravedad * t * t);

      if (y > size.height + 40 || x < -40 || x > size.width + 40) continue;

      final paint = Paint()
        ..color = p.color
        ..style = PaintingStyle.fill;

      final rotacion = p.rotacionInicial + (p.velocidadRotacion * progreso);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rotacion);

      switch (p.forma) {
        case _FormaParticula.rectangulo:
          final flip = math.cos(rotacion * 1.5);
          final rect = Rect.fromCenter(
            center: Offset.zero,
            width: p.tamano * flip.abs(),
            height: p.tamano * 0.6,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(2)),
            paint,
          );
          break;

        case _FormaParticula.circulo:
          canvas.drawCircle(Offset.zero, p.tamano * 0.35, paint);
          break;

        case _FormaParticula.estrella:
          _dibujarEstrella(canvas, p.tamano * 0.65, paint);
          break;
      }

      canvas.restore();
    }
  }

  void _dibujarEstrella(Canvas canvas, double radio, Paint paint) {
    final path = Path();
    const puntos = 5;
    final radioInterno = radio * 0.45;

    for (var i = 0; i < puntos * 2; i++) {
      final r = i.isEven ? radio : radioInterno;
      final angulo = (i * math.pi) / puntos - (math.pi / 2);
      final x = r * math.cos(angulo);
      final y = r * math.sin(angulo);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ConfetiPainter oldDelegate) {
    return oldDelegate.progreso != progreso;
  }
}
