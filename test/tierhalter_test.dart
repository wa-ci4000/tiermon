import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/data/models.dart';
import 'package:tiermon/game/rules.dart';
import 'package:tiermon/game/trainer.dart';
import 'package:tiermon/game/world.dart';

void main() {
  late List<Country> countries;

  setUpAll(() {
    final c = jsonDecode(File('assets/data/countries.json').readAsStringSync()) as List<dynamic>;
    countries = c.map((e) => Country.fromJson(e as Map<String, dynamic>)).toList();
  });

  test('Tierhalter stehen auf begehbaren Wegen an den Ländergrenzen', () {
    final world = World.generate(countries);
    final trainers = spawnTierhalter(world);
    expect(trainers, isNotEmpty);
    for (final t in trainers) {
      expect(world.tileAt(t.x, t.y), Tile.path, reason: t.id);
      expect(world.gates.containsKey(world.indexOf(t.x, t.y)), isFalse, reason: t.id);
      expect((t.fx.abs() + t.fy.abs()), 1, reason: t.id);
      final seite = world.tileAt(t.sx, t.sy);
      expect(seite == Tile.grass || seite == Tile.tall, isTrue, reason: 'Seite ${t.id}');
      expect(world.gates.containsKey(world.indexOf(t.sx, t.sy)), isFalse, reason: 'Seite ${t.id}');
    }
  });

  test('Nachtzeit liegt zwischen 18 und 7 Uhr', () {
    expect(istNacht(DateTime(2026, 1, 1, 18)), isTrue);
    expect(istNacht(DateTime(2026, 1, 1, 23)), isTrue);
    expect(istNacht(DateTime(2026, 1, 1, 6, 59)), isTrue);
    expect(istNacht(DateTime(2026, 1, 1, 7)), isFalse);
    expect(istNacht(DateTime(2026, 1, 1, 12)), isFalse);
  });
}
