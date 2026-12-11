import 'dart:convert';
import 'dart:io';
import 'dart:collection';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/data/models.dart';
import 'package:tiermon/game/world.dart';

void main() {
  late List<Country> countries;

  setUpAll(() {
    final c = jsonDecode(File('assets/data/countries.json').readAsStringSync()) as List<dynamic>;
    countries = c.map((e) => Country.fromJson(e as Map<String, dynamic>)).toList();
  });

  test('Von der Startstadt aus sind alle Städte begehbar erreichbar', () {
    final world = World.generate(countries);
    final start = world.startTown;
    final seen = List<bool>.filled(world.width * world.height, false);
    final queue = Queue<int>()..add(start.entryY * world.width + start.entryX);
    seen[queue.first] = true;
    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      final x = cur % world.width;
      final y = cur ~/ world.width;
      final partner = world.caveLinkPartner[cur];
      if (partner != null && !seen[partner]) {
        seen[partner] = true;
        queue.add(partner);
      }
      for (final d in const [
        [1, 0],
        [-1, 0],
        [0, 1],
        [0, -1],
      ]) {
        final nx = x + d[0];
        final ny = y + d[1];
        if (!world.inBounds(nx, ny)) continue;
        final i = ny * world.width + nx;
        if (!seen[i] && World.isWalkable(world.tileAt(nx, ny))) {
          seen[i] = true;
          queue.add(i);
        }
      }
    }
    final unerreichbar = [
      for (final t in world.towns)
        if (!seen[t.entryY * world.width + t.entryX]) '${t.country.name} @${t.entryX},${t.entryY}',
    ];
    expect(unerreichbar, isEmpty);
  });

  test('Städte liegen weit auseinander', () {
    final world = World.generate(countries);
    for (var i = 0; i < world.towns.length; i++) {
      for (var j = i + 1; j < world.towns.length; j++) {
        final a = world.towns[i];
        final b = world.towns[j];
        final dx = a.cx - b.cx;
        final dy = a.cy - b.cy;
        expect(dx * dx + dy * dy, greaterThanOrEqualTo(25 * 25),
            reason: '${a.country.name} und ${b.country.name}');
      }
    }
  });

  test('Die Landschaft enthält Wald, Gebirge, Meer und Höhlen', () {
    final world = World.generate(countries);
    final kinds = world.tiles.toSet();
    expect(kinds, contains(Tile.forest));
    expect(kinds, contains(Tile.rock));
    expect(kinds, contains(Tile.sea));
    expect(kinds, contains(Tile.cave));
  });
}
