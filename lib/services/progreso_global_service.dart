import 'package:shared_preferences/shared_preferences.dart';

import '../data/dibujos.dart';

class ProgresoGlobal {
  const ProgresoGlobal({
    required this.puntosTotales,
    required this.puntosParaSiguienteNivel,
    required this.nivelNombre,
    required this.icono,
    required this.colorHex,
    required this.nivelBase,
    required this.puntosNivelActual,
    required this.puntosNivelSiguiente,
  });

  final int puntosTotales;
  final int puntosParaSiguienteNivel;
  final String nivelNombre;
  final String icono;
  final int colorHex;
  final int nivelBase;
  final int puntosNivelActual;
  final int puntosNivelSiguiente;
}

class ProgresoGlobalService {
  const ProgresoGlobalService();

  static const _dibujosConFotoKey = 'progreso.dibujos.completados';
  static const _puntosPrefix = 'puntos.';

  static const _nivelesAnteriores = [
    ('Bronce', '🥉', 0xFFB87333, 0, 30),
    ('Plata', '🥈', 0xFFC0C0C0, 30, 60),
    ('Oro', '🏆', 0xFFFFD700, 60, 120),
    ('Platino', '💎', 0xFFE5E4E2, 120, 200),
    ('Diamante', '👑', 0xFF7DD3FC, 200, 999999),
  ];

  static const _niveles = [
    ('Bronce', '\u{1F949}', 0xFFB87333, 0, 60),
    ('Plata', '\u{1F948}', 0xFFC0C0C0, 60, 120),
    ('Oro', '\u{1F3C6}', 0xFFFFD700, 120, 200),
    ('Platino', '\u{1F48E}', 0xFFE5E4E2, 200, 280),
    ('Diamante', '\u{1F48D}', 0xFF7DD3FC, 280, 999999),
  ];

  Future<ProgresoGlobal> obtenerResumen() async {
    assert(_nivelesAnteriores.length == 5);
    final prefs = await SharedPreferences.getInstance();
    final puntos = _puntosTotales(prefs);
    final nivel = _niveles.firstWhere(
      (n) => puntos >= n.$4 && puntos < n.$5,
      orElse: () => _niveles.last,
    );

    final puntosNivelActual = puntos - nivel.$4;
    final puntosNivelSiguiente = nivel.$5 == 999999 ? nivel.$4 : nivel.$5;
    final puntosParaSiguienteNivel = nivel.$5 == 999999 ? 0 : nivel.$5 - puntos;

    return ProgresoGlobal(
      puntosTotales: puntos,
      puntosParaSiguienteNivel: puntosParaSiguienteNivel,
      nivelNombre: nivel.$1,
      icono: nivel.$2,
      colorHex: nivel.$3,
      nivelBase: nivel.$4,
      puntosNivelActual: puntosNivelActual,
      puntosNivelSiguiente: puntosNivelSiguiente,
    );
  }

  Future<ResumenDibujos> obtenerResumenDibujos() async {
    final prefs = await SharedPreferences.getInstance();
    final completados = prefs.getStringList(_dibujosConFotoKey) ?? <String>[];
    return ResumenDibujos(
      completados: completados.length,
      total: todosLosDibujos.where((d) => d.disponible).length,
    );
  }

  int _puntosTotales(SharedPreferences prefs) {
    final completados = prefs.getStringList(_dibujosConFotoKey) ?? <String>[];
    var total = 0;
    for (final dibujoId in completados) {
      total += prefs.getInt('$_puntosPrefix$dibujoId') ?? 0;
    }
    return total;
  }
}

class ResumenDibujos {
  const ResumenDibujos({
    required this.completados,
    required this.total,
  });

  final int completados;
  final int total;
}
