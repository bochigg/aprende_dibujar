import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_metadata.dart';
import '../data/dibujos.dart';
import '../models/mascota.dart';
import '../services/mascota_service.dart';
import '../services/progreso_global_service.dart';
import '../services/restablecer_app_service.dart';
import '../services/usuario_service.dart';
import '../widgets/categoria.dart';
import 'galeria_dibujos_page.dart';
import 'logros_page.dart';
import 'mascota_page.dart';
import 'mis_creaciones_page.dart';
import 'seleccionar_mascota_page.dart';

class InicioPage extends StatefulWidget {
  const InicioPage({super.key});

  @override
  State<InicioPage> createState() => _InicioPageState();
}

class _InicioPageState extends State<InicioPage> {
  final _progresoService = const ProgresoGlobalService();
  final _restablecerService = const RestablecerAppService();
  final _usuarioService = const UsuarioService();
  final _mascotaService = const MascotaService();

  late Future<ProgresoGlobal> _resumenFuture;
  late Future<ResumenDibujos> _dibujosFuture;
  late Future<String?> _nombreFuture;
  late Future<MascotaDefinicion?> _mascotaFuture;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pedirNombreSiHaceFalta();
    });
  }

  void _cargarDatos() {
    _resumenFuture = _progresoService.obtenerResumen();
    _dibujosFuture = _progresoService.obtenerResumenDibujos();
    _nombreFuture = _usuarioService.obtenerNombre();
    _mascotaFuture = _mascotaService.obtenerMascotaSeleccionada();
  }

  void _recargar() {
    setState(() {
      _cargarDatos();
    });
  }

  Future<void> _pedirNombreSiHaceFalta() async {
    final nombre = await _nombreFuture;
    if (!mounted || nombre != null) {
      return;
    }
    await _editarNombre(esPrimeraVez: true);
  }

  Future<void> _editarNombre({required bool esPrimeraVez}) async {
    final controlador = TextEditingController(
      text: await _usuarioService.obtenerNombre() ?? '',
    );

    if (!mounted) {
      return;
    }

    final nuevoNombre = await showDialog<String>(
      context: context,
      barrierDismissible: !esPrimeraVez,
      builder: (context) {
        return AlertDialog(
          title: Text(esPrimeraVez ? '¿Cómo te llamás?' : 'Cambiar nombre'),
          content: TextField(
            controller: controlador,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'Tu nombre'),
            onSubmitted: (value) => Navigator.of(context).pop(value),
          ),
          actions: [
            if (!esPrimeraVez)
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controlador.text),
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );

    if (nuevoNombre == null) {
      if (esPrimeraVez && mounted) {
        await _pedirNombreSiHaceFalta();
      }
      return;
    }

    await _usuarioService.guardarNombre(nuevoNombre);
    if (mounted) {
      _recargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        title: const Text(
          '🎨 Aprende a Dibujar',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'Configuración',
            onSelected: (value) {
              if (value == 'restablecer') {
                _confirmarRestablecerTodo();
              } else if (value == 'acerca_app') {
                _mostrarAcercaDe();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'acerca_app',
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: Colors.orange),
                    SizedBox(width: 10),
                    Text('Acerca de esta app'),
                  ],
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'restablecer',
                child: Row(
                  children: [
                    Icon(Icons.delete_forever_rounded, color: Colors.red),
                    SizedBox(width: 10),
                    Text('Restablecer todo'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FutureBuilder<String?>(
                future: _nombreFuture,
                builder: (context, snapshot) {
                  final nombre = snapshot.data ?? 'Usuario';
                  return _SaludoUsuario(
                    nombre: nombre,
                    onEditar: () => _editarNombre(esPrimeraVez: false),
                  );
                },
              ),
              const SizedBox(height: 14),
              FutureBuilder<ProgresoGlobal>(
                future: _resumenFuture,
                builder: (context, snapshot) {
                  final resumen = snapshot.data;
                  if (resumen == null) {
                    return const _ProgresoCabeceraCargando();
                  }
                  return _ProgresoCabecera(resumen: resumen, onTap: _recargar);
                },
              ),
              const SizedBox(height: 12),
              FutureBuilder<ResumenDibujos>(
                future: _dibujosFuture,
                builder: (context, snapshot) {
                  final resumen = snapshot.data;
                  if (resumen == null) {
                    return const SizedBox.shrink();
                  }

                  final progreso = resumen.total == 0
                      ? 0.0
                      : resumen.completados / resumen.total;

                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: 0.18),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.orange.withValues(alpha: 0.08),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: Text('🏆', style: TextStyle(fontSize: 26)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '¡Vas genial!',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.brown.shade800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Llevás ${resumen.completados} de ${resumen.total} dibujos terminados.',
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
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        Colors.orange,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              const Text(
                '¿Qué querés dibujar?',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 18),
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 15,
                mainAxisSpacing: 15,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  Categoria(
                    emoji: '🐶',
                    nombre: 'Animales',
                    color: Colors.green,
                    onTap: () => Navigator.of(context)
                        .push(
                          MaterialPageRoute<void>(
                            builder: (_) => GaleriaDibujosPage(
                              titulo: 'Animales',
                              dibujos: dibujosAnimales,
                            ),
                          ),
                        )
                        .then((_) => _recargar()),
                  ),
                  Categoria(
                    emoji: '🚗',
                    nombre: 'Vehículos',
                    color: Colors.blue,
                    onTap: () => Navigator.of(context)
                        .push(
                          MaterialPageRoute<void>(
                            builder: (_) => GaleriaDibujosPage(
                              titulo: 'Vehículos',
                              dibujos: dibujosVehiculos,
                            ),
                          ),
                        )
                        .then((_) => _recargar()),
                  ),
                  Categoria(
                    emoji: '🏠',
                    nombre: 'Objetos',
                    color: Colors.orange,
                    onTap: () => Navigator.of(context)
                        .push(
                          MaterialPageRoute<void>(
                            builder: (_) => GaleriaDibujosPage(
                              titulo: 'Objetos',
                              dibujos: dibujosObjetos,
                            ),
                          ),
                        )
                        .then((_) => _recargar()),
                  ),
                  Categoria(
                    emoji: '🚀',
                    nombre: 'Espacio',
                    color: Colors.purple,
                    onTap: () => Navigator.of(context)
                        .push(
                          MaterialPageRoute<void>(
                            builder: (_) => GaleriaDibujosPage(
                              titulo: 'Espacio',
                              dibujos: dibujosEspacio,
                            ),
                          ),
                        )
                        .then((_) => _recargar()),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              const Text(
                'Tu mascota, logros y creaciones',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Tu compañero de dibujo, medallas conseguidas y álbum de fotos.',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.brown.shade700,
                ),
              ),
              const SizedBox(height: 14),
              FutureBuilder<MascotaDefinicion?>(
                future: _mascotaFuture,
                builder: (context, snapshot) {
                  final mascota = snapshot.data;
                  return _BotonMiMascota(
                    mascota: mascota,
                    onTap: () {
                      if (mascota == null) {
                        Navigator.of(context)
                            .push(
                              MaterialPageRoute<void>(
                                builder: (_) => const SeleccionarMascotaPage(),
                              ),
                            )
                            .then((_) => _recargar());
                      } else {
                        Navigator.of(context)
                            .push(
                              MaterialPageRoute<void>(
                                builder: (_) => const MiMascotaPage(),
                              ),
                            )
                            .then((_) => _recargar());
                      }
                    },
                  );
                },
              ),
              const SizedBox(height: 12),
              _BotonMisLogros(
                onTap: () => Navigator.of(context)
                    .push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MisLogrosPage(),
                      ),
                    )
                    .then((_) => _recargar()),
              ),
              const SizedBox(height: 12),
              _BotonMisCreaciones(
                onTap: () => Navigator.of(context)
                    .push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MisCreacionesPage(),
                      ),
                    )
                    .then((_) => _recargar()),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmarSalida(context),
                  icon: const Icon(Icons.exit_to_app_rounded),
                  label: const Text('Salir de la aplicación'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                    side: BorderSide(color: Colors.red.shade300),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Column(
                  children: [
                    Text(
                      'Desarrollado por $appNombre Ver $appVersion',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.brown.shade500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextButton.icon(
                      onPressed: () => _mostrarAcercaDeBonito(context),
                      icon: const Icon(Icons.info_outline_rounded),
                      label: const Text('Acerca de'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _mostrarAcercaDe() async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFFFBF0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
          actionsPadding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          title: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text('🎨', style: TextStyle(fontSize: 22)),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Lo que desarrolla',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Aprende a Dibujar es una app para dibujar paso a paso. Ayuda a los chicos a desarrollar creatividad, coordinación, concentración y a usar la mente mientras se divierten.',
                style: TextStyle(
                  fontSize: 15,
                  height: 1.35,
                  color: Colors.brown.shade800,
                ),
              ),
              const SizedBox(height: 16),
              _InfoAcercaDe(
                icono: '👨‍💻',
                titulo: 'Sirve para',
                valor: 'dibujar y aprender',
              ),
              const SizedBox(height: 10),
              _InfoAcercaDe(
                icono: '🧠',
                titulo: 'Ayuda a',
                valor: 'usar la mente y la creatividad',
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Entendido'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmarRestablecerTodo() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restablecer todo'),
        content: const Text(
          '¿Estás seguro? Se borrarán el nombre, los puntos, el progreso y todas las fotos guardadas. Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.delete_forever_rounded),
            label: const Text('Borrar todo'),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) {
      return;
    }

    try {
      await _restablecerService.restablecerTodo();
      if (!mounted) {
        return;
      }
      _recargar();
      await _editarNombre(esPrimeraVez: true);
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo restablecer la aplicación.')),
      );
    }
  }
}

Future<void> _confirmarSalida(BuildContext context) async {
  final salir = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Salir de la aplicación'),
      content: const Text('¿Estás seguro de que querés salir?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.exit_to_app_rounded),
          label: const Text('Salir'),
          style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
        ),
      ],
    ),
  );

  if (salir == true) {
    if (Platform.isAndroid) {
      const canal = MethodChannel('aprende_dibujar/app');
      await canal.invokeMethod<void>('exitApp');
    } else {
      await SystemNavigator.pop(animated: true);
    }
  }
}

class _BotonMiMascota extends StatelessWidget {
  const _BotonMiMascota({
    required this.mascota,
    required this.onTap,
  });

  final MascotaDefinicion? mascota;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tieneMascota = mascota != null;
    final color = tieneMascota ? Color(mascota!.colorHex) : const Color(0xFF00897B);

    return Material(
      color: color,
      borderRadius: BorderRadius.circular(18),
      elevation: 5,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            children: [
              Text(
                tieneMascota ? mascota!.emojiBase : '🐾',
                style: const TextStyle(fontSize: 38),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tieneMascota ? 'Mi mascota: ${mascota!.nombre}' : 'Elegí tu mascota',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tieneMascota
                          ? 'Ver sus evoluciones y nivel'
                          : 'Elegí un compañero de dibujo',
                      style: const TextStyle(color: Color(0xFFE0F2F1), fontSize: 14),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _BotonMisLogros extends StatelessWidget {
  const _BotonMisLogros({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFE65100),
      borderRadius: BorderRadius.circular(18),
      elevation: 5,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: const Row(
            children: [
              Text('🏅', style: TextStyle(fontSize: 38)),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mis logros',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Ver mis medallas y desafíos',
                      style: TextStyle(color: Color(0xFFFFE0B2), fontSize: 14),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _BotonMisCreaciones extends StatelessWidget {
  const _BotonMisCreaciones({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF7E57C2),
      borderRadius: BorderRadius.circular(18),
      elevation: 5,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: const Row(
            children: [
              Icon(Icons.photo_album_rounded, size: 42, color: Colors.white),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mis creaciones',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Abrir mi álbum de dibujos',
                      style: TextStyle(color: Color(0xFFEDE7F6), fontSize: 14),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _mostrarAcercaDeBonito(BuildContext context) async {
  await showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: const Color(0xFFFFFBF0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
        actionsPadding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
        title: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('🎨', style: TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Acerca de',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aprende a Dibujar está pensada para practicar paso a paso de forma simple y divertida.',
              style: TextStyle(
                fontSize: 15,
                height: 1.35,
                color: Colors.brown.shade800,
              ),
            ),
            const SizedBox(height: 16),
            _InfoAcercaDe(
              icono: '👨‍💻',
              titulo: 'Desarrollado por',
              valor: appNombre,
            ),
            const SizedBox(height: 10),
            _InfoAcercaDe(icono: '🏷️', titulo: 'Versión', valor: appVersion),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Entendido'),
          ),
        ],
      );
    },
  );
}

class _InfoAcercaDe extends StatelessWidget {
  const _InfoAcercaDe({
    required this.icono,
    required this.titulo,
    required this.valor,
  });

  final String icono;
  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Text(icono, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$titulo $valor',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.brown.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaludoUsuario extends StatelessWidget {
  const _SaludoUsuario({required this.nombre, required this.onEditar});

  final String nombre;
  final VoidCallback onEditar;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hola, $nombre',
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Seguimos practicando paso a paso.',
                style: TextStyle(fontSize: 15, color: Colors.brown.shade700),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onEditar,
          icon: const Icon(Icons.edit),
          tooltip: 'Cambiar nombre',
        ),
      ],
    );
  }
}

class _ProgresoCabeceraCargando extends StatelessWidget {
  const _ProgresoCabeceraCargando();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 112,
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _ProgresoCabecera extends StatelessWidget {
  const _ProgresoCabecera({required this.resumen, required this.onTap});

  final ProgresoGlobal resumen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color(resumen.colorHex);
    final tramo =
        (resumen.puntosNivelSiguiente == 0
                ? 1
                : resumen.puntosNivelSiguiente - resumen.nivelBase)
            .clamp(1, 999999);
    final fraction = resumen.puntosParaSiguienteNivel == 0
        ? 1.0
        : (resumen.puntosNivelActual / tramo).clamp(0.0, 1.0);

    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.2),
              color.withValues(alpha: 0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(resumen.icono, style: const TextStyle(fontSize: 34)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    resumen.nivelNombre,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${resumen.puntosTotales} pts',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 12,
                value: resumen.puntosParaSiguienteNivel == 0 ? 1 : fraction,
                backgroundColor: Colors.white,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              resumen.puntosParaSiguienteNivel == 0
                  ? 'Nivel máximo alcanzado'
                  : '${resumen.puntosParaSiguienteNivel} puntos para el siguiente nivel',
              style: TextStyle(
                color: Colors.brown.shade700,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
