import 'package:shared_preferences/shared_preferences.dart';

import '../models/mascota.dart';
import 'progreso_global_service.dart';

class EvolucionResultado {
  const EvolucionResultado({
    required this.mascota,
    required this.nivelAnterior,
    required this.nivelNuevo,
    required this.evolucion,
  });

  final MascotaDefinicion mascota;
  final NivelEvolucion nivelAnterior;
  final NivelEvolucion nivelNuevo;
  final EvolucionInfo evolucion;
}

class MascotaService {
  const MascotaService({
    this.progresoGlobalService = const ProgresoGlobalService(),
  });

  final ProgresoGlobalService progresoGlobalService;

  static const _mascotaKey = 'mascota.seleccionada';
  static const _nivelCelebradoKey = 'mascota.nivel_celebrado';

  Future<String?> obtenerIdMascotaSeleccionada() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_mascotaKey);
  }

  Future<MascotaDefinicion?> obtenerMascotaSeleccionada() async {
    final id = await obtenerIdMascotaSeleccionada();
    if (id == null) return null;
    return CatalogoMascotas.porId(id);
  }

  Future<void> seleccionarMascota(String mascotaId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_mascotaKey, mascotaId);

    // Al seleccionar o cambiar de mascota, si no se había registrado un nivel celebrado,
    // sincronizamos con el nivel global actual para evitar una falsa celebración inmediata.
    final resumen = await progresoGlobalService.obtenerResumen();
    final nivelCelebrado = prefs.getString(_nivelCelebradoKey);
    if (nivelCelebrado == null) {
      await prefs.setString(_nivelCelebradoKey, resumen.nivelNombre);
    }
  }

  Future<EvolucionResultado?> evaluarEvolucionTrasProgreso() async {
    final mascota = await obtenerMascotaSeleccionada();
    if (mascota == null) return null;

    final prefs = await SharedPreferences.getInstance();
    final resumen = await progresoGlobalService.obtenerResumen();
    final nivelActual = NivelEvolucion.desdeNivelNombre(resumen.nivelNombre);

    final nivelCelebradoStr = prefs.getString(_nivelCelebradoKey);
    final nivelCelebrado = nivelCelebradoStr != null
        ? NivelEvolucion.desdeNivelNombre(nivelCelebradoStr)
        : NivelEvolucion.bronce;

    // Solo celebramos si el nivel actual es estrictamente mayor al nivel ya celebrado
    if (nivelActual.etapa > nivelCelebrado.etapa) {
      await prefs.setString(_nivelCelebradoKey, nivelActual.nombreNivel);
      final evolucion = mascota.evolucionPara(nivelActual);
      return EvolucionResultado(
        mascota: mascota,
        nivelAnterior: nivelCelebrado,
        nivelNuevo: nivelActual,
        evolucion: evolucion,
      );
    }

    return null;
  }
}
