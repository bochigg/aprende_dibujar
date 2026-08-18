import 'package:flutter/material.dart';

import '../models/mascota.dart';

class MascotaAvatar extends StatelessWidget {
  const MascotaAvatar({
    super.key,
    required this.mascota,
    required this.nivel,
    this.tamano = 100,
    this.bloqueado = false,
  });

  final MascotaDefinicion mascota;
  final NivelEvolucion nivel;
  final double tamano;
  final bool bloqueado;

  @override
  Widget build(BuildContext context) {
    final evolucion = mascota.evolucionPara(nivel);
    final colorBase = Color(mascota.colorHex);

    if (bloqueado) {
      return Container(
        width: tamano,
        height: tamano,
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey.shade300, width: 2),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: 0.18,
              child: Text(
                mascota.emojiBase,
                style: TextStyle(fontSize: tamano * 0.45),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_rounded,
                color: Colors.grey.shade600,
                size: tamano * 0.32,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorBase.withValues(alpha: 0.25),
            colorBase.withValues(alpha: 0.08),
          ],
        ),
        border: Border.all(color: colorBase.withValues(alpha: 0.4), width: 3),
        boxShadow: [
          BoxShadow(
            color: colorBase.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipOval(
        child: Padding(
          padding: EdgeInsets.all(tamano * 0.08),
          child: Image.asset(
            evolucion.rutaAsset(mascota.id),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Center(
                child: Text(
                  evolucion.emojiPlaceholder,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: tamano * 0.38),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
