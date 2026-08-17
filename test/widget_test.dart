import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aprende_dibujar/main.dart';
import 'package:aprende_dibujar/data/catalogo_dibujos.dart';
import 'package:aprende_dibujar/models/creacion_guardada.dart';
import 'package:aprende_dibujar/models/dibujo.dart';
import 'package:aprende_dibujar/services/drawing_image_processor.dart';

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
}
