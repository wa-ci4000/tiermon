import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

enum CityTile { grass, road, plaza, tree, water, building, entrance, exit, station, floor, wall, furniture, counter, shelf, bed, exitNorth, exitSouth, bridge }

/// Übersetzt ein Zeichen aus der Kartendatei in eine Kachelart.
CityTile cityTileFromChar(String c) {
  switch (c) {
    case '.':
      return CityTile.grass;
    case '=':
      return CityTile.road;
    case '_':
      return CityTile.plaza;
    case 'T':
      return CityTile.tree;
    case '~':
      return CityTile.water;
    case '#':
      return CityTile.building;
    case 'D':
      return CityTile.entrance;
    case 'E':
      return CityTile.exit;
    case 'S':
      return CityTile.station;
    case 'f':
      return CityTile.floor;
    case 'w':
      return CityTile.wall;
    case 'k':
      return CityTile.furniture;
    case 'c':
      return CityTile.counter;
    case 'r':
      return CityTile.shelf;
    case 'b':
      return CityTile.bed;
    case 'u':
      return CityTile.bridge;
    case 'X':
      return CityTile.exitNorth;
    case 'Y':
      return CityTile.exitSouth;
  }
  throw FormatException('Unbekanntes Kartenzeichen: "$c"');
}

/// Eine Person in der Stadt. Die Rolle bestimmt, was beim Ansprechen passiert.
class CityNpc {
  final String id;
  final String name;
  final String emoji;
  final String role;
  final int x;
  final int y;

  const CityNpc({
    required this.id,
    required this.name,
    required this.emoji,
    required this.role,
    required this.x,
    required this.y,
  });

  factory CityNpc.fromJson(Map<String, dynamic> json) => CityNpc(
        id: json['id'] as String,
        name: json['name'] as String,
        emoji: json['emoji'] as String,
        role: json['role'] as String,
        x: json['x'] as int,
        y: json['y'] as int,
      );
}

class CityBuilding {
  final String id;
  final String name;
  final String sprite;
  final int x;
  final int y;
  final int entranceX;
  final int entranceY;
  final String action;
  final String text;
  final String? interior;

  const CityBuilding({
    required this.id,
    required this.name,
    required this.sprite,
    required this.x,
    required this.y,
    required this.entranceX,
    required this.entranceY,
    required this.action,
    required this.text,
    this.interior,
  });

  factory CityBuilding.fromJson(Map<String, dynamic> json) {
    final entrance = json['entrance'] as Map<String, dynamic>;
    return CityBuilding(
      id: json['id'] as String,
      name: json['name'] as String,
      sprite: json['sprite'] as String,
      x: json['x'] as int,
      y: json['y'] as int,
      entranceX: entrance['x'] as int,
      entranceY: entrance['y'] as int,
      action: json['action'] as String,
      text: json['text'] as String? ?? '',
      interior: json['interior'] as String?,
    );
  }
}

/// Eine Stadtkarte im Raster. Die Datei assets/cities/<id>.json enthält die Zeilen als Zeichen.
class CityMap {
  final String id;
  final String name;
  final String country;
  final int width;
  final int height;
  final int spawnX;
  final int spawnY;
  final List<String> rows;
  final List<CityBuilding> buildings;
  final List<CityNpc> npcs;
  /// Welches Kachelset gilt: 'stadt' für Außenbereiche, 'innenraum' oder 'hoehle' für Gebäude.
  final String tileset;
  /// Startpunkt, wenn man die Höhle von der Nordseite betritt.
  final int spawnNordX;
  final int spawnNordY;
  final int stationX;
  final int stationY;

  CityMap._({
    required this.id,
    required this.name,
    required this.country,
    required this.width,
    required this.height,
    required this.spawnX,
    required this.spawnY,
    required this.rows,
    required this.buildings,
    required this.npcs,
    required this.tileset,
    required this.stationX,
    this.spawnNordX = -1,
    this.spawnNordY = -1,
    required this.stationY,
  });

  factory CityMap.fromJson(Map<String, dynamic> json) {
    final width = json['width'] as int;
    final height = json['height'] as int;
    final rows = List<String>.from(json['rows'] as List<dynamic>);
    if (rows.length != height) {
      throw FormatException('Erwartet $height Zeilen, gefunden ${rows.length}');
    }
    for (final row in rows) {
      if (row.length != width) {
        throw FormatException('Zeile hat Breite ${row.length}, erwartet $width: "$row"');
      }
      for (final ch in row.split('')) {
        cityTileFromChar(ch);
      }
    }
    var stationX = -1;
    var stationY = -1;
    for (var y = 0; y < height; y++) {
      final x = rows[y].indexOf('S');
      if (x >= 0) {
        stationX = x;
        stationY = y;
      }
    }
    final spawn = json['spawn'] as Map<String, dynamic>;
    return CityMap._(
      id: json['id'] as String,
      name: json['name'] as String,
      country: json['country'] as String,
      width: width,
      height: height,
      spawnX: spawn['x'] as int,
      spawnY: spawn['y'] as int,
      rows: rows,
      buildings: (json['buildings'] as List<dynamic>)
          .map((e) => CityBuilding.fromJson(e as Map<String, dynamic>))
          .toList(),
      npcs: ((json['npcs'] as List<dynamic>?) ?? [])
          .map((e) => CityNpc.fromJson(e as Map<String, dynamic>))
          .toList(),
      tileset: json['tileset'] as String? ?? 'stadt',
      spawnNordX: (json['spawnNord'] as Map<String, dynamic>?)?['x'] as int? ?? -1,
      spawnNordY: (json['spawnNord'] as Map<String, dynamic>?)?['y'] as int? ?? -1,
      stationX: stationX,
      stationY: stationY,
    );
  }

  /// Lädt eine Karte aus assets/cities (Stadt) oder assets/interiors (Innenraum).
  static Future<CityMap> load(String id, {String folder = 'cities'}) async {
    final raw = await rootBundle.loadString('assets/$folder/$id.json');
    return CityMap.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  bool inBounds(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;

  CityTile tileAt(int x, int y) => cityTileFromChar(rows[y][x]);

  bool isWalkable(int x, int y) {
    if (!inBounds(x, y)) return false;
    switch (tileAt(x, y)) {
      case CityTile.grass:
      case CityTile.road:
      case CityTile.plaza:
      case CityTile.bridge:
      case CityTile.entrance:
      case CityTile.exit:
      case CityTile.exitNorth:
      case CityTile.exitSouth:
      case CityTile.station:
      case CityTile.floor:
        return true;
      default:
        return false;
    }
  }

  bool isExit(int x, int y) {
    if (!inBounds(x, y)) return false;
    final t = tileAt(x, y);
    return t == CityTile.exit || t == CityTile.exitNorth || t == CityTile.exitSouth;
  }

  /// Ausgangsrichtung: 'X' Norden, 'Y' Süden, sonst null.
  String? exitCode(int x, int y) {
    if (!inBounds(x, y)) return null;
    final t = tileAt(x, y);
    if (t == CityTile.exitNorth) return 'X';
    if (t == CityTile.exitSouth) return 'Y';
    return null;
  }

  CityNpc? npcAt(int x, int y) {
    for (final n in npcs) {
      if (n.x == x && n.y == y) return n;
    }
    return null;
  }

  CityNpc? npcWithRole(String role) {
    for (final n in npcs) {
      if (n.role == role) return n;
    }
    return null;
  }

  CityBuilding? buildingAtEntrance(int x, int y) {
    for (final b in buildings) {
      if (b.entranceX == x && b.entranceY == y) return b;
    }
    return null;
  }
}
