import 'dart:io';

import 'package:flutter/material.dart';

import '../models/dibujo.dart';
import '../models/logro.dart';
import '../models/progreso_dibujo.dart';
import '../services/mascota_service.dart';
import '../widgets/celebracion_dibujo.dart';
import 'leccion_dibujo_page.dart';

class DibujoFinalizadoPage extends StatelessWidget {
  const DibujoFinalizadoPage({
    super.key,
    required this.dibujo,
    required this.progreso,
    this.celebrarAlIniciar = false,
    this.logrosDesbloqueados = const [],
    this.evolucionResultado,
  });

  final Dibujo dibujo;
  final ProgresoDibujo progreso;
  final bool celebrarAlIniciar;
  final List<Logro> logrosDesbloqueados;
  final EvolucionResultado? evolucionResultado;

  @override
  Widget build(BuildContext context) {
    final fotoPath = progreso.fotoPath;

    final itemsCelebracion = <CelebracionItem>[
      CelebracionItem(
        titulo: '¡Muy bien!',
        subtitulo: '¡${dibujo.nombre} completado!',
        puntosGanados: dibujo.puntos,
      ),
      ...logrosDesbloqueados.map(
        (logro) => CelebracionItem(
          titulo: '🏅 ¡Nuevo logro!',
          subtitulo: logro.nombre,
          icono: logro.icono,
          esLogro: true,
        ),
      ),
      if (evolucionResultado != null)
        CelebracionItem(
          titulo: '✨ ¡Tu mascota evolucionó!',
          subtitulo:
              '¡${evolucionResultado!.mascota.nombre} alcanzó su forma ${evolucionResultado!.nivelNuevo.nombreNivel}!',
          icono: evolucionResultado!.evolucion.emojiPlaceholder,
          esEvolucion: true,
        ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(title: Text(dibujo.nombre)),
      body: CelebracionOverlay(
        activo: celebrarAlIniciar,
        itemsSecuencia: itemsCelebracion,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(dibujo.emoji, style: const TextStyle(fontSize: 72)),
                  const SizedBox(height: 12),
                  const Text(
                    'Finalizado 100%',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Podés ver tu dibujo o empezar otra vez.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 24),
                  if (fotoPath != null) ...[
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => VerDibujoPage(
                            titulo: dibujo.nombre,
                            fotoPath: fotoPath,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.photo_rounded),
                      label: const Text('Ver mi dibujo'),
                    ),
                    const SizedBox(height: 10),
                  ],
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      if (!context.mounted) return;
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => LeccionDibujoPage(
                            dibujo: dibujo,
                            modoRehacer: true,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Rehacer el dibujo'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VerDibujoPage extends StatelessWidget {
  const VerDibujoPage({
    super.key,
    required this.titulo,
    required this.fotoPath,
  });

  final String titulo;
  final String fotoPath;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(title: Text('Mi $titulo')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            child: Image.file(
              File(fotoPath),
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}
