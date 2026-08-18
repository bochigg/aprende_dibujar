import 'package:flutter/material.dart';

import '../models/logro.dart';
import '../services/logros_service.dart';

class MisLogrosPage extends StatefulWidget {
  const MisLogrosPage({super.key});

  @override
  State<MisLogrosPage> createState() => _MisLogrosPageState();
}

class _MisLogrosPageState extends State<MisLogrosPage> {
  final _service = const LogrosService();
  late Future<List<Logro>> _logrosFuture;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  void _cargar() {
    _logrosFuture = _service.obtenerLogros();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        title: const Text('🏅 Mis Logros'),
        centerTitle: true,
      ),
      body: FutureBuilder<List<Logro>>(
        future: _logrosFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final logros = snapshot.data!;
          final desbloqueadosCount = logros.where((l) => l.desbloqueado).length;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _CabeceraResumen(
                desbloqueados: desbloqueadosCount,
                total: logros.length,
              ),
              const SizedBox(height: 16),
              ...logros.map((logro) => _TarjetaLogro(logro: logro)),
            ],
          );
        },
      ),
    );
  }
}

class _CabeceraResumen extends StatelessWidget {
  const _CabeceraResumen({
    required this.desbloqueados,
    required this.total,
  });

  final int desbloqueados;
  final int total;

  @override
  Widget build(BuildContext context) {
    final progreso = total == 0 ? 0.0 : desbloqueados / total;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.amber.shade100,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.amber.shade400, width: 2),
            ),
            child: const Center(
              child: Text('🏆', style: TextStyle(fontSize: 30)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '¡Tus medallas!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.brown.shade800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$desbloqueados de $total logros desbloqueados',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.brown.shade600,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 10,
                    value: progreso,
                    backgroundColor: const Color(0xFFFFF1D7),
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.orange),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaLogro extends StatelessWidget {
  const _TarjetaLogro({required this.logro});

  final Logro logro;

  @override
  Widget build(BuildContext context) {
    final estaDesbloqueado = logro.desbloqueado;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: estaDesbloqueado ? 3 : 1,
      color: estaDesbloqueado ? Colors.white : Colors.white.withValues(alpha: 0.65),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: estaDesbloqueado
              ? Colors.amber.shade300
              : Colors.black.withValues(alpha: 0.08),
          width: estaDesbloqueado ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: estaDesbloqueado ? Colors.amber.shade50 : Colors.grey.shade200,
                shape: BoxShape.circle,
                border: Border.all(
                  color: estaDesbloqueado ? Colors.amber.shade400 : Colors.grey.shade300,
                ),
              ),
              child: Center(
                child: Opacity(
                  opacity: estaDesbloqueado ? 1.0 : 0.45,
                  child: Text(
                    logro.icono,
                    style: const TextStyle(fontSize: 26),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          logro.nombre,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: estaDesbloqueado
                                ? Colors.brown.shade900
                                : Colors.brown.shade400,
                          ),
                        ),
                      ),
                      if (estaDesbloqueado)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  size: 14, color: Colors.green.shade800),
                              const SizedBox(width: 4),
                              Text(
                                '¡Conseguido!',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green.shade900,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Text(
                          '${logro.progresoActual} / ${logro.progresoObjetivo}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.brown.shade500,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    logro.descripcion,
                    style: TextStyle(
                      fontSize: 13,
                      color: estaDesbloqueado
                          ? Colors.brown.shade700
                          : Colors.brown.shade400,
                    ),
                  ),
                  if (!estaDesbloqueado) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        minHeight: 6,
                        value: logro.porcentajeProgreso,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.orange.shade300),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
