import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/data/models.dart';
import 'package:tiermon/game/rules.dart';
import 'package:tiermon/game/world.dart';

List<Animal> _loadAnimals() {
  final a = jsonDecode(File('assets/data/animals.json').readAsStringSync()) as List<dynamic>;
  return a.map((e) => Animal.fromJson(e as Map<String, dynamic>)).toList();
}

List<Country> _loadCountries() {
  final c = jsonDecode(File('assets/data/countries.json').readAsStringSync()) as List<dynamic>;
  return c.map((e) => Country.fromJson(e as Map<String, dynamic>)).toList();
}

void main() {
  test('Begegnungen liefern nur heimische Tiere', () {
    final animals = _loadAnimals();
    final rng = Random(1);
    for (final code in ['SE', 'PT', 'GR', 'DE', 'IS', 'CH']) {
      final pool = animals.where((a) => a.countries.contains(code)).toList();
      for (var i = 0; i < 300; i++) {
        final picked = pickWildAnimal(pool: pool, rng: rng);
        if (picked == null) continue;
        expect(picked.countries.contains(code), isTrue, reason: '${picked.id} ist in $code nicht heimisch');
      }
    }
  });

  test('Schweden enthält Elch, Portugal enthält Oktopus', () {
    final animals = _loadAnimals();
    final sweden = animals.where((a) => a.countries.contains('SE')).map((a) => a.id);
    final portugal = animals.where((a) => a.countries.contains('PT')).map((a) => a.id);
    expect(sweden, contains('elch'));
    expect(portugal, contains('gemeiner_krake'));
    expect(sweden, isNot(contains('gemeiner_krake')));
  });

  test('Leerer Pool liefert kein Tier', () {
    expect(pickWildAnimal(pool: const [], rng: Random(1)), isNull);
  });

  test('Gattungen: stark und schwach im Fünferkreis', () {
    expect(gattungMultiplier('saeugetier', 'vogel'), 1.5);
    expect(gattungMultiplier('vogel', 'saeugetier'), 0.67);
    expect(gattungMultiplier('saeugetier', 'saeugetier'), 1.0);
    for (final a in gattungReihe) {
      for (final b in gattungReihe) {
        if (a == b) continue;
        // Ist a stark gegen b, ist b schwach gegen a.
        if (gattungMultiplier(a, b) > 1.0) {
          expect(gattungMultiplier(b, a) < 1.0, isTrue, reason: '$a/$b');
        }
      }
    }
  });

  test('Fangchance bleibt in den Grenzen', () {
    for (var rarity = 1; rarity <= 3; rarity++) {
      for (final hp in [1, 50, 100]) {
        final p = catchChance(rarity: rarity, currentHp: hp, maxHp: 100, netFactor: 1.6);
        expect(p, inInclusiveRange(0.05, 0.95));
      }
    }
  });

  test('Die Welt wird deterministisch erzeugt und Städte sind betretbar', () {
    final countries = _loadCountries();
    final world = World.generate(countries);
    expect(world.towns.length, countries.length);
    expect(World.isWalkable(world.tileAt(world.startTown.entryX, world.startTown.entryY)), isTrue);
    final again = World.generate(countries);
    expect(again.tiles, equals(world.tiles));
  });
}
