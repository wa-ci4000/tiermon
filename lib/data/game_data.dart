import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'models.dart';

/// Lädt alle Spieldaten aus den JSON-Dateien in assets/data/.
class GameData {
  final List<Country> countries;
  final List<Animal> animals;
  final Map<String, Attack> attacks;
  /// Wahrzeichen je Land-Code: (Name, Bilddatei).
  final Map<String, List<(String, String)>> wahrzeichen;
  final Map<String, Animal> _animalsById;
  final Map<String, Country> _countriesByCode;

  GameData({
    required this.countries,
    required this.animals,
    required this.attacks,
    this.wahrzeichen = const {},
  })
      : _animalsById = {for (final a in animals) a.id: a},
        _countriesByCode = {for (final c in countries) c.code: c};

  static Future<GameData> load() async {
    final countriesJson =
        jsonDecode(await rootBundle.loadString('assets/data/countries.json')) as List<dynamic>;
    final animalsJson =
        jsonDecode(await rootBundle.loadString('assets/data/animals.json')) as List<dynamic>;
    final attacksJson =
        jsonDecode(await rootBundle.loadString('assets/data/attacken.json')) as Map<String, dynamic>;
    final attackList = (attacksJson['attacken'] as List<dynamic>)
        .map((e) => Attack.fromJson(e as Map<String, dynamic>))
        .toList();
    final wzJson =
        jsonDecode(await rootBundle.loadString('assets/data/wahrzeichen.json')) as Map<String, dynamic>;
    final wahrzeichen = <String, List<(String, String)>>{
      for (final e in wzJson.entries)
        e.key: [
          for (final w in e.value as List<dynamic>)
            ((w as Map<String, dynamic>)['name'] as String, w['datei'] as String),
        ],
    };
    return GameData(
      wahrzeichen: wahrzeichen,
      countries: countriesJson.map((e) => Country.fromJson(e as Map<String, dynamic>)).toList(),
      animals: animalsJson.map((e) => Animal.fromJson(e as Map<String, dynamic>)).toList(),
      attacks: {for (final a in attackList) a.id: a},
    );
  }

  Animal? animalById(String id) => _animalsById[id];

  /// Tiere, die nur in Höhlen vorkommen.
  List<Animal> get hoehlenTiere => animals.where((a) => a.lebensraum == 'hoehle').toList();

  Country? countryByCode(String code) => _countriesByCode[code];

  /// Alle Tiere, die im Land mit diesem Code heimisch sind. Nur diese können dort begegnen.
  List<Animal> nativeAnimals(String countryCode) =>
      animals.where((a) => a.countries.contains(countryCode) && a.lebensraum != 'hoehle').toList();
}
