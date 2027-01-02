import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferências do aplicativo (não fazem parte da ficha).
class Configuracao {
  static const String _chaveTema = 'fabrica_multiverso_tema';

  /// Tema em uso; o MaterialApp escuta e redesenha ao mudar.
  static final ValueNotifier<ThemeMode> tema = ValueNotifier(ThemeMode.dark);

  static Future<void> carregar() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      tema.value = prefs.getString(_chaveTema) == ThemeMode.light.name
          ? ThemeMode.light
          : ThemeMode.dark;
    } catch (e) {
      // Sem preferências legíveis o aplicativo abre no tema escuro
      debugPrint('Falha ao ler as configurações: $e');
    }
  }

  static Future<void> definirTema(ThemeMode novo) async {
    tema.value = novo;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_chaveTema, novo.name);
    } catch (e) {
      debugPrint('Falha ao salvar as configurações: $e');
    }
  }
}
