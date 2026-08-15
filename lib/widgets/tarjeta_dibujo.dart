import 'package:flutter/material.dart';

import '../models/dibujo.dart';
import '../models/progreso_dibujo.dart';
import '../pages/dibujo_finalizado_page.dart';
import '../pages/leccion_dibujo_page.dart';
import '../pages/proximamente_page.dart';
import '../services/progreso_dibujo_service.dart';

class TarjetaDibujo extends StatefulWidget {
  const TarjetaDibujo({super.key, required this.dibujo});

  final Dibujo dibujo;

  @override
  State<TarjetaDibujo> createState() => _TarjetaDibujoState();
}

class _TarjetaDibujoState extends State<TarjetaDibujo> {
  final _service = const ProgresoDibujoService();
  late Future<ProgresoDibujo> _progresoFuture;

  @override
  void initState() {
    super.initState();
    _progresoFuture = _service.obtener(widget.dibujo.id);
  }

  void _recargar() {
    if (!mounted) return;
    setState(() {
      _progresoFuture = _service.obtener(widget.dibujo.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ProgresoDibujo>(
      future: _progresoFuture,
      builder: (context, snapshot) {
        final progreso = snapshot.data ?? ProgresoDibujo.vacio;
        final detalle = _detalle(progreso);

        return Card(
          color: widget.dibujo.color,
          elevation: 4,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: InkWell(
            onTap: () => _abrir(context, progreso),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    widget.dibujo.emoji,
                    style: const TextStyle(fontSize: 46),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.dibujo.nombre,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detalle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _detalle(ProgresoDibujo progreso) {
    final dibujo = widget.dibujo;
    if (!dibujo.disponible) {
      return '${dibujo.dificultad} • Próximamente';
    }

    if (progreso.completado) {
      return 'Finalizado 100% • ${dibujo.edadSugerida} años';
    }

    final paso = progreso.ultimoPaso + 1;
    return '${dibujo.dificultad} • ${dibujo.edadSugerida} años • Paso $paso/${dibujo.totalPasos}';
  }

  Future<void> _abrir(BuildContext context, ProgresoDibujo progreso) async {
    final dibujo = widget.dibujo;
    if (!dibujo.disponible) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ProximamentePage(titulo: dibujo.nombre, emoji: dibujo.emoji),
        ),
      );
      _recargar();
      return;
    }

    if (progreso.completado) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              DibujoFinalizadoPage(dibujo: dibujo, progreso: progreso),
        ),
      );
      _recargar();
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LeccionDibujoPage(dibujo: dibujo),
      ),
    );
    _recargar();
  }
}
