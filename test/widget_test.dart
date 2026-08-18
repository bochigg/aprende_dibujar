import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aprende_dibujar/main.dart';
import 'package:aprende_dibujar/data/catalogo_dibujos.dart';
import 'package:aprende_dibujar/models/creacion_guardada.dart';
import 'package:aprende_dibujar/models/dibujo.dart';
import 'package:aprende_dibujar/models/logro.dart';
import 'package:aprende_dibujar/models/mascota.dart';
import 'package:aprende_dibujar/models/progreso_dibujo.dart';
import 'package:aprende_dibujar/pages/dibujo_finalizado_page.dart';
import 'package:aprende_dibujar/pages/logros_page.dart';
import 'package:aprende_dibujar/pages/seleccionar_mascota_page.dart';
import 'package:aprende_dibujar/services/drawing_image_processor.dart';
import 'package:aprende_dibujar/services/logros_service.dart';
import 'package:aprende_dibujar/services/mascota_service.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await CatalogoDibujos.inicializar();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({'usuario.nombre': 'Usuario'});
  });

  testWidgets('las tarjetas de galeria entran en pantallas bajas', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const AprendeADibujarApp());
    await tester.tap(find.text('Animales'));
    await tester.pumpAndSettle();

    expect(find.text('Perro'), findsOneWidget);
    expect(find.text('Gato'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la pantalla principal muestra el nivel de progreso', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'usuario.nombre': 'Usuario',
      'progreso.dibujos.completados': [
        'animales_perro',
        'animales_gato',
        'animales_conejo',
      ],
      'puntos.animales_perro': 10,
      'puntos.animales_gato': 10,
      'puntos.animales_conejo': 10,
    });

    await tester.pumpWidget(const AprendeADibujarApp());
    await tester.pumpAndSettle();

    expect(find.text('Bronce'), findsOneWidget);
    expect(find.text('30 pts'), findsOneWidget);
    expect(find.text('30 puntos para el siguiente nivel'), findsOneWidget);
  });

  testWidgets('la leccion funciona en celular y permite volver al inicio', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const AprendeADibujarApp());
    await tester.tap(find.text('Animales'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gato'));
    await tester.pumpAndSettle();

    expect(find.text('Dibujemos un gato'), findsOneWidget);
    expect(find.text('Paso 1 de 12'), findsOneWidget);
    expect(
      find.text('Dibuja un óvalo grande para la cabeza y sus guías.'),
      findsOneWidget,
    );

    for (var i = 0; i < 11; i++) {
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Paso 12 de 12'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Finalizar'), findsOneWidget);

    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    expect(find.text('Paso 1 de 12'), findsOneWidget);
  });

  testWidgets('la leccion se adapta a tablet', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1024, 768));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const AprendeADibujarApp());
    await tester.tap(find.text('Animales'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perro'));
    await tester.pumpAndSettle();

    expect(find.text('Dibujemos un perro'), findsOneWidget);
    expect(find.text('Paso 1 de 12'), findsOneWidget);
    expect(find.text('Dibuja una cabeza redonda grande.'), findsOneWidget);
  });

  testWidgets('muestra los vehiculos disponibles', (tester) async {
    await tester.pumpWidget(const AprendeADibujarApp());

    expect(find.text('¿Qué querés dibujar?'), findsOneWidget);

    await tester.tap(find.text('Vehículos'));
    await tester.pumpAndSettle();
    expect(find.text('Auto'), findsOneWidget);
    expect(find.text('Camión'), findsOneWidget);

    await tester.tap(find.text('Auto'));
    await tester.pumpAndSettle();
    expect(find.text('Dibujemos un auto'), findsOneWidget);
    expect(find.text('Paso 1 de 9'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Objetos'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Objetos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Objetos'));
    await tester.pumpAndSettle();
    expect(find.text('TunTunSahur'), findsOneWidget);
    expect(find.textContaining('Medio'), findsOneWidget);
  });

  testWidgets('muestra dibujo finalizado y permite rehacer', (tester) async {
    SharedPreferences.setMockInitialValues({
      'usuario.nombre': 'Usuario',
      'progreso.animales_gato.ultimoPaso': 9,
      'progreso.animales_gato.completado': true,
      'progreso.dibujos.completados': ['animales_gato'],
      'puntos.animales_gato': 10,
    });

    await tester.pumpWidget(const AprendeADibujarApp());
    await tester.tap(find.text('Animales'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Finalizado 100%'), findsOneWidget);

    await tester.tap(find.text('Gato'));
    await tester.pumpAndSettle();
    expect(find.text('Rehacer el dibujo'), findsOneWidget);

    await tester.tap(find.text('Rehacer el dibujo'));
    await tester.pumpAndSettle();
    expect(find.text('Dibujemos un gato'), findsOneWidget);
    expect(find.text('Paso 1 de 12'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Animales'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Finalizado 100%'), findsOneWidget);
  });

  test('el catálogo define animaciones extensibles', () {
    final catalogo = CatalogoDibujos.instance;
    expect(catalogo.porId('animales_pez')!.animationType, AnimationType.swim);
    expect(
      catalogo.porId('vehiculos_auto')!.animationType,
      AnimationType.drive,
    );
    expect(catalogo.porId('animales_gato')!.animationType, AnimationType.jump);
  });

  test('una creación conserva sus metadatos al persistirse', () {
    final creacion = CreacionGuardada(
      id: 'creacion_1',
      drawingId: 'animales_pez',
      nombre: 'Pez',
      categoria: CategoriaDibujo.animales,
      animationType: AnimationType.swim,
      imageOriginalPath: '/dibujos/pez.jpg',
      imageProcessedPath: '/dibujos/procesadas/pez.png',
      createdAt: DateTime.utc(2026, 8, 15),
    );
    final restaurada = CreacionGuardada.fromJson(creacion.toJson());

    expect(restaurada.drawingId, creacion.drawingId);
    expect(restaurada.animationType, AnimationType.swim);
    expect(restaurada.imageProcessedPath, creacion.imageProcessedPath);
    expect(restaurada.createdAt, creacion.createdAt);
  });

  test('el procesador separa el dibujo de la mesa y la hoja', () {
    final photo = img.Image(width: 500, height: 400, numChannels: 4);
    for (var y = 0; y < photo.height; y++) {
      for (var x = 0; x < photo.width; x++) {
        final isPaper = x >= 70 && x <= 430 && y >= 35 && y <= 365;
        final dx = x - 250;
        final dy = y - 200;
        final isDrawing = dx * dx + dy * dy <= 65 * 65;
        if (isDrawing) {
          photo.setPixelRgba(x, y, 35, 35, 35, 255);
        } else if (isPaper) {
          photo.setPixelRgba(x, y, 246, 244, 240, 255);
        } else {
          photo.setPixelRgba(x, y, 105, 63, 38, 255);
        }
      }
    }

    final result = DrawingImageProcessor.processDecodedImage(photo);

    expect(result.width, lessThan(220));
    expect(result.height, lessThan(220));
    expect(result.getPixel(0, 0).a, lessThan(20));
    expect(result.getPixel(result.width ~/ 2, result.height ~/ 2).a, 255);
  });

  testWidgets(
    'finalizar sin foto vuelve al inicio sin actualizar un widget desmontado',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'usuario.nombre': 'Usuario',
        'progreso.animales_gato.ultimoPaso': 11,
      });

      await tester.pumpWidget(const AprendeADibujarApp());
      await tester.tap(find.text('Animales'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gato'));
      await tester.pumpAndSettle();

      expect(find.text('Paso 12 de 12'), findsOneWidget);
      await tester.tap(find.text('Finalizar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finalizar sin foto'));
      await tester.pumpAndSettle();

      expect(find.text('¿Qué querés dibujar?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'muestra los objetos disponibles y permite abrir jarron con flor',
    (tester) async {
      await tester.pumpWidget(const AprendeADibujarApp());
      await tester.scrollUntilVisible(
        find.text('Objetos'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Objetos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Objetos'));
      await tester.pumpAndSettle();

      expect(find.text('Jarrón con flor'), findsOneWidget);
      expect(find.text('TunTunSahur'), findsOneWidget);
      expect(find.text('PC de escritorio'), findsOneWidget);

      await tester.tap(find.text('Jarrón con flor'));
      await tester.pumpAndSettle();
      expect(find.text('Dibujemos un jarrón con flor'), findsOneWidget);
      expect(find.text('Paso 1 de 6'), findsOneWidget);
    },
  );

  testWidgets(
    'muestra los dibujos de espacio y permite abrir meteorito',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const AprendeADibujarApp());
      await tester.scrollUntilVisible(
        find.text('Espacio'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Espacio'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Espacio'));
      await tester.pumpAndSettle();

      expect(find.text('Saturno'), findsOneWidget);
      expect(find.text('Luna'), findsOneWidget);
      expect(find.text('Cohete'), findsOneWidget);
      expect(find.text('OVNI'), findsOneWidget);
      expect(find.text('Astronauta'), findsOneWidget);
      expect(find.text('Meteorito'), findsOneWidget);

      await tester.tap(find.text('Meteorito'));
      await tester.pumpAndSettle();
      expect(find.text('Dibujemos un meteorito'), findsOneWidget);
      expect(find.text('Paso 1 de 8'), findsOneWidget);
      expect(
        find.text('Dibuja un círculo grande e irregular con bordes ondulados.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('la celebracion se muestra y desaparece sin bloquear la pantalla final', (
    tester,
  ) async {
    final dibujo = CatalogoDibujos.instance.porId('animales_perro')!;
    const progreso = ProgresoDibujo(
      ultimoPaso: 11,
      completado: true,
      fotoPath: null,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DibujoFinalizadoPage(
          dibujo: dibujo,
          progreso: progreso,
          celebrarAlIniciar: true,
        ),
      ),
    );

    // Al inicio debe estar visible el mensaje festivo
    expect(find.text('¡Muy bien!'), findsOneWidget);
    expect(find.text('¡Perro completado!'), findsOneWidget);
    expect(find.text('+14 puntos'), findsOneWidget);

    // Avanzar el tiempo de animación (2.5 segundos)
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    // La pantalla final queda accesible y utilizable
    expect(find.text('Finalizado 100%'), findsOneWidget);
    expect(find.text('Rehacer el dibujo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('Sistema de Logros', () {
    test('desbloquea Primer artista al completar 1 dibujo y calcula progreso X / N', () async {
      SharedPreferences.setMockInitialValues({
        'progreso.dibujos.completados': ['animales_perro'],
      });

      const service = LogrosService();
      final logros = await service.obtenerLogros();

      final primerArtista = logros.firstWhere((l) => l.id == LogrosService.idPrimerArtista);
      expect(primerArtista.desbloqueado, isTrue);
      expect(primerArtista.progresoActual, 1);
      expect(primerArtista.progresoObjetivo, 1);

      final enMarcha = logros.firstWhere((l) => l.id == LogrosService.idEnMarcha);
      expect(enMarcha.desbloqueado, isFalse);
      expect(enMarcha.progresoActual, 1);
      expect(enMarcha.progresoObjetivo, 5);
      expect(enMarcha.porcentajeProgreso, closeTo(0.2, 0.001));
    });

    test('no desbloquea logros duplicados al reevaluar', () async {
      SharedPreferences.setMockInitialValues({
        'progreso.dibujos.completados': ['animales_perro'],
        'logros.desbloqueados': [LogrosService.idPrimerArtista],
      });

      const service = LogrosService();
      final nuevos = await service.evaluarYDesbloquearNuevos();
      expect(nuevos, isEmpty);
    });

    test('desbloquea Sobre ruedas al completar todos los vehiculos disponibles del catalogo', () async {
      final vehiculos = CatalogoDibujos.instance
          .porCategoria(CategoriaDibujo.vehiculos)
          .where((d) => d.disponible)
          .map((d) => d.id)
          .toList();

      expect(vehiculos.length, 3);

      SharedPreferences.setMockInitialValues({
        'progreso.dibujos.completados': vehiculos,
      });

      const service = LogrosService();
      final logros = await service.obtenerLogros();

      final sobreRuedas = logros.firstWhere((l) => l.id == LogrosService.idSobreRuedas);
      expect(sobreRuedas.desbloqueado, isTrue);
      expect(sobreRuedas.progresoActual, 3);
      expect(sobreRuedas.progresoObjetivo, 3);
    });

    test('desbloquea multiples logros en una sola evaluacion', () async {
      final espacioIds = CatalogoDibujos.instance
          .porCategoria(CategoriaDibujo.espacio)
          .where((d) => d.disponible)
          .map((d) => d.id)
          .take(5)
          .toList();

      SharedPreferences.setMockInitialValues({
        'progreso.dibujos.completados': espacioIds,
      });

      const service = LogrosService();
      final nuevos = await service.evaluarYDesbloquearNuevos();
      final idsNuevos = nuevos.map((l) => l.id).toSet();

      expect(idsNuevos, contains(LogrosService.idPrimerArtista));
      expect(idsNuevos, contains(LogrosService.idEnMarcha));
      expect(idsNuevos, contains(LogrosService.idExploradorEspacial));
    });

    testWidgets('MisLogrosPage muestra logros desbloqueados y bloqueados correctamente', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'progreso.dibujos.completados': ['animales_perro'],
        'logros.desbloqueados': [LogrosService.idPrimerArtista],
      });

      await tester.pumpWidget(const MaterialApp(home: MisLogrosPage()));
      await tester.pumpAndSettle();

      expect(find.text('🏅 Mis Logros'), findsOneWidget);
      expect(find.text('Primer artista'), findsOneWidget);
      expect(find.text('¡Conseguido!'), findsOneWidget);
      expect(find.text('En marcha'), findsOneWidget);
      expect(find.text('Amigo de los animales'), findsOneWidget);
      expect(find.text('1 / 5'), findsNWidgets(2));
    });

    testWidgets('la pantalla principal permite abrir Mis Logros', (tester) async {
      await tester.pumpWidget(const AprendeADibujarApp());
      await tester.scrollUntilVisible(
        find.text('Mis logros'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Mis logros'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mis logros'));
      await tester.pumpAndSettle();

      expect(find.text('🏅 Mis Logros'), findsOneWidget);
      expect(find.text('¡Tus medallas!'), findsOneWidget);
    });
  });

  group('Sistema de Mascotas y Evolución', () {
    test('usuario sin mascota seleccionada inicialmente', () async {
      SharedPreferences.setMockInitialValues({});
      const service = MascotaService();
      final mascota = await service.obtenerMascotaSeleccionada();
      expect(mascota, isNull);
    });

    test('seleccionar Dragon y persistir correctamente la seleccion', () async {
      SharedPreferences.setMockInitialValues({});
      const service = MascotaService();
      await service.seleccionarMascota(CatalogoMascotas.idDragon);

      final mascota = await service.obtenerMascotaSeleccionada();
      expect(mascota, isNotNull);
      expect(mascota!.id, CatalogoMascotas.idDragon);
      expect(mascota.nombre, 'Dragón');
    });

    test('cambiar de Dragon a Gato y mantener progreso intacto', () async {
      SharedPreferences.setMockInitialValues({
        'mascota.seleccionada': CatalogoMascotas.idDragon,
        'progreso.dibujos.completados': ['animales_perro', 'animales_gato'],
      });

      const service = MascotaService();
      await service.seleccionarMascota(CatalogoMascotas.idGato);

      final mascota = await service.obtenerMascotaSeleccionada();
      expect(mascota!.id, CatalogoMascotas.idGato);
      expect(mascota.nombre, 'Gato');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('progreso.dibujos.completados')?.length, 2);
    });

    test('etapas de evolucion por nivel mapeadas correctamente (Bronce a Diamante)', () {
      final dragon = CatalogoMascotas.porId(CatalogoMascotas.idDragon)!;

      expect(dragon.evolucionPara(NivelEvolucion.bronce).nombreEtapa, 'Dragoncito Bebé');
      expect(dragon.evolucionPara(NivelEvolucion.plata).nombreEtapa, 'Dragón Ágil');
      expect(dragon.evolucionPara(NivelEvolucion.oro).nombreEtapa, 'Dragón Guardián');
      expect(dragon.evolucionPara(NivelEvolucion.platino).nombreEtapa, 'Dragón Místico');
      expect(dragon.evolucionPara(NivelEvolucion.diamante).nombreEtapa, 'Dragón Supremo');
    });

    test('detectar correctamente una subida real de nivel y no repetir celebracion', () async {
      // Comenzamos con 1 dibujo completado (14 pts -> Bronce)
      SharedPreferences.setMockInitialValues({
        'mascota.seleccionada': CatalogoMascotas.idDragon,
        'mascota.nivel_celebrado': 'Bronce',
        'progreso.animales_perro.fotoPath': 'mock/path.png',
        'progreso.dibujos.completados': ['animales_perro'],
      });

      const service = MascotaService();
      // En Bronce con nivel ya celebrado en Bronce, no debe evolucionar
      final evoInicial = await service.evaluarEvolucionTrasProgreso();
      expect(evoInicial, isNull);

      // Ahora simulamos que completa varios dibujos alcanzando nivel Plata (ej. 5 dibujos = 70 pts)
      final cincoDibujos = [
        'animales_perro',
        'animales_gato',
        'animales_conejo',
        'animales_pez',
        'animales_tortuga',
      ];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('progreso.dibujos.completados', cincoDibujos);
      for (final id in cincoDibujos) {
        await prefs.setInt('puntos.$id', 14);
        await prefs.setString('progreso.$id.fotoPath', 'mock/$id.png');
      }

      // Debe detectar la evolución a Plata
      final evoPlata = await service.evaluarEvolucionTrasProgreso();
      expect(evoPlata, isNotNull);
      expect(evoPlata!.nivelNuevo, NivelEvolucion.plata);
      expect(evoPlata.evolucion.nombreEtapa, 'Dragón Ágil');

      // Si volvemos a evaluar inmediatamente sin subir más de nivel, no repite
      final evoRepetida = await service.evaluarEvolucionTrasProgreso();
      expect(evoRepetida, isNull);
    });

    test('cambiar de mascota en nivel avanzado NO genera falsa evolucion', () async {
      // Usuario ya está en Platino
      SharedPreferences.setMockInitialValues({
        'mascota.seleccionada': CatalogoMascotas.idGato,
        'mascota.nivel_celebrado': 'Platino',
      });

      const service = MascotaService();
      // Cambia a Capibara
      await service.seleccionarMascota(CatalogoMascotas.idCapibara);

      final evo = await service.evaluarEvolucionTrasProgreso();
      expect(evo, isNull);
    });

    testWidgets('secuencia combinada: dibujo + logro + evolucion en DibujoFinalizadoPage', (
      tester,
    ) async {
      final dibujo = CatalogoDibujos.instance.porId('animales_perro')!;
      final dragon = CatalogoMascotas.porId(CatalogoMascotas.idDragon)!;
      const logro = Logro(
        id: 'primer_artista',
        nombre: 'Primer artista',
        descripcion: 'Completar 1 dibujo',
        icono: '🎨',
        progresoActual: 1,
        progresoObjetivo: 1,
        desbloqueado: true,
      );
      final evolucion = EvolucionResultado(
        mascota: dragon,
        nivelAnterior: NivelEvolucion.bronce,
        nivelNuevo: NivelEvolucion.plata,
        evolucion: dragon.evolucionPara(NivelEvolucion.plata),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DibujoFinalizadoPage(
            dibujo: dibujo,
            progreso: const ProgresoDibujo(ultimoPaso: 11, completado: true),
            celebrarAlIniciar: true,
            logrosDesbloqueados: const [logro],
            evolucionResultado: evolucion,
          ),
        ),
      );

      // Paso 1: Celebración del dibujo
      expect(find.text('¡Muy bien!'), findsOneWidget);
      expect(find.text('¡Perro completado!'), findsOneWidget);

      // Avanzar al paso 2: Logro
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pump();
      expect(find.text('🏅 ¡Nuevo logro!'), findsOneWidget);
      expect(find.text('Primer artista'), findsOneWidget);

      // Avanzar al paso 3: Evolución de mascota
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pump();
      expect(find.text('✨ ¡Tu mascota evolucionó!'), findsOneWidget);
      expect(find.text('¡Dragón alcanzó su forma Plata!'), findsOneWidget);

      // Avanzar al final de la secuencia
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();
      expect(find.text('Finalizado 100%'), findsOneWidget);
    });

    testWidgets('SeleccionarMascotaPage y MiMascotaPage funcionan correctamente', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(const MaterialApp(home: SeleccionarMascotaPage()));
      await tester.pumpAndSettle();

      expect(find.text('Elegí tu compañero'), findsOneWidget);
      expect(find.text('Dragón'), findsOneWidget);
      expect(find.text('Gato'), findsOneWidget);
      expect(find.text('Perro'), findsOneWidget);
      expect(find.text('Robot'), findsOneWidget);

      // Scroll para ver Capibara
      await tester.scrollUntilVisible(
        find.text('Capibara'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Capibara'), findsOneWidget);

      // Seleccionar Robot
      await tester.tap(find.text('Robot'));
      await tester.pumpAndSettle();

      expect(find.text('🐾 Mi Mascota'), findsOneWidget);
      expect(find.text('Robot'), findsOneWidget);
      expect(find.text('Bot Explorador'), findsOneWidget);
    });
  });
}
