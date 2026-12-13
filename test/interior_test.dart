import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/game/city.dart';

void main() {
  const ids = ['tierarztpraxis', 'postfiliale', 'supermarkt', 'zuhause'];

  for (final id in ids) {
    test('Innenraum $id: Ausgang erreichbar und Personen ansprechbar', () {
      final map = CityMap.fromJson(
        jsonDecode(File('assets/interiors/$id.json').readAsStringSync()) as Map<String, dynamic>,
      );
      final seen = <int>{map.spawnY * map.width + map.spawnX};
      final queue = <List<int>>[
        [map.spawnX, map.spawnY],
      ];
      while (queue.isNotEmpty) {
        final cur = queue.removeLast();
        for (final d in const [
          [1, 0],
          [-1, 0],
          [0, 1],
          [0, -1],
        ]) {
          final nx = cur[0] + d[0];
          final ny = cur[1] + d[1];
          if (map.isWalkable(nx, ny) && seen.add(ny * map.width + nx)) {
            queue.add([nx, ny]);
          }
        }
      }
      var hasExit = false;
      for (var y = 0; y < map.height; y++) {
        for (var x = 0; x < map.width; x++) {
          if (map.isExit(x, y)) {
            hasExit = true;
            expect(seen.contains(y * map.width + x), isTrue, reason: 'Ausgang $x,$y');
          }
        }
      }
      expect(hasExit, isTrue);
      expect(map.npcs, isNotEmpty);
      for (final n in map.npcs) {
        expect(map.npcAt(n.x, n.y)?.id, n.id);
        // Ein Nachbarfeld der Person muss begehbar und erreichbar sein, sonst kann man nicht sprechen.
        final reachable = [
          [n.x + 1, n.y],
          [n.x - 1, n.y],
          [n.x, n.y + 1],
          [n.x, n.y - 1],
        ].any((p) => seen.contains(p[1] * map.width + p[0]));
        expect(reachable, isTrue, reason: n.id);
      }
    });
  }

  test('Jede Person hat eine bekannte Rolle', () {
    const roles = {'nurse', 'post', 'shop', 'home', 'arena', 'gift', 'chat', 'teach', 'duel'};
    for (final id in ids) {
      final map = CityMap.fromJson(
        jsonDecode(File('assets/interiors/$id.json').readAsStringSync()) as Map<String, dynamic>,
      );
      for (final n in map.npcs) {
        expect(roles.contains(n.role), isTrue, reason: '${n.id}: ${n.role}');
      }
    }
  });
}
