class Logro {
  const Logro({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.icono,
    required this.progresoActual,
    required this.progresoObjetivo,
    required this.desbloqueado,
    this.fechaDesbloqueo,
  });

  final String id;
  final String nombre;
  final String descripcion;
  final String icono;
  final int progresoActual;
  final int progresoObjetivo;
  final bool desbloqueado;
  final DateTime? fechaDesbloqueo;

  double get porcentajeProgreso {
    if (progresoObjetivo <= 0) return desbloqueado ? 1.0 : 0.0;
    return (progresoActual / progresoObjetivo).clamp(0.0, 1.0);
  }

  Logro copyWith({
    String? id,
    String? nombre,
    String? descripcion,
    String? icono,
    int? progresoActual,
    int? progresoObjetivo,
    bool? desbloqueado,
    DateTime? fechaDesbloqueo,
  }) {
    return Logro(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      icono: icono ?? this.icono,
      progresoActual: progresoActual ?? this.progresoActual,
      progresoObjetivo: progresoObjetivo ?? this.progresoObjetivo,
      desbloqueado: desbloqueado ?? this.desbloqueado,
      fechaDesbloqueo: fechaDesbloqueo ?? this.fechaDesbloqueo,
    );
  }
}
