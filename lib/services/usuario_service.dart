import 'package:shared_preferences/shared_preferences.dart';

class UsuarioService {
  const UsuarioService();

  static const _nombreKey = 'usuario.nombre';

  Future<String?> obtenerNombre() async {
    final prefs = await SharedPreferences.getInstance();
    final nombre = prefs.getString(_nombreKey)?.trim();
    if (nombre == null || nombre.isEmpty) {
      return null;
    }
    return nombre;
  }

  Future<void> guardarNombre(String nombre) async {
    final prefs = await SharedPreferences.getInstance();
    final limpio = nombre.trim();
    if (limpio.isEmpty) {
      await prefs.remove(_nombreKey);
      return;
    }
    await prefs.setString(_nombreKey, limpio);
  }
}
