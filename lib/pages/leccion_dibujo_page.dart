import 'package:flutter/material.dart';

import '../models/dibujo.dart';
import '../services/progreso_dibujo_service.dart';
import 'terminar_dibujo_page.dart';

class LeccionDibujoPage extends StatefulWidget {
  const LeccionDibujoPage({
    super.key,
    required this.dibujo,
    this.modoRehacer = false,
  });

  final Dibujo dibujo;
  final bool modoRehacer;

  @override
  State<LeccionDibujoPage> createState() => _LeccionDibujoPageState();
}

class _LeccionDibujoPageState extends State<LeccionDibujoPage> {
  final _service = const ProgresoDibujoService();
  int pasoActual = 0;
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarProgreso();
  }

  Future<void> cargarProgreso() async {
    if (widget.modoRehacer) {
      if (!mounted) return;
      setState(() {
        pasoActual = 0;
        cargando = false;
      });
      return;
    }

    final progreso = await _service.obtener(widget.dibujo.id);
    if (!mounted) return;
    setState(() {
      pasoActual = progreso.ultimoPaso.clamp(0, widget.dibujo.totalPasos - 1);
      cargando = false;
    });
  }

  void cambiarPaso(int diferencia) {
    final nuevoPaso = pasoActual + diferencia;
    setState(() => pasoActual = nuevoPaso);
    if (!widget.modoRehacer) {
      _service.guardarPaso(widget.dibujo.id, nuevoPaso);
    }
  }

  void volverAlInicio() {
    setState(() => pasoActual = 0);
    if (!widget.modoRehacer) {
      _service.guardarPaso(widget.dibujo.id, 0);
    }
  }

  Future<void> finalizar() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TerminarDibujoPage(
          dibujo: widget.dibujo,
          modoRehacer: widget.modoRehacer,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dibujo = widget.dibujo;
    final paso = dibujo.pasos[pasoActual];
    final imagenActual = dibujo.assetPaso(pasoActual);
    final esPrimero = pasoActual == 0;
    final esUltimo = pasoActual == dibujo.totalPasos - 1;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        title: Text('Dibujemos un ${dibujo.nombre.toLowerCase()}'),
      ),
      body: SafeArea(
        child: cargando
            ? const Center(child: CircularProgressIndicator())
            : _LeccionContenido(
                dibujo: dibujo,
                pasoActual: pasoActual,
                guia: paso.guia,
                imagenActual: imagenActual,
                esPrimero: esPrimero,
                esUltimo: esUltimo,
                onAnterior: () => cambiarPaso(-1),
                onSiguiente: () => cambiarPaso(1),
                onInicio: volverAlInicio,
                onFinalizar: finalizar,
                esRehacer: widget.modoRehacer,
              ),
      ),
    );
  }
}

class _LeccionContenido extends StatelessWidget {
  const _LeccionContenido({
    required this.dibujo,
    required this.pasoActual,
    required this.guia,
    required this.imagenActual,
    required this.esPrimero,
    required this.esUltimo,
    required this.onAnterior,
    required this.onSiguiente,
    required this.onInicio,
    required this.onFinalizar,
    required this.esRehacer,
  });

  final Dibujo dibujo;
  final int pasoActual;
  final String guia;
  final String imagenActual;
  final bool esPrimero;
  final bool esUltimo;
  final VoidCallback onAnterior;
  final VoidCallback onSiguiente;
  final VoidCallback onInicio;
  final VoidCallback onFinalizar;
  final bool esRehacer;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final esTabletOAncho = constraints.maxWidth >= 700;
        final contenido = esTabletOAncho
            ? Row(
                children: [
                  Expanded(flex: 3, child: _ImagenPaso(path: imagenActual)),
                  const SizedBox(width: 18),
                  Expanded(
                    flex: 2,
                    child: _PanelGuia(
                      dibujo: dibujo,
                      pasoActual: pasoActual,
                      guia: guia,
                    ),
                  ),
                ],
              )
            : Column(
                children: [
                  _PanelGuia(
                    dibujo: dibujo,
                    pasoActual: pasoActual,
                    guia: guia,
                  ),
                  const SizedBox(height: 12),
                  Expanded(child: _ImagenPaso(path: imagenActual)),
                ],
              );

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              Expanded(child: contenido),
              const SizedBox(height: 14),
              _ControlesLeccion(
                esPrimero: esPrimero,
                esUltimo: esUltimo,
                onAnterior: onAnterior,
                onSiguiente: onSiguiente,
                onInicio: onInicio,
                onFinalizar: onFinalizar,
                esRehacer: esRehacer,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PanelGuia extends StatelessWidget {
  const _PanelGuia({
    required this.dibujo,
    required this.pasoActual,
    required this.guia,
  });

  final Dibujo dibujo;
  final int pasoActual;
  final String guia;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: dibujo.color.withValues(alpha: 0.35)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Paso ${pasoActual + 1} de ${dibujo.totalPasos}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            guia,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 17, height: 1.25),
          ),
        ],
      ),
    );
  }
}

class _ImagenPaso extends StatelessWidget {
  const _ImagenPaso({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 3,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Image.asset(
          path,
          key: ValueKey(path),
          fit: BoxFit.contain,
          width: double.infinity,
          height: double.infinity,
        ),
      ),
    );
  }
}

class _ControlesLeccion extends StatelessWidget {
  const _ControlesLeccion({
    required this.esPrimero,
    required this.esUltimo,
    required this.onAnterior,
    required this.onSiguiente,
    required this.onInicio,
    required this.onFinalizar,
    required this.esRehacer,
  });

  final bool esPrimero;
  final bool esUltimo;
  final VoidCallback onAnterior;
  final VoidCallback onSiguiente;
  final VoidCallback onInicio;
  final VoidCallback onFinalizar;
  final bool esRehacer;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.tonalIcon(
            onPressed: esPrimero ? null : onAnterior,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Anterior'),
          ),
        ),
        if (esUltimo) ...[
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.tonalIcon(
              onPressed: onInicio,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Inicio'),
            ),
          ),
        ],
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            onPressed: esUltimo ? onFinalizar : onSiguiente,
            icon: Icon(
              esUltimo
                  ? Icons.check_circle_rounded
                  : Icons.arrow_forward_rounded,
            ),
            label: Text(
              esUltimo ? (esRehacer ? 'Guardar' : 'Finalizar') : 'Siguiente',
            ),
          ),
        ),
      ],
    );
  }
}
