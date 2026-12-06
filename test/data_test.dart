import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/data/models.dart';

void main() {
  late List<Country> countries;
  late List<Animal> animals;

  setUpAll(() {
    final c = jsonDecode(File('assets/data/countries.json').readAsStringSync()) as List<dynamic>;
    final a = jsonDecode(File('assets/data/animals.json').readAsStringSync()) as List<dynamic>;
    countries = c.map((e) => Country.fromJson(e as Map<String, dynamic>)).toList();
    animals = a.map((e) => Animal.fromJson(e as Map<String, dynamic>)).toList();
  });

  test('Tier-IDs sind eindeutig', () {
    final ids = animals.map((a) => a.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('Ländercodes sind eindeutig', () {
    final codes = countries.map((c) => c.code).toList();
    expect(codes.toSet().length, codes.length);
  });

  test('Jedes Tier ist mindestens einem Land zugeordnet', () {
    for (final a in animals) {
      expect(a.countries, isNotEmpty, reason: '${a.id} hat kein Heimatland');
    }
  });

  test('Jedes Heimatland existiert in countries.json', () {
    final codes = countries.map((c) => c.code).toSet();
    for (final a in animals) {
      for (final code in a.countries) {
        expect(codes.contains(code), isTrue, reason: '${a.id} verweist auf unbekannten Code $code');
      }
    }
  });

  test('Keine doppelten Länder pro Tier', () {
    for (final a in animals) {
      expect(a.countries.toSet().length, a.countries.length, reason: a.id);
    }
  });

  test('Jedes Land hat mindestens fünf heimische Tiere', () {
    for (final c in countries) {
      final count = animals.where((a) => a.countries.contains(c.code)).length;
      expect(count, greaterThanOrEqualTo(5), reason: '${c.name} hat zu wenige Tiere');
    }
  });

  test('Genau ein Startland', () {
    expect(countries.where((c) => c.isStart).length, 1);
  });

  test('Seltenheit liegt zwischen 1 und 3', () {
    for (final a in animals) {
      expect(a.rarity, inInclusiveRange(1, 3), reason: a.id);
    }
  });
}
