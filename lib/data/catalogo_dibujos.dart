import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/dibujo.dart';

class CatalogoDibujos {
  CatalogoDibujos._(this.todos);

  final List<Dibujo> todos;

  static CatalogoDibujos? _instance;

  static CatalogoDibujos get instance {
    final instancia = _instance;
    if (instancia == null) {
      throw StateError(
        'El catálogo de dibujos todavía no fue inicializado. '
        'Llamá a CatalogoDibujos.inicializar() antes de usarlo.',
      );
    }
    return instancia;
  }

  static Future<void> inicializar() async {
    _instance = await cargar();
  }

  static Future<CatalogoDibujos> cargar() async {
    final jsonString = await rootBundle.loadString(
      'assets/drawings/catalogo_dibujos.json',
    );
    final data = jsonDecode(jsonString) as Map<String, dynamic>;
    final dibujos = (data['dibujos'] as List<dynamic>)
        .map((item) => _parseDibujo(item as Map<String, dynamic>))
        .toList(growable: false);
    return CatalogoDibujos._(dibujos);
  }

  List<Dibujo> porCategoria(CategoriaDibujo categoria) {
    return todos
        .where((dibujo) => dibujo.categoria == categoria)
        .toList(growable: false);
  }

  Dibujo? porId(String id) {
    for (final dibujo in todos) {
      if (dibujo.id == id) {
        return dibujo;
      }
    }
    return null;
  }

  static Dibujo _parseDibujo(Map<String, dynamic> json) {
    final categoria = _parseCategoria(json['categoria'] as String);
    final pasosJson = (json['pasos'] as List<dynamic>? ?? const []);
    final pasos = pasosJson
        .map(
          (item) => PasoDibujo(
            guia: (item as Map<String, dynamic>)['guia'] as String,
            instruccion: item['instruccion'] as String?,
          ),
        )
        .toList(growable: false);

    return Dibujo(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      categoria: categoria,
      emoji: json['emoji'] as String,
      color: _colorFromHex(json['color'] as String),
      dificultad: json['dificultad'] as String,
      edadSugerida: json['edadSugerida'] as String,
      puntos: json['puntos'] as int,
      animationType: AnimationType.fromCatalog(
        json['animationType'] as String?,
      ),
      assetFolder: json['assetFolder'] as String?,
      pasos: pasos,
    );
  }

  static CategoriaDibujo _parseCategoria(String value) {
    switch (value) {
      case 'animales':
        return CategoriaDibujo.animales;
      case 'vehiculos':
        return CategoriaDibujo.vehiculos;
      case 'objetos':
        return CategoriaDibujo.objetos;
      case 'espacio':
        return CategoriaDibujo.espacio;
      default:
        throw FormatException('Categoría desconocida: $value');
    }
  }

  static Color _colorFromHex(String value) {
    var hex = value.replaceFirst('#', '');
    if (hex.length == 6) {
      hex = 'FF$hex';
    }
    return Color(int.parse(hex, radix: 16));
  }
}
