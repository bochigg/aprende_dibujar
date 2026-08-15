import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/catalogo_dibujos.dart';
import 'pages/inicio_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await CatalogoDibujos.inicializar();
  runApp(const AprendeADibujarApp());
}

class AprendeADibujarApp extends StatefulWidget {
  const AprendeADibujarApp({super.key});

  @override
  State<AprendeADibujarApp> createState() => _AprendeADibujarAppState();
}

class _AprendeADibujarAppState extends State<AprendeADibujarApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _activarPantallaCompleta();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _activarPantallaCompleta();
    }
  }

  Future<void> _activarPantallaCompleta() {
    return SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Aprende a Dibujar',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange),
        useMaterial3: true,
      ),
      home: const InicioPage(),
    );
  }
}
