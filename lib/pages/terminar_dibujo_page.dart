import 'package:flutter/material.dart';

import '../models/dibujo.dart';
import '../models/progreso_dibujo.dart';
import '../services/creaciones_service.dart';
import '../services/logros_service.dart';
import '../services/mascota_service.dart';
import '../services/progreso_dibujo_service.dart';
import 'dibujo_finalizado_page.dart';

class TerminarDibujoPage extends StatefulWidget {
  const TerminarDibujoPage({
    super.key,
    required this.dibujo,
    this.modoRehacer = false,
  });

  final Dibujo dibujo;
  final bool modoRehacer;

  @override
  State<TerminarDibujoPage> createState() => _TerminarDibujoPageState();
}

class _TerminarDibujoPageState extends State<TerminarDibujoPage> {
  final _service = const ProgresoDibujoService();
  final _creacionesService = const CreacionesService();
  final _logrosService = const LogrosService();
  final _mascotaService = const MascotaService();
  bool guardando = false;

  Future<void> completar({required bool conFoto}) async {
    setState(() => guardando = true);

    if (!conFoto) {
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    final fotoPath = await _service.tomarFoto(widget.dibujo);
    if (fotoPath == null) {
      if (!mounted) return;
      setState(() => guardando = false);
      return;
    }

    await _service.marcarCompletadoConFoto(widget.dibujo, fotoPath);
    await _creacionesService.agregar(
      dibujo: widget.dibujo,
      imageOriginalPath: fotoPath,
    );

    // Evaluar logros y evolución de mascota tras subir puntos
    final nuevosLogros = await _logrosService.evaluarYDesbloquearNuevos();
    final evolucion = await _mascotaService.evaluarEvolucionTrasProgreso();

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => DibujoFinalizadoPage(
          dibujo: widget.dibujo,
          progreso: ProgresoDibujo(
            ultimoPaso: widget.dibujo.totalPasos - 1,
            completado: true,
            fotoPath: fotoPath,
          ),
          celebrarAlIniciar: true,
          logrosDesbloqueados: nuevosLogros,
          evolucionResultado: evolucion,
        ),
      ),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(title: const Text('¡Terminaste!')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(widget.dibujo.emoji, style: const TextStyle(fontSize: 78)),
                const SizedBox(height: 12),
                const Text(
                  '¡Dibujo terminado!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Solo se suman puntos si tomás una foto del dibujo terminado.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, height: 1.25),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: guardando ? null : () => completar(conFoto: true),
                  icon: const Icon(Icons.photo_camera_rounded),
                  label: const Text('Tomar foto'),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: guardando ? null : () => completar(conFoto: false),
                  child: Text(
                    widget.modoRehacer
                        ? 'Volver sin cambios'
                        : 'Finalizar sin foto',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
