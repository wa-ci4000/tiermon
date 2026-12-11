import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/data/models.dart';
import 'package:tiermon/game/world.dart';

void main() {
  late List<Country> countries;
  late Map<String, List<(String, String)>> wahrzeichen;

  setUpAll(() {
    final c = jsonDecode(File('assets/data/countries.json').readAsStringSync()) as List<dynamic>;
    countries = c.map((e) => Country.fromJson(e as Map<String, dynamic>)).toList();
    final wz = jsonDecode(File('assets/data/wahrzeichen.json').readAsStringSync()) as Map<String, dynamic>;
    wahrzeichen = {
      for (final e in wz.entries)
        e.key: [
          for (final w in e.value as List<dynamic>)
            ((w as Map<String, dynamic>)['name'] as String, w['datei'] as String),
        ],
    };
  });

  test('Jedes Land mit Wahrzeichen bekommt mindestens eines im Stadtviertel', () {
    final world = World.generate(countries, wahrzeichen: wahrzeichen);
    expect(world.landmarks, isNotEmpty);
    for (final lm in world.landmarks) {
      expect(world.signs[world.indexOf(lm.signX, lm.signY)], isNotNull, reason: lm.name);
      expect(World.isWalkable(world.tileAt(lm.signX, lm.signY)), isTrue, reason: lm.name);
    }
  });

  test('Engpässe liegen auf Routen und sind begehbar', () {
    final world = World.generate(countries, wahrzeichen: wahrzeichen);
    expect(world.gates, isNotEmpty);
    for (final entry in world.gates.entries) {
      expect(World.isWalkable(world.tiles[entry.key]), isTrue);
      expect(entry.value, greaterThanOrEqualTo(0));
    }
  });
}
