import 'package:shared_preferences/shared_preferences.dart';

import '../data/dibujos.dart';
import '../models/dibujo.dart';
import '../models/logro.dart';
import 'creaciones_service.dart';

class LogrosService {
  const LogrosService({
    this.creacionesService = const CreacionesService(),
  });

  final CreacionesService creacionesService;

  static const _desbloqueadosKey = 'logros.desbloqueados';
  static const _dibujosConFotoKey = 'progreso.dibujos.completados';

  static const idPrimerArtista = 'primer_artista';
  static const idEnMarcha = 'en_marcha';
  static const idGranDibujante = 'gran_dibujante';
  static const idMaestroLapiz = 'maestro_lapiz';
  static const idAmigoAnimales = 'amigo_animales';
  static const idSobreRuedas = 'sobre_ruedas';
  static const idColeccionista = 'coleccionista';
  static const idExploradorEspacial = 'explorador_espacial';
  static const idMaestroEspacio = 'maestro_espacio';

  Future<List<Logro>> obtenerLogros() async {
    final prefs = await SharedPreferences.getInstance();
    final desbloqueados = (prefs.getStringList(_desbloqueadosKey) ?? <String>[]).toSet();
    final completadosIds = (prefs.getStringList(_dibujosConFotoKey) ?? <String>[]).toSet();
    final creaciones = await creacionesService.obtenerTodas();

    return _calcularLogros(
      desbloqueadosIds: desbloqueados,
      completadosIds: completadosIds,
      totalCreaciones: creaciones.length,
    );
  }

  Future<List<Logro>> evaluarYDesbloquearNuevos() async {
    final prefs = await SharedPreferences.getInstance();
    final desbloqueadosPreviamente = (prefs.getStringList(_desbloqueadosKey) ?? <String>[]).toSet();
    final completadosIds = (prefs.getStringList(_dibujosConFotoKey) ?? <String>[]).toSet();
    final creaciones = await creacionesService.obtenerTodas();

    final todos = _calcularLogros(
      desbloqueadosIds: desbloqueadosPreviamente,
      completadosIds: completadosIds,
      totalCreaciones: creaciones.length,
    );

    final nuevos = <Logro>[];
    final listaActualizada = Set<String>.from(desbloqueadosPreviamente);

    for (final logro in todos) {
      if (logro.desbloqueado && !desbloqueadosPreviamente.contains(logro.id)) {
        nuevos.add(logro);
        listaActualizada.add(logro.id);
      }
    }

    if (nuevos.isNotEmpty) {
      await prefs.setStringList(_desbloqueadosKey, listaActualizada.toList());
    }

    return nuevos;
  }

  List<Logro> _calcularLogros({
    required Set<String> desbloqueadosIds,
    required Set<String> completadosIds,
    required int totalCreaciones,
  }) {
    final todos = todosLosDibujos.where((d) => d.disponible).toList();
    final animalesDisponibles = todos.where((d) => d.categoria == CategoriaDibujo.animales).toList();
    final vehiculosDisponibles = todos.where((d) => d.categoria == CategoriaDibujo.vehiculos).toList();
    final espacioDisponibles = todos.where((d) => d.categoria == CategoriaDibujo.espacio).toList();

    final totalCompletados = completadosIds.length;
    final animalesCompletados = animalesDisponibles.where((d) => completadosIds.contains(d.id)).length;
    final vehiculosCompletados = vehiculosDisponibles.where((d) => completadosIds.contains(d.id)).length;
    final espacioCompletados = espacioDisponibles.where((d) => completadosIds.contains(d.id)).length;

    final vehiculosTotal = vehiculosDisponibles.length;
    final espacioTotal = espacioDisponibles.length;

    Logro buildLogro({
      required String id,
      required String nombre,
      required String descripcion,
      required String icono,
      required int progresoActual,
      required int progresoObjetivo,
    }) {
      final cumplioRequisito = progresoObjetivo > 0 && progresoActual >= progresoObjetivo;
      final estaDesbloqueado = desbloqueadosIds.contains(id) || cumplioRequisito;
      return Logro(
        id: id,
        nombre: nombre,
        descripcion: descripcion,
        icono: icono,
        progresoActual: progresoActual.clamp(0, progresoObjetivo),
        progresoObjetivo: progresoObjetivo,
        desbloqueado: estaDesbloqueado,
      );
    }

    return [
      buildLogro(
        id: idPrimerArtista,
        nombre: 'Primer artista',
        descripcion: 'Completar 1 dibujo.',
        icono: '🎨',
        progresoActual: totalCompletados,
        progresoObjetivo: 1,
      ),
      buildLogro(
        id: idEnMarcha,
        nombre: 'En marcha',
        descripcion: 'Completar 5 dibujos.',
        icono: '🚀',
        progresoActual: totalCompletados,
        progresoObjetivo: 5,
      ),
      buildLogro(
        id: idGranDibujante,
        nombre: 'Gran dibujante',
        descripcion: 'Completar 10 dibujos.',
        icono: '🌟',
        progresoActual: totalCompletados,
        progresoObjetivo: 10,
      ),
      buildLogro(
        id: idMaestroLapiz,
        nombre: 'Maestro del lápiz',
        descripcion: 'Completar 20 dibujos.',
        icono: '👑',
        progresoActual: totalCompletados,
        progresoObjetivo: 20,
      ),
      buildLogro(
        id: idAmigoAnimales,
        nombre: 'Amigo de los animales',
        descripcion: 'Completar 5 dibujos de Animales.',
        icono: '🐾',
        progresoActual: animalesCompletados,
        progresoObjetivo: 5,
      ),
      buildLogro(
        id: idSobreRuedas,
        nombre: 'Sobre ruedas',
        descripcion: 'Completar todos los dibujos de Vehículos.',
        icono: '🚗',
        progresoActual: vehiculosCompletados,
        progresoObjetivo: vehiculosTotal,
      ),
      buildLogro(
        id: idColeccionista,
        nombre: 'Coleccionista',
        descripcion: 'Guardar al menos 5 fotos en Mis creaciones.',
        icono: '🖼️',
        progresoActual: totalCreaciones,
        progresoObjetivo: 5,
      ),
      buildLogro(
        id: idExploradorEspacial,
        nombre: 'Explorador espacial',
        descripcion: 'Completar 3 dibujos de Espacio.',
        icono: '🪐',
        progresoActual: espacioCompletados,
        progresoObjetivo: 3,
      ),
      buildLogro(
        id: idMaestroEspacio,
        nombre: 'Maestro del espacio',
        descripcion: 'Completar todos los dibujos de Espacio.',
        icono: '☄️',
        progresoActual: espacioCompletados,
        progresoObjetivo: espacioTotal,
      ),
    ];
  }
}
