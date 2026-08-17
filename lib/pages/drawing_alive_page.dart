import 'dart:io';

import 'package:flutter/material.dart';

import '../models/creacion_guardada.dart';
import '../services/creaciones_service.dart';
import '../services/drawing_image_processor.dart';
import '../widgets/drawing_animation.dart';
import 'mis_creaciones_page.dart';

class DrawingAlivePage extends StatefulWidget {
  const DrawingAlivePage({super.key, required this.creacion});

  final CreacionGuardada creacion;

  @override
  State<DrawingAlivePage> createState() => _DrawingAlivePageState();
}

class _DrawingAlivePageState extends State<DrawingAlivePage> {
  final _processor = const DrawingImageProcessor();
  final _creacionesService = const CreacionesService();
  late Future<String> _imageFuture;
  var _replaySignal = 0;

  @override
  void initState() {
    super.initState();
    _imageFuture = _prepareImage();
  }

  Future<String> _prepareImage() async {
    final processed = widget.creacion.imageProcessedPath;
    if (processed != null &&
        DrawingImageProcessor.isCurrentResult(processed) &&
        await File(processed).exists()) {
      return processed;
    }
    try {
      final path = await _processor.process(
        sourcePath: widget.creacion.imageOriginalPath,
        creationId: widget.creacion.id,
      );
      await _creacionesService.actualizarProcesada(widget.creacion.id, path);
      return path;
    } on Object {
      return widget.creacion.imageOriginalPath;
    }
  }

  void _openAlbum() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const MisCreacionesPage()),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        title: const Text('¡Tu dibujo cobró vida!'),
        backgroundColor: const Color(0xFF7E57C2),
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<String>(
        future: _imageFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const _ProcessingView();
          }
          return Column(
            children: [
              Expanded(
                child: DrawingAnimation(
                  imagePath: snapshot.data!,
                  animationType: widget.creacion.animationType,
                  replaySignal: _replaySignal,
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () => setState(() => _replaySignal++),
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('Otra vez'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openAlbum,
                        icon: const Icon(Icons.photo_album_rounded),
                        label: const Text('Mis dibujos'),
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text('Volver'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ProcessingView extends StatelessWidget {
  const _ProcessingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('✨', style: TextStyle(fontSize: 74)),
          SizedBox(height: 18),
          CircularProgressIndicator(),
          SizedBox(height: 18),
          Text(
            'Preparando tu dibujo…',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 6),
          Text('¡En un momento va a cobrar vida!'),
        ],
      ),
    );
  }
}
