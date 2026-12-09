import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Texte aus assets/texte/de.json: Dialoge, Ortsbeschreibungen und das Hauptziel.
class Texte {
  static Map<String, dynamic> _d = {};

  static Future<void> load() async {
    _d = jsonDecode(await rootBundle.loadString('assets/texte/de.json')) as Map<String, dynamic>;
  }

  static List<String> dialog(String npcId) {
    final map = _d['dialoge'] as Map<String, dynamic>? ?? const {};
    return (map[npcId] as List<dynamic>? ?? const []).cast<String>();
  }

  static String? ort(String buildingId) {
    final map = _d['orte'] as Map<String, dynamic>? ?? const {};
    return map[buildingId] as String?;
  }

  static String hauptzielTitel() =>
      (_d['hauptziel'] as Map<String, dynamic>?)?['titel'] as String? ?? '';

  static String hauptzielText() =>
      (_d['hauptziel'] as Map<String, dynamic>?)?['beschreibung'] as String? ?? '';
}
