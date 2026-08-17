import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/dibujos.dart';
import '../models/creacion_guardada.dart';
import '../models/dibujo.dart';

class CreacionesService {
  const CreacionesService();

  static const _storageKey = 'creaciones.guardadas.v1';
  static const _migrationKey = 'creaciones.migracion_fotos_v1';

  Future<List<CreacionGuardada>> obtenerTodas() async {
    final prefs = await SharedPreferences.getInstance();
    await _migrarFotosAnteriores(prefs);
    return _leer(prefs)
        .where((creacion) => File(creacion.imageOriginalPath).existsSync())
        .toList(growable: false)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<CreacionGuardada> agregar({
    required Dibujo dibujo,
    required String imageOriginalPath,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final ahora = DateTime.now();
    final creacion = CreacionGuardada(
      id: '${dibujo.id}_${ahora.microsecondsSinceEpoch}',
      drawingId: dibujo.id,
      nombre: dibujo.nombre,
      categoria: dibujo.categoria,
      animationType: dibujo.animationType,
      imageOriginalPath: imageOriginalPath,
      createdAt: ahora,
    );
    final creaciones = _leer(prefs)..add(creacion);
    await _guardar(prefs, creaciones);
    // Guardar primero evita que la migración histórica vuelva a importar
    // como "anterior" la foto que acabamos de registrar.
    await _migrarFotosAnteriores(prefs);
    return creacion;
  }

  Future<void> actualizarProcesada(
    String creacionId,
    String imageProcessedPath,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final creaciones = _leer(prefs);
    final index = creaciones.indexWhere((item) => item.id == creacionId);
    if (index < 0) return;
    creaciones[index] = creaciones[index].copyWith(
      imageProcessedPath: imageProcessedPath,
    );
    await _guardar(prefs, creaciones);
  }

  List<CreacionGuardada> _leer(SharedPreferences prefs) {
    final contenido = prefs.getString(_storageKey);
    if (contenido == null || contenido.isEmpty) return <CreacionGuardada>[];
    try {
      final items = jsonDecode(contenido) as List<dynamic>;
      return items
          .map(
            (item) => CreacionGuardada.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } on Object {
      return <CreacionGuardada>[];
    }
  }

  Future<void> _guardar(
    SharedPreferences prefs,
    List<CreacionGuardada> creaciones,
  ) async {
    final contenido = jsonEncode(
      creaciones.map((creacion) => creacion.toJson()).toList(),
    );
    if (!await prefs.setString(_storageKey, contenido)) {
      throw StateError('No se pudo guardar la creación.');
    }
  }

  Future<void> _migrarFotosAnteriores(SharedPreferences prefs) async {
    if (prefs.getBool(_migrationKey) ?? false) return;
    final creaciones = _leer(prefs);
    final pathsGuardados = creaciones
        .map((creacion) => creacion.imageOriginalPath)
        .toSet();

    for (final dibujo in todosLosDibujos) {
      final path = prefs.getString('progreso.${dibujo.id}.fotoPath');
      if (path == null || pathsGuardados.contains(path)) continue;
      if (!await File(path).exists()) continue;
      final fecha = await File(path).lastModified();
      creaciones.add(
        CreacionGuardada(
          id: '${dibujo.id}_migrada_${fecha.microsecondsSinceEpoch}',
          drawingId: dibujo.id,
          nombre: dibujo.nombre,
          categoria: dibujo.categoria,
          animationType: dibujo.animationType,
          imageOriginalPath: path,
          createdAt: fecha,
        ),
      );
    }

    await _guardar(prefs, creaciones);
    await prefs.setBool(_migrationKey, true);
  }
}
