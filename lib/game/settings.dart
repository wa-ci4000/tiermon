import 'package:shared_preferences/shared_preferences.dart';

/// Spieleinstellungen, im Gerät gespeichert.
class GameSettings {
  /// Auswahl für die Textgeschwindigkeit. Wert 1.0 ist normal, größer ist schneller.
  static const Map<String, double> textSpeeds = {
    'Langsam': 0.5,
    'Normal': 1.0,
    'Schnell': 2.0,
    'Sehr schnell': 3.5,
  };

  static double textSpeed = 1.0;
  static const _key = 'tiermon_textspeed';

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    textSpeed = prefs.getDouble(_key) ?? 1.0;
  }

  static Future<void> setTextSpeed(double value) async {
    textSpeed = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_key, value);
  }
}
