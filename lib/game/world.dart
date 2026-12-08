import 'dart:math';

import '../data/models.dart';

/// Kachelarten der Overworld. Die Grafik kommt aus dem Atlas (lib/render/tile_assets.dart).
enum Tile { sea, grass, tall, path, tree, water, rock, cave, building, door, plaza, forest, bridge }

enum DoorKind { clinic, shop }

/// Eine Stadt entspricht einem Land.
class Town {
  final int index;
  final Country country;
  final int cx;
  final int cy;

  const Town({required this.index, required this.country, required this.cx, required this.cy});

  /// Ankunftspunkt auf dem Stadtplatz, an dem die Routen beginnen.
  int get entryX => cx;
  int get entryY => cy + 1;
}

class _Edge {
  final int a;
  final int b;
  final double length;
  const _Edge(this.a, this.b, this.length);
}

/// Glatter Zufallsnoise, steuert Meer, Gebirge und Wald.
class _Noise {
  static const int _n = 64;
  final List<double> _v;

  _Noise(Random rng) : _v = List<double>.generate(_n * _n, (_) => rng.nextDouble());

  double sample(double x, double y, double cell) {
    final gx = x / cell;
    final gy = y / cell;
    final x0 = gx.floor();
    final y0 = gy.floor();
    final fx = gx - x0;
    final fy = gy - y0;
    final sx = fx * fx * (3 - 2 * fx);
    final sy = fy * fy * (3 - 2 * fy);
    double at(int i, int j) => _v[(((j % _n) + _n) % _n) * _n + (((i % _n) + _n) % _n)];
    final top = at(x0, y0) + (at(x0 + 1, y0) - at(x0, y0)) * sx;
    final bottom = at(x0, y0 + 1) + (at(x0 + 1, y0 + 1) - at(x0, y0 + 1)) * sx;
    return top + (bottom - top) * sy;
  }
}

/// Die Europakarte. Länder liegen weit auseinander, dazwischen liegen Wälder, Wiesen,
/// Gebirge mit Höhlen und Meere. Routen verbinden alle Städte.
class World {
  /// Kacheln pro Grad. Größer heißt mehr Abstand zwischen den Ländern.
  static const double scale = 4.0;
  static const int margin = 12;
  static const double minTownDistance = 30;

  final int width;
  final int height;
  final List<Tile> tiles;
  final List<int> regionOf;
  final List<Town> towns;
  final Map<int, DoorKind> doors;
  final Town startTown;

  World._({
    required this.width,
    required this.height,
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
      tile == Tile.grass ||
      tile == Tile.tall ||
      tile == Tile.path ||
      tile == Tile.plaza ||
      tile == Tile.cave ||
      tile == Tile.bridge;

  factory World.generate(List<Country> countries, {int seed = 7}) {
    final rng = Random(seed);
    final width = margin * 2 + (70 * scale).round();
    final height = margin * 2 + (38 * scale).round();
    final tiles = List<Tile>.filled(width * height, Tile.grass);
    int idx(int x, int y) => y * width + x;

    void put(int x, int y, Tile tile) {
      if (x < 0 || y < 0 || x >= width || y >= height) return;
      tiles[idx(x, y)] = tile;
    }

    // Städte nach Koordinaten projizieren und so weit auseinanderschieben, dass sie frei bleiben.
    final n = countries.length;
    final px = countries.map((c) => margin + (c.lon + 25) * scale).toList();
    final py = countries.map((c) => margin + (72 - c.lat) * scale).toList();
    for (var iter = 0; iter < 2000; iter++) {
      var moved = false;
      for (var i = 0; i < n; i++) {
        for (var j = i + 1; j < n; j++) {
          var dx = px[j] - px[i];
          var dy = py[j] - py[i];
          var d = sqrt(dx * dx + dy * dy);
          if (d >= minTownDistance) continue;
          if (d < 0.01) {
            dx = 1;
            dy = 0;
            d = 1;
          }
          final push = (minTownDistance - d) / 2;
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
        px[i] = px[i].clamp(margin + 6.0, width - margin - 6.0).toDouble();
        py[i] = py[i].clamp(margin + 6.0, height - margin - 6.0).toDouble();
      }
      if (!moved) break;
    }

    final towns = [
      for (var i = 0; i < n; i++)
        Town(index: i, country: countries[i], cx: px[i].round(), cy: py[i].round()),
    ];

    // Nächste Stadt und Entfernung für jede Kachel
    final regionOf = List<int>.filled(width * height, 0);
    final distOf = List<double>.filled(width * height, 0);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        var best = 0;
        var bestD = double.infinity;
        for (final t in towns) {
          final dx = (x - t.cx).toDouble();
          final dy = (y - t.cy).toDouble();
          final d = dx * dx + dy * dy;
          if (d < bestD) {
            bestD = d;
            best = t.index;
          }
        }
        regionOf[idx(x, y)] = best;
        distOf[idx(x, y)] = sqrt(bestD);
      }
    }

    // Landschaft: Meer, Gebirge, Wald, Wiese
    final seaNoise = _Noise(rng);
    final mountainNoise = _Noise(rng);
    final forestNoise = _Noise(rng);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final i = idx(x, y);
        if (x < 3 || y < 3 || x >= width - 3 || y >= height - 3) {
          tiles[i] = Tile.sea;
          continue;
        }
        final d = distOf[i];
        final fx = x.toDouble();
        final fy = y.toDouble();
        if (d > 9 && seaNoise.sample(fx, fy, 30) < 0.24) {
          tiles[i] = Tile.sea;
        } else if (d > 8 && mountainNoise.sample(fx, fy, 22) > 0.66) {
          tiles[i] = Tile.rock;
        } else if (forestNoise.sample(fx, fy, 18) > 0.6) {
          tiles[i] = Tile.forest;
        } else {
          tiles[i] = rng.nextDouble() < 0.2 ? Tile.tall : Tile.grass;
        }
      }
    }

    // Höhleneingänge am Rand von Gebirgen
    const dirs = [
      [1, 0],
      [-1, 0],
      [0, 1],
      [0, -1],
    ];
    for (var y = 1; y < height - 1; y++) {
      for (var x = 1; x < width - 1; x++) {
        final i = idx(x, y);
        if (tiles[i] != Tile.rock || rng.nextDouble() > 0.03) continue;
        final nextToWalkable = dirs.any((d) {
          final t = tiles[idx(x + d[0], y + d[1])];
          return t == Tile.grass || t == Tile.tall;
        });
        if (nextToWalkable) tiles[i] = Tile.cave;
      }
    }

    // Stadtplätze mit zwei Gebäuden: Tierarztpraxis links, Fangladen rechts.
    final doors = <int, DoorKind>{};
    for (final t in towns) {
      for (var y = t.cy - 1; y <= t.cy + 2; y++) {
        for (var x = t.cx - 5; x <= t.cx + 5; x++) {
          put(x, y, Tile.plaza);
        }
      }
      for (var y = t.cy - 4; y <= t.cy - 2; y++) {
        for (final x in [t.cx - 4, t.cx - 3, t.cx - 2, t.cx + 2, t.cx + 3, t.cx + 4]) {
          put(x, y, Tile.building);
        }
      }
      put(t.cx - 3, t.cy - 2, Tile.door);
      put(t.cx + 3, t.cy - 2, Tile.door);
      doors[idx(t.cx - 3, t.cy - 2)] = DoorKind.clinic;
      doors[idx(t.cx + 3, t.cy - 2)] = DoorKind.shop;
    }

    // Routen: minimaler Spannbaum über alle Städte, dazu je zwei nahe Nachbarn.
    final edges = <_Edge>[];
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        final dx = (towns[i].entryX - towns[j].entryX).toDouble();
        final dy = (towns[i].entryY - towns[j].entryY).toDouble();
        edges.add(_Edge(i, j, sqrt(dx * dx + dy * dy)));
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

    // Eine Route darf Gebäude und Plätze nicht zerstören. Höhlen bleiben erhalten.
    void carve(int x, int y) {
      if (x < 0 || y < 0 || x >= width || y >= height) return;
      final t = tiles[idx(x, y)];
      if (t == Tile.building || t == Tile.door || t == Tile.plaza || t == Tile.cave) return;
      // Über Meer und Seen führt eine Brücke, über Wald, Fels und Wiese ein Weg.
      tiles[idx(x, y)] = (t == Tile.sea || t == Tile.water) ? Tile.bridge : Tile.path;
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
        if (tiles[idx(x, y)] != Tile.path) continue;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            final i = idx(x + dx, y + dy);
            if (tiles[i] == Tile.grass && rng.nextDouble() < 0.4) tiles[i] = Tile.tall;
          }
        }
      }
    }

    // Kleine Seen zum Angeln auf freien Wiesenflächen
    bool freeMeadow(int x0, int y0, int w, int h) {
      for (var y = y0; y < y0 + h; y++) {
        for (var x = x0; x < x0 + w; x++) {
          if (x < 0 || y < 0 || x >= width || y >= height) return false;
          final t = tiles[idx(x, y)];
          if (t != Tile.grass && t != Tile.tall) return false;
        }
      }
      return true;
    }

    for (final t in towns) {
      if (rng.nextDouble() > 0.4) continue;
      for (var attempt = 0; attempt < 30; attempt++) {
        final lx = t.cx + rng.nextInt(41) - 20;
        final ly = t.cy + rng.nextInt(31) - 15;
        if (freeMeadow(lx, ly, 3, 2)) {
          for (var dy = 0; dy < 2; dy++) {
            for (var dx = 0; dx < 3; dx++) {
              put(lx + dx, ly + dy, Tile.water);
            }
          }
          break;
        }
      }
    }

    final startTown = towns.firstWhere((t) => t.country.isStart, orElse: () => towns.first);

    return World._(
      width: width,
      height: height,
      tiles: tiles,
      regionOf: regionOf,
      towns: towns,
      doors: doors,
      startTown: startTown,
    );
  }
}
