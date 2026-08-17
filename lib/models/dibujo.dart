import 'package:flutter/material.dart';

enum AnimationType {
  swim,
  walk,
  jump,
  fly,
  drive,
  rocket,
  float,
  spin,
  bounce,
  defaultAnimation;

  String get catalogValue => this == defaultAnimation ? 'default' : name;

  static AnimationType fromCatalog(String? value) {
    return AnimationType.values.firstWhere(
      (type) => type.catalogValue == value,
      orElse: () => AnimationType.defaultAnimation,
    );
  }
}

enum CategoriaDibujo {
  animales,
  vehiculos,
  objetos,
  espacio;

  String get nombre {
    switch (this) {
      case CategoriaDibujo.animales:
        return 'Animales';
      case CategoriaDibujo.vehiculos:
        return 'Vehículos';
      case CategoriaDibujo.objetos:
        return 'Objetos';
      case CategoriaDibujo.espacio:
        return 'Espacio';
    }
  }
}

class Dibujo {
  const Dibujo({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.emoji,
    required this.color,
    required this.dificultad,
    required this.edadSugerida,
    required this.puntos,
    this.animationType = AnimationType.defaultAnimation,
    this.assetFolder,
    this.pasos = const [],
  });

  final String id;
  final String nombre;
  final CategoriaDibujo categoria;
  final String emoji;
  final Color color;
  final String dificultad;
  final String edadSugerida;
  final int puntos;
  final AnimationType animationType;
  final String? assetFolder;
  final List<PasoDibujo> pasos;

  bool get disponible => assetFolder != null && pasos.isNotEmpty;

  int get totalPasos => pasos.length;

  String assetPaso(int index) {
    final folder = assetFolder;
    if (folder == null) {
      throw StateError('El dibujo $nombre todavía no tiene assets.');
    }

    final numeroPaso = (index + 1).toString().padLeft(2, '0');
    return '$folder/paso_$numeroPaso.png';
  }
}

class PasoDibujo {
  const PasoDibujo({required this.guia, this.instruccion});

  final String guia;
  final String? instruccion;
}
