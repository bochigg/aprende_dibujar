import 'package:flutter/material.dart';

import '../models/mascota.dart';
import '../services/mascota_service.dart';
import '../services/progreso_global_service.dart';
import '../widgets/mascota_avatar.dart';
import 'seleccionar_mascota_page.dart';

class MiMascotaPage extends StatefulWidget {
  const MiMascotaPage({super.key});

  @override
  State<MiMascotaPage> createState() => _MiMascotaPageState();
}

class _MiMascotaPageState extends State<MiMascotaPage> {
  final _mascotaService = const MascotaService();
  final _progresoService = const ProgresoGlobalService();

  late Future<MascotaDefinicion?> _mascotaFuture;
  late Future<ProgresoGlobal> _progresoFuture;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  void _cargar() {
    _mascotaFuture = _mascotaService.obtenerMascotaSeleccionada();
    _progresoFuture = _progresoService.obtenerResumen();
  }

  void _recargar() {
    setState(() {
      _cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        title: const Text('🐾 Mi Mascota'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_horiz_rounded),
            tooltip: 'Cambiar mascota',
            onPressed: () async {
              final cambio = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => const SeleccionarMascotaPage(esCambio: true),
                ),
              );
              if (cambio == true && mounted) {
                _recargar();
              }
            },
          ),
        ],
      ),
      body: FutureBuilder<MascotaDefinicion?>(
        future: _mascotaFuture,
        builder: (context, snapshotMascota) {
          if (snapshotMascota.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final mascota = snapshotMascota.data;
          if (mascota == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🐾', style: TextStyle(fontSize: 64)),
                    const SizedBox(height: 16),
                    const Text(
                      '¡Aún no tenés una mascota!',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Elegí un compañero para que dibuje con vos y evolucione a tu lado.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SeleccionarMascotaPage(),
                          ),
                        );
                        _recargar();
                      },
                      icon: const Icon(Icons.pets_rounded),
                      label: const Text('Elegir compañero'),
                    ),
                  ],
                ),
              ),
            );
          }

          return FutureBuilder<ProgresoGlobal>(
            future: _progresoFuture,
            builder: (context, snapshotProgreso) {
              if (snapshotProgreso.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final resumen = snapshotProgreso.data!;
              final nivelActual = NivelEvolucion.desdeNivelNombre(resumen.nivelNombre);
              final evolucionActual = mascota.evolucionPara(nivelActual);
              final colorMascota = Color(mascota.colorHex);

              final tramo = (resumen.puntosNivelSiguiente == 0
                      ? 1
                      : resumen.puntosNivelSiguiente - resumen.nivelBase)
                  .clamp(1, 999999);
              final fraccion = resumen.puntosParaSiguienteNivel == 0
                  ? 1.0
                  : (resumen.puntosNivelActual / tramo).clamp(0.0, 1.0);

              return ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  // Tarjeta central de la mascota
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: colorMascota.withValues(alpha: 0.35), width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: colorMascota.withValues(alpha: 0.12),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        MascotaAvatar(
                          mascota: mascota,
                          nivel: nivelActual,
                          tamano: 140,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          mascota.nombre,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            color: Colors.brown.shade900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: Color(resumen.colorHex).withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Color(resumen.colorHex)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(resumen.icono, style: const TextStyle(fontSize: 18)),
                              const SizedBox(width: 6),
                              Text(
                                'Nivel ${resumen.nivelNombre} • ${evolucionActual.nombreEtapa}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.brown.shade900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          evolucionActual.descripcion,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.brown.shade700,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 18),
                        // Barra de progreso hacia la siguiente evolución
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            minHeight: 12,
                            value: fraccion,
                            backgroundColor: const Color(0xFFFFF1D7),
                            valueColor: AlwaysStoppedAnimation<Color>(colorMascota),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${resumen.puntosTotales} pts',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.brown.shade600,
                              ),
                            ),
                            Text(
                              resumen.puntosParaSiguienteNivel == 0
                                  ? '¡Evolución máxima alcanzada!'
                                  : '${resumen.puntosParaSiguienteNivel} pts para evolucionar',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.brown.shade800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  // Botón para cambiar mascota
                  OutlinedButton.icon(
                    onPressed: () async {
                      final cambio = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => const SeleccionarMascotaPage(esCambio: true),
                        ),
                      );
                      if (cambio == true && mounted) {
                        _recargar();
                      }
                    },
                    icon: const Icon(Icons.swap_horiz_rounded),
                    label: const Text('Cambiar mascota'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.brown.shade800,
                      side: BorderSide(color: Colors.orange.shade300, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),

                  const SizedBox(height: 24),
                  const Text(
                    'Etapas de evolución',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.brown,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Lista de las 5 evoluciones
                  ...NivelEvolucion.values.map((nivel) {
                    final alcanzado = nivel.etapa <= nivelActual.etapa;
                    final evo = mascota.evolucionPara(nivel);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: alcanzado ? 3 : 1,
                      color: alcanzado ? Colors.white : Colors.white.withValues(alpha: 0.6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: alcanzado
                              ? Color(resumen.colorHex).withValues(alpha: 0.5)
                              : Colors.grey.shade300,
                          width: alcanzado ? 2 : 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            MascotaAvatar(
                              mascota: mascota,
                              nivel: nivel,
                              tamano: 60,
                              bloqueado: !alcanzado,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '${nivel.iconoNivel} ${nivel.nombreNivel}',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: alcanzado
                                              ? Colors.orange.shade900
                                              : Colors.grey.shade600,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (alcanzado)
                                        Icon(Icons.check_circle_rounded,
                                            size: 16, color: Colors.green.shade700)
                                      else
                                        Text(
                                          'Requiere ${nivel.puntosMinimos} pts',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    alcanzado ? evo.nombreEtapa : '??? (Bloqueado)',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: alcanzado
                                          ? Colors.brown.shade900
                                          : Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    alcanzado
                                        ? evo.descripcion
                                        : 'Seguí dibujando para descubrir esta forma secreta.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: alcanzado
                                          ? Colors.brown.shade700
                                          : Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
