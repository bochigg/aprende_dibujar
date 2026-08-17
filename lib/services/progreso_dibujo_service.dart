import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/dibujo.dart';
import '../models/progreso_dibujo.dart';

class ProgresoDibujoService {
  const ProgresoDibujoService();

  String _pasoKey(String dibujoId) => 'progreso.$dibujoId.ultimoPaso';
  String _completadoKey(String dibujoId) => 'progreso.$dibujoId.completado';
  String _fotoKey(String dibujoId) => 'progreso.$dibujoId.fotoPath';

  Future<ProgresoDibujo> obtener(String dibujoId) async {
    final prefs = await SharedPreferences.getInstance();
    return ProgresoDibujo(
      ultimoPaso: prefs.getInt(_pasoKey(dibujoId)) ?? 0,
      completado: prefs.getBool(_completadoKey(dibujoId)) ?? false,
      fotoPath: prefs.getString(_fotoKey(dibujoId)),
    );
  }

  Future<void> guardarPaso(String dibujoId, int paso) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_pasoKey(dibujoId), paso);
  }

  Future<void> completar(Dibujo dibujo, {String? fotoPath}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_pasoKey(dibujo.id), dibujo.totalPasos - 1);
    await prefs.setBool(_completadoKey(dibujo.id), true);

    if (fotoPath != null) {
      await prefs.setString(_fotoKey(dibujo.id), fotoPath);
    }
  }

  Future<void> reiniciar(String dibujoId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_pasoKey(dibujoId), 0);
    await prefs.setBool(_completadoKey(dibujoId), false);
  }

  Future<void> marcarCompletadoConFoto(Dibujo dibujo, String fotoPath) async {
    final prefs = await SharedPreferences.getInstance();
    final completados =
        prefs.getStringList('progreso.dibujos.completados') ?? <String>[];
    if (!completados.contains(dibujo.id)) {
      completados.add(dibujo.id);
      await prefs.setStringList('progreso.dibujos.completados', completados);
      await prefs.setInt('puntos.${dibujo.id}', dibujo.puntos);
    }
    await completar(dibujo, fotoPath: fotoPath);
  }

  Future<String?> tomarFoto(Dibujo dibujo) async {
    final picker = ImagePicker();
    final foto = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
      maxWidth: 1600,
    );

    if (foto == null) {
      return null;
    }

    final documentos = await getApplicationDocumentsDirectory();
    final carpeta = Directory('${documentos.path}/dibujos');
    await carpeta.create(recursive: true);

    final marcaTiempo = DateTime.now().microsecondsSinceEpoch;
    final destino = File('${carpeta.path}/${dibujo.id}_$marcaTiempo.jpg');
    await File(foto.path).copy(destino.path);
    return destino.path;
  }
}
