import 'package:flutter/material.dart';

class ProximamentePage extends StatelessWidget {
  const ProximamentePage({
    super.key,
    required this.titulo,
    required this.emoji,
  });

  final String titulo;
  final String emoji;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(title: Text(titulo)),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 90)),
                const SizedBox(height: 18),
                const Text(
                  'Próximamente',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  'Esta lección está preparada para agregar pasos de dibujo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.brown.shade700,
                    fontSize: 18,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Volver'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
