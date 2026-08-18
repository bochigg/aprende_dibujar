import 'package:flutter/material.dart';

import '../models/mascota.dart';
import '../services/mascota_service.dart';
import 'mascota_page.dart';

class SeleccionarMascotaPage extends StatelessWidget {
  const SeleccionarMascotaPage({
    super.key,
    this.esCambio = false,
  });

  final bool esCambio;

  @override
  Widget build(BuildContext context) {
    const service = MascotaService();

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E7),
      appBar: AppBar(
        title: Text(esCambio ? 'Cambiar mascota' : 'Elegí tu compañero'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              esCambio
                  ? '¿Con quién querés dibujar hoy?'
                  : '¡Elegí tu mascota para dibujar juntos!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.brown,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tu compañero evolucionará automáticamente a medida que subas de nivel.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.brown.shade600,
              ),
            ),
            const SizedBox(height: 20),
            ...CatalogoMascotas.todas.map((mascota) {
              final color = Color(mascota.colorHex);

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: color.withValues(alpha: 0.35), width: 2),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () async {
                    await service.seleccionarMascota(mascota.id);
                    if (!context.mounted) return;
                    if (esCambio) {
                      Navigator.of(context).pop(true);
                    } else {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => const MiMascotaPage(),
                        ),
                      );
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color.withValues(alpha: 0.15),
                            border: Border.all(color: color, width: 2),
                          ),
                          child: Center(
                            child: Text(
                              mascota.emojiBase,
                              style: const TextStyle(fontSize: 40),
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                mascota.nombre,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.brown.shade900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                mascota.descripcionCorta,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.brown.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: color,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
