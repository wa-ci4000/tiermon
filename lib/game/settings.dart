import 'package:shared_preferences/shared_preferences.dart';

/// Spieleinstellungen, im Gerät gespeichert.
class GameSettings {
  /// Auswahl für die Textgeschwindigkeit. Wert 1.0 ist normal, größer ist schneller.
  static const Map<String, double> textSpeeds = {
    'Langsam': 1.5,
    'Standard': 3.5,
    'Schnell': 6.0,
  };

  static double textSpeed = 3.5;
  static const _key = 'tiermon_textspeed';

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble(_key);
    textSpeed = (saved != null && textSpeeds.containsValue(saved)) ? saved : 3.5;
  }

  static Future<void> setTextSpeed(double value) async {
    textSpeed = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_key, value);
  }
}
