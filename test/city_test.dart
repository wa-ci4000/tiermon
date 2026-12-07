import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/game/city.dart';

void main() {
  late CityMap city;

  setUpAll(() {
    city = CityMap.fromJson(
      jsonDecode(File('assets/cities/berlin.json').readAsStringSync()) as Map<String, dynamic>,
    );
  });

  test('Karte hat die angegebene Größe', () {
    expect(city.rows.length, city.height);
    for (final row in city.rows) {
      expect(row.length, city.width);
    }
  });

  test('Startpunkt ist begehbar', () {
    expect(city.isWalkable(city.spawnX, city.spawnY), isTrue);
  });

  test('Jeder Gebäudeeingang ist ein Eingangsfeld und begehbar', () {
    for (final b in city.buildings) {
      expect(city.tileAt(b.entranceX, b.entranceY), CityTile.entrance, reason: b.id);
      expect(city.isWalkable(b.entranceX, b.entranceY), isTrue, reason: b.id);
      expect(city.buildingAtEntrance(b.entranceX, b.entranceY)?.id, b.id);
    }
  });

  test('Jedes Gebäude hat ein Sprite-Bild', () {
    for (final b in city.buildings) {
      expect(File('assets/sprites/buildings/${b.sprite}.png').existsSync(), isTrue, reason: b.sprite);
    }
  });

  test('Alle Eingänge und Ausgänge sind vom Startpunkt aus erreichbar', () {
    final seen = <int>{city.spawnY * city.width + city.spawnX};
    final queue = <List<int>>[
      [city.spawnX, city.spawnY],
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
        final key = ny * city.width + nx;
        if (city.isWalkable(nx, ny) && seen.add(key)) {
          queue.add([nx, ny]);
        }
      }
    }
    for (final b in city.buildings) {
      expect(seen.contains(b.entranceY * city.width + b.entranceX), isTrue, reason: b.id);
    }
    for (var y = 0; y < city.height; y++) {
      for (var x = 0; x < city.width; x++) {
        if (city.tileAt(x, y) == CityTile.exit) {
          expect(seen.contains(y * city.width + x), isTrue, reason: 'Ausgang $x,$y');
        }
      }
    }
  });

  test('Tierstation ist vorhanden und begehbar', () {
    expect(city.stationX, greaterThanOrEqualTo(0));
    expect(city.tileAt(city.stationX, city.stationY), CityTile.station);
    expect(city.isWalkable(city.stationX, city.stationY), isTrue);
  });

  test('Tierärztin und Postbeamtin stehen auf begehbaren Feldern', () {
    expect(city.npcWithRole('nurse'), isNotNull);
    expect(city.npcWithRole('post'), isNotNull);
    for (final n in city.npcs) {
      expect(city.isWalkable(n.x, n.y), isTrue, reason: n.id);
      expect(city.npcAt(n.x, n.y)?.id, n.id);
    }
  });

  test('Ungültige Zeichen und falsche Breiten werden abgelehnt', () {
    expect(
      () => CityMap.fromJson({
        'id': 'x', 'name': 'x', 'country': 'DE', 'width': 2, 'height': 1,
        'spawn': {'x': 0, 'y': 0}, 'rows': ['.?'], 'buildings': [],
      }),
      throwsFormatException,
    );
    expect(
      () => CityMap.fromJson({
        'id': 'x', 'name': 'x', 'country': 'DE', 'width': 3, 'height': 1,
        'spawn': {'x': 0, 'y': 0}, 'rows': ['..'], 'buildings': [],
      }),
      throwsFormatException,
    );
  });
}
