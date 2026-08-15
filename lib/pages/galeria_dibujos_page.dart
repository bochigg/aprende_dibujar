import 'package:flutter/material.dart';

import '../models/dibujo.dart';
import '../widgets/tarjeta_dibujo.dart';

class GaleriaDibujosPage extends StatelessWidget {
  const GaleriaDibujosPage({
    super.key,
    required this.titulo,
    required this.dibujos,
  });

  final String titulo;
  final List<Dibujo> dibujos;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(title: Text(titulo)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: GridView.count(
          crossAxisCount: 2,
          childAspectRatio: 0.9,
          crossAxisSpacing: 15,
          mainAxisSpacing: 15,
          children: [
            for (final dibujo in dibujos) TarjetaDibujo(dibujo: dibujo),
          ],
        ),
      ),
    );
  }
}
