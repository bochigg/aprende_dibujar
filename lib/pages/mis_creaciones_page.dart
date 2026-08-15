import 'dart:io';

import 'package:flutter/material.dart';

import '../data/dibujos.dart';
import '../models/dibujo.dart';
import '../services/progreso_dibujo_service.dart';

class MisCreacionesPage extends StatefulWidget {
  const MisCreacionesPage({super.key});

  @override
  State<MisCreacionesPage> createState() => _MisCreacionesPageState();
}

class _MisCreacionesPageState extends State<MisCreacionesPage> {
  final _progresoService = const ProgresoDibujoService();
  late Future<List<_CreacionGuardada>> _creacionesFuture;

  @override
  void initState() {
    super.initState();
    _creacionesFuture = _cargarCreaciones();
  }

  Future<List<_CreacionGuardada>> _cargarCreaciones() async {
    final creaciones = <_CreacionGuardada>[];
    for (final dibujo in todosLosDibujos) {
      final progreso = await _progresoService.obtener(dibujo.id);
      final fotoPath = progreso.fotoPath;
      if (fotoPath != null && await File(fotoPath).exists()) {
        creaciones.add(_CreacionGuardada(dibujo: dibujo, fotoPath: fotoPath));
      }
    }
    return creaciones;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        backgroundColor: const Color(0xFF7E57C2),
        foregroundColor: Colors.white,
        title: const Text(
          'Mis creaciones',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: FutureBuilder<List<_CreacionGuardada>>(
        future: _creacionesFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final creaciones = snapshot.data!;
          if (creaciones.isEmpty) {
            return const _AlbumVacio();
          }
          return _AlbumCreaciones(creaciones: creaciones);
        },
      ),
    );
  }
}

class _AlbumCreaciones extends StatelessWidget {
  const _AlbumCreaciones({required this.creaciones});

  final List<_CreacionGuardada> creaciones;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 28),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF7),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFD7C7A8), width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 14,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mi álbum de dibujos',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            '${creaciones.length} ${creaciones.length == 1 ? 'creación guardada' : 'creaciones guardadas'}',
            style: TextStyle(
              color: Colors.brown.shade600,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tocá una imagen para verla más grande.',
            style: TextStyle(
              color: Colors.brown.shade500,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 18,
                childAspectRatio: 0.78,
              ),
              itemCount: creaciones.length,
              itemBuilder: (context, index) =>
                  _FotoAlbum(creacion: creaciones[index]),
            ),
          ),
        ],
      ),
    );
  }
}

class _FotoAlbum extends StatelessWidget {
  const _FotoAlbum({required this.creacion});

  final _CreacionGuardada creacion;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: 4,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _VisorCreacionPage(creacion: creacion),
          ),
        ),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Expanded(
                child: Hero(
                  tag: creacion.fotoPath,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(creacion.fotoPath),
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const ColoredBox(
                        color: Color(0xFFFFE0B2),
                        child: Center(child: Icon(Icons.broken_image_outlined)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                creacion.dibujo.nombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              const Text(
                'Tocá para ampliar',
                style: TextStyle(fontSize: 11, color: Colors.black54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VisorCreacionPage extends StatelessWidget {
  const _VisorCreacionPage({required this.creacion});

  final _CreacionGuardada creacion;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            minScale: 0.8,
            maxScale: 5,
            child: Center(
              child: Hero(
                tag: creacion.fotoPath,
                child: Image.file(
                  File(creacion.fotoPath),
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.broken_image_outlined,
                    size: 80,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: SafeArea(
              child: IconButton.filled(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: 'Cerrar',
                icon: const Icon(Icons.close_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.65),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 70,
            bottom: 18,
            child: SafeArea(
              child: Text(
                creacion.dibujo.nombre,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlbumVacio extends StatelessWidget {
  const _AlbumVacio();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.photo_album_rounded,
              size: 92,
              color: Color(0xFF7E57C2),
            ),
            const SizedBox(height: 18),
            const Text(
              'Tu álbum está esperando',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Text(
              'Cuando termines un dibujo y le saques una foto, aparecerá aquí para que puedas mostrarlo como en un pequeño libro de recuerdos.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                height: 1.4,
                color: Colors.brown.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreacionGuardada {
  const _CreacionGuardada({required this.dibujo, required this.fotoPath});

  final Dibujo dibujo;
  final String fotoPath;
}
