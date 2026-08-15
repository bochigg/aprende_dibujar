class ProgresoDibujo {
  const ProgresoDibujo({
    required this.ultimoPaso,
    required this.completado,
    this.fotoPath,
  });

  final int ultimoPaso;
  final bool completado;
  final String? fotoPath;

  static const vacio = ProgresoDibujo(ultimoPaso: 0, completado: false);
}
