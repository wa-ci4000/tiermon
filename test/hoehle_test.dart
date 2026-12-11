import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/game/city.dart';

void main() {
  for (final id in ['hoehle', 'hoehle_1', 'hoehle_2', 'hoehle_3']) {
    test('Höhle $id: alle Ausgänge sind vom Spawn aus erreichbar', () {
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
      var exits = 0;
      for (var y = 0; y < map.height; y++) {
        for (var x = 0; x < map.width; x++) {
          if (map.isExit(x, y)) {
            exits++;
            expect(seen.contains(y * map.width + x), isTrue, reason: 'Ausgang $x,$y');
          }
        }
      }
      expect(exits, greaterThanOrEqualTo(2));
      expect(map.isWalkable(map.spawnNordX, map.spawnNordY), isTrue);
    });
  }
}
