import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

enum CityTile { grass, road, plaza, tree, water, building, entrance, exit }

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
  }
  throw FormatException('Unbekanntes Kartenzeichen: "$c"');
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
    );
  }

  static Future<CityMap> load(String id) async {
    final raw = await rootBundle.loadString('assets/cities/$id.json');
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
      case CityTile.entrance:
      case CityTile.exit:
        return true;
      default:
        return false;
    }
  }

  bool isExit(int x, int y) => inBounds(x, y) && tileAt(x, y) == CityTile.exit;

  CityBuilding? buildingAtEntrance(int x, int y) {
    for (final b in buildings) {
      if (b.entranceX == x && b.entranceY == y) return b;
    }
    return null;
  }
}
