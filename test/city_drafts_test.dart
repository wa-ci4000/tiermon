import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/game/city.dart';

void main() {
  for (final id in ['felsbrueck', 'hafenwiek', 'lindenau']) {
    test('Stadt $id: Eingänge und Ausgang sind vom Startpunkt erreichbar', () {
      final city = CityMap.fromJson(
        jsonDecode(File('assets/cities/$id.json').readAsStringSync()) as Map<String, dynamic>,
      );
      final seen = <int>{city.spawnY * city.width + city.spawnX};
      final queue = Queue<List<int>>()..add([city.spawnX, city.spawnY]);
      while (queue.isNotEmpty) {
        final cur = queue.removeFirst();
        for (final d in const [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
          final nx = cur[0] + d[0];
          final ny = cur[1] + d[1];
          if (city.isWalkable(nx, ny) && seen.add(ny * city.width + nx)) {
            queue.add([nx, ny]);
          }
        }
      }
      for (final b in city.buildings) {
        expect(seen.contains(b.entranceY * city.width + b.entranceX), isTrue, reason: b.id);
      }
      var hasExit = false;
      for (var y = 0; y < city.height; y++) {
        for (var x = 0; x < city.width; x++) {
          if (city.isExit(x, y)) {
            hasExit = true;
            expect(seen.contains(y * city.width + x), isTrue);
          }
        }
      }
      expect(hasExit, isTrue);
    });
  }
}
