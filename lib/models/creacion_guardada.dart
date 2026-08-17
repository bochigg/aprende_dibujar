import 'dibujo.dart';

class CreacionGuardada {
  const CreacionGuardada({
    required this.id,
    required this.drawingId,
    required this.nombre,
    required this.categoria,
    required this.animationType,
    required this.imageOriginalPath,
    required this.createdAt,
    this.imageProcessedPath,
  });

  final String id;
  final String drawingId;
  final String nombre;
  final CategoriaDibujo categoria;
  final AnimationType animationType;
  final String imageOriginalPath;
  final String? imageProcessedPath;
  final DateTime createdAt;

  String get imageDisplayPath => imageProcessedPath ?? imageOriginalPath;

  CreacionGuardada copyWith({String? imageProcessedPath}) {
    return CreacionGuardada(
      id: id,
      drawingId: drawingId,
      nombre: nombre,
      categoria: categoria,
      animationType: animationType,
      imageOriginalPath: imageOriginalPath,
      imageProcessedPath: imageProcessedPath ?? this.imageProcessedPath,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'drawingId': drawingId,
    'nombre': nombre,
    'categoria': categoria.name,
    'animationType': animationType.catalogValue,
    'imageOriginalPath': imageOriginalPath,
    'imageProcessedPath': imageProcessedPath,
    'createdAt': createdAt.toIso8601String(),
  };

  factory CreacionGuardada.fromJson(Map<String, dynamic> json) {
    return CreacionGuardada(
      id: json['id'] as String,
      drawingId: json['drawingId'] as String,
      nombre: json['nombre'] as String,
      categoria: CategoriaDibujo.values.firstWhere(
        (categoria) => categoria.name == json['categoria'],
      ),
      animationType: AnimationType.fromCatalog(
        json['animationType'] as String?,
      ),
      imageOriginalPath: json['imageOriginalPath'] as String,
      imageProcessedPath: json['imageProcessedPath'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
