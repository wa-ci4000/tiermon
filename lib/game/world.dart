import 'dart:math';

import '../data/models.dart';

enum Tile { sea, grass, tall, path, tree, water, wall, roof, door, plaza }

enum DoorKind { clinic, shop }

/// Eine Stadt entspricht einem Land. Die Position wird aus Breiten- und Längengrad berechnet.
class Town {
  final int index;
  final Country country;
  final int cx;
  final int cy;

  const Town({required this.index, required this.country, required this.cx, required this.cy});

  /// Ankunftspunkt auf dem Stadtplatz, an dem die Routen beginnen und enden.
  int get entryX => cx;
  int get entryY => cy + 1;
}

class _Edge {
  final int a;
  final int b;
  final double length;
  const _Edge(this.a, this.b, this.length);
}

/// Die Europa-Karte im Stil einer Kanto-Region: Städte (Länder) verbunden durch Routen,
/// dazwischen hohes Gras für Begegnungen und kleine Seen zum Angeln.
class World {
  static const int width = 140;
  static const int height = 84;

  final List<Tile> tiles;
  final List<int> regionOf;
  final List<Town> towns;
  final Map<int, DoorKind> doors;
  final Town startTown;

  World._({
    required this.tiles,
    required this.regionOf,
    required this.towns,
    required this.doors,
    required this.startTown,
  });

  int indexOf(int x, int y) => y * width + x;

  bool inBounds(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;

  Tile tileAt(int x, int y) => tiles[indexOf(x, y)];

  /// Das Land, zu dem eine Kachel gehört (nächstgelegene Stadt).
  Town regionAt(int x, int y) => towns[regionOf[indexOf(x, y)]];

  DoorKind? doorAt(int x, int y) => doors[indexOf(x, y)];

  static bool isWalkable(Tile tile) =>
      tile == Tile.grass || tile == Tile.tall || tile == Tile.path || tile == Tile.plaza;

  factory World.generate(List<Country> countries, {int seed = 7}) {
    final rng = Random(seed);
    final tiles = List<Tile>.filled(width * height, Tile.grass);

    void put(int x, int y, Tile tile) {
      if (x < 0 || y < 0 || x >= width || y >= height) return;
      tiles[y * width + x] = tile;
    }

    bool allGrass(int x0, int y0, int w, int h) {
      for (var y = y0; y < y0 + h; y++) {
        for (var x = x0; x < x0 + w; x++) {
          if (x < 0 || y < 0 || x >= width || y >= height) return false;
          final t = tiles[y * width + x];
          if (t != Tile.grass && t != Tile.tall) return false;
        }
      }
      return true;
    }

    // Meer am Kartenrand
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (x < 2 || y < 2 || x >= width - 2 || y >= height - 2) put(x, y, Tile.sea);
      }
    }

    // Städte nach Koordinaten projizieren und überlappende Städte auseinanderschieben.
    final n = countries.length;
    final px = countries.map((c) => 6 + (c.lon + 25) / 70 * 128).toList();
    final py = countries.map((c) => 6 + (72 - c.lat) / 38 * 72).toList();
    const minDist = 14.0;
    for (var iter = 0; iter < 2000; iter++) {
      var moved = false;
      for (var i = 0; i < n; i++) {
        for (var j = i + 1; j < n; j++) {
          var dx = px[j] - px[i];
          var dy = py[j] - py[i];
          var d = sqrt(dx * dx + dy * dy);
          if (d >= minDist) continue;
          if (d < 0.01) {
            dx = 1;
            dy = 0;
            d = 1;
          }
          final push = (minDist - d) / 2;
          final ux = dx / d;
          final uy = dy / d;
          px[i] -= ux * push;
          py[i] -= uy * push;
          px[j] += ux * push;
          py[j] += uy * push;
          moved = true;
        }
      }
      for (var i = 0; i < n; i++) {
        px[i] = px[i].clamp(10.0, width - 10.0).toDouble();
        py[i] = py[i].clamp(10.0, height - 10.0).toDouble();
      }
      if (!moved) break;
    }

    final towns = [
      for (var i = 0; i < n; i++)
        Town(index: i, country: countries[i], cx: px[i].round(), cy: py[i].round()),
    ];

    // Stadtplätze mit Gebäuden: Tierklinik links, Fangladen rechts.
    final doors = <int, DoorKind>{};
    for (final t in towns) {
      for (var y = t.cy - 2; y <= t.cy + 2; y++) {
        for (var x = t.cx - 5; x <= t.cx + 5; x++) {
          put(x, y, Tile.plaza);
        }
      }
      for (final dx in [-4, -3, -2, 2, 3, 4]) {
        put(t.cx + dx, t.cy - 4, Tile.roof);
        put(t.cx + dx, t.cy - 3, Tile.wall);
      }
      put(t.cx - 3, t.cy - 3, Tile.door);
      put(t.cx + 3, t.cy - 3, Tile.door);
      doors[(t.cy - 3) * width + (t.cx - 3)] = DoorKind.clinic;
      doors[(t.cy - 3) * width + (t.cx + 3)] = DoorKind.shop;
    }

    // Bäume auf freien Grasflächen
    for (var y = 2; y < height - 2; y++) {
      for (var x = 2; x < width - 2; x++) {
        if (tiles[y * width + x] == Tile.grass && rng.nextDouble() < 0.05) {
          tiles[y * width + x] = Tile.tree;
        }
      }
    }

    // Routen: minimaler Spannbaum über alle Städte, dazu je zwei nahe Nachbarn für Schleifen.
    final edges = <_Edge>[];
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        final dx = towns[i].entryX - towns[j].entryX;
        final dy = towns[i].entryY - towns[j].entryY;
        edges.add(_Edge(i, j, sqrt((dx * dx + dy * dy).toDouble())));
      }
    }
    edges.sort((a, b) => a.length.compareTo(b.length));

    final parent = List<int>.generate(n, (i) => i);
    int find(int a) {
      var x = a;
      while (parent[x] != x) {
        parent[x] = parent[parent[x]];
        x = parent[x];
      }
      return x;
    }

    final chosen = <_Edge>[];
    final chosenKeys = <int>{};
    for (final e in edges) {
      final ra = find(e.a);
      final rb = find(e.b);
      if (ra != rb) {
        parent[ra] = rb;
        chosen.add(e);
        chosenKeys.add(e.a * 1000 + e.b);
      }
    }
    for (var i = 0; i < n; i++) {
      final near = edges.where((e) => e.a == i || e.b == i).toList()
        ..sort((a, b) => a.length.compareTo(b.length));
      for (final e in near.take(2)) {
        final key = e.a * 1000 + e.b;
        if (!chosenKeys.contains(key)) {
          chosenKeys.add(key);
          chosen.add(e);
        }
      }
    }

    void carve(int x, int y) {
      if (x < 0 || y < 0 || x >= width || y >= height) return;
      final i = y * width + x;
      final t = tiles[i];
      if (t == Tile.grass || t == Tile.tall || t == Tile.tree) tiles[i] = Tile.path;
    }

    for (final e in chosen) {
      final a = towns[e.a];
      final b = towns[e.b];
      final y0 = a.entryY;
      var x = a.entryX;
      while (x != b.entryX) {
        x += x < b.entryX ? 1 : -1;
        carve(x, y0);
      }
      var y = y0;
      while (y != b.entryY) {
        y += y < b.entryY ? 1 : -1;
        carve(b.entryX, y);
      }
    }

    // Hohes Gras entlang der Routen
    for (var y = 1; y < height - 1; y++) {
      for (var x = 1; x < width - 1; x++) {
        if (tiles[y * width + x] != Tile.path) continue;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            final i = (y + dy) * width + (x + dx);
            if (tiles[i] == Tile.grass && rng.nextDouble() < 0.4) tiles[i] = Tile.tall;
          }
        }
      }
    }

    // Zusätzliche Grasflecken pro Land
    for (final t in towns) {
      for (var k = 0; k < 4; k++) {
        final gx = t.cx + rng.nextInt(21) - 10;
        final gy = t.cy + rng.nextInt(17) - 8;
        for (var dy = -2; dy <= 2; dy++) {
          for (var dx = -2; dx <= 2; dx++) {
            if (dx * dx + dy * dy > 5) continue;
            final x = gx + dx;
            final y = gy + dy;
            if (x < 2 || y < 2 || x >= width - 2 || y >= height - 2) continue;
            final i = y * width + x;
            if (tiles[i] == Tile.grass && rng.nextDouble() < 0.8) tiles[i] = Tile.tall;
          }
        }
      }
    }

    // Kleine Seen zum Angeln
    for (final t in towns) {
      if (rng.nextDouble() > 0.5) continue;
      for (var attempt = 0; attempt < 30; attempt++) {
        final lx = t.cx + rng.nextInt(19) - 9;
        final ly = t.cy + rng.nextInt(15) - 7;
        if (allGrass(lx, ly, 3, 2)) {
          for (var dy = 0; dy < 2; dy++) {
            for (var dx = 0; dx < 3; dx++) {
              put(lx + dx, ly + dy, Tile.water);
            }
          }
          break;
        }
      }
    }

    // Region jeder Kachel = nächstgelegene Stadt
    final regionOf = List<int>.filled(width * height, 0);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        var best = 0;
        var bestD = 1 << 30;
        for (final t in towns) {
          final dx = x - t.cx;
          final dy = y - t.cy;
          final d = dx * dx + dy * dy;
          if (d < bestD) {
            bestD = d;
            best = t.index;
          }
        }
        regionOf[y * width + x] = best;
      }
    }

    final startTown = towns.firstWhere((t) => t.country.isStart, orElse: () => towns.first);

    return World._(
      tiles: tiles,
      regionOf: regionOf,
      towns: towns,
      doors: doors,
      startTown: startTown,
    );
  }
}
