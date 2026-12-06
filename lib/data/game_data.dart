import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'models.dart';

/// Lädt alle Spieldaten aus den JSON-Dateien in assets/data/.
class GameData {
  final List<Country> countries;
  final List<Animal> animals;
  final Map<String, Animal> _animalsById;
  final Map<String, Country> _countriesByCode;

  GameData({required this.countries, required this.animals})
      : _animalsById = {for (final a in animals) a.id: a},
        _countriesByCode = {for (final c in countries) c.code: c};

  static Future<GameData> load() async {
    final countriesJson =
        jsonDecode(await rootBundle.loadString('assets/data/countries.json')) as List<dynamic>;
    final animalsJson =
        jsonDecode(await rootBundle.loadString('assets/data/animals.json')) as List<dynamic>;
    return GameData(
      countries: countriesJson.map((e) => Country.fromJson(e as Map<String, dynamic>)).toList(),
      animals: animalsJson.map((e) => Animal.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  Animal? animalById(String id) => _animalsById[id];

  Country? countryByCode(String code) => _countriesByCode[code];

  /// Alle Tiere, die im Land mit diesem Code heimisch sind. Nur diese können dort begegnen.
  List<Animal> nativeAnimals(String countryCode) =>
      animals.where((a) => a.countries.contains(countryCode)).toList();
}
