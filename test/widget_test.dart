import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aprende_dibujar/main.dart';
import 'package:aprende_dibujar/data/catalogo_dibujos.dart';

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

    expect(find.text('Plata'), findsOneWidget);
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
    expect(find.text('Paso 1 de 10'), findsOneWidget);
    expect(find.text('Dibuja una cabeza redondeada y suave.'), findsOneWidget);

    for (var i = 0; i < 9; i++) {
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Paso 10 de 10'), findsOneWidget);
    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Finalizar'), findsOneWidget);

    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    expect(find.text('Paso 1 de 10'), findsOneWidget);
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
      scrollable: find.byType(Scrollable),
    );
    await tester.ensureVisible(find.text('Objetos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Objetos'));
    await tester.pumpAndSettle();
    expect(find.text('Próximamente'), findsOneWidget);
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
    expect(find.text('Paso 1 de 10'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Animales'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Finalizado 100%'), findsOneWidget);
  });
}
