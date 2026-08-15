class NivelProgreso {
  const NivelProgreso({
    required this.nombre,
    required this.icono,
    required this.colorHex,
    required this.minimoPuntos,
    required this.maximoPuntos,
  });

  final String nombre;
  final String icono;
  final int colorHex;
  final int minimoPuntos;
  final int maximoPuntos;

  bool contiene(int puntos) => puntos >= minimoPuntos && puntos < maximoPuntos;
}
