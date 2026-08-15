import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RestablecerAppService {
  const RestablecerAppService();

  Future<void> restablecerTodo() async {
    final documentos = await getApplicationDocumentsDirectory();
    final carpetaDibujos = Directory('${documentos.path}/dibujos');

    if (await carpetaDibujos.exists()) {
      await carpetaDibujos.delete(recursive: true);
    }

    final preferencias = await SharedPreferences.getInstance();
    final limpio = await preferencias.clear();
    if (!limpio) {
      throw StateError('No se pudieron borrar las preferencias de la app.');
    }
  }
}
