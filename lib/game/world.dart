import 'dart:math';

import '../data/models.dart';

/// Kachelarten der Overworld. Die Grafik kommt aus dem Atlas (lib/render/tile_assets.dart).
enum Tile { sea, grass, tall, path, tree, water, rock, cave, building, door, plaza, forest, bridge, deko, landmark, sign }

enum DoorKind { clinic, shop, station, post, research, haus, gehege }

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

/// Ein abgegrenztes Naturgebiet auf einer Ländergrenze. Eigene Tiere aus beiden Ländern, ohne Stufensperre.
class NaturGebiet {
  final String name;
  final String a;
  final String b;
  const NaturGebiet({required this.name, required this.a, required this.b});
}

String _naturName(String a, String b) {
  final s = {a, b};
  if (s.containsAll(['DE', 'FR'])) return 'Schwarzwald';
  if (s.containsAll(['ES', 'FR'])) return 'Pyrenäen';
  if (s.containsAll(['BE', 'NL'])) return 'Käferwald';
  return 'Grenzwald';
}

/// Ein Wahrzeichen im Stadtviertel. Der Infoschild-Tile liegt direkt davor.
class Landmark {
  final int x;
  final int y;
  final int signX;
  final int signY;
  final String name;
  final String datei;
  final String land;

  const Landmark({
    required this.x,
    required this.y,
    required this.signX,
    required this.signY,
    required this.name,
    required this.datei,
    required this.land,
  });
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
  static const double scale = 5.0;
  static const int margin = 12;
  static const double minTownDistance = 30;

  final int width;
  final int height;
  final List<Tile> tiles;
  final List<int> regionOf;
  final List<Town> towns;
  final Map<int, DoorKind> doors;
  final Town startTown;
  /// Höhlenpaare: Index einer Höhle auf das Gegenstück. caveIsB markiert die Seite B.
  final Map<int, int> caveLinkPartner;
  final Set<int> caveIsB;
  /// Verbindungen zwischen Orten: (Index A, Index B, ist eine Höhlenverbindung).
  final List<(int, int, bool)> routes;
  /// Wahrzeichen, Wohnhaus-Dekos (x, y, Variante) und Engpässe (Index → Stufe des gesperrten Landes).
  final List<Landmark> landmarks;
  final List<(int, int, int)> dekoHaeuser;
  final Map<int, int> gates;
  final Map<int, Landmark> signs;
  /// Naturgebiete je Feld (Index → Gebiet).
  final Map<int, NaturGebiet> zones;
  /// Tiergehege: Auslauf (x0, y0, x1, y1) hinter dem Haus und die Tür des Hauses.
  final (int, int, int, int)? gehegeBereich;
  final int? gehegeTuer;

  World._({
    required this.width,
    required this.height,
    required this.tiles,
    required this.regionOf,
    required this.towns,
    required this.doors,
    required this.startTown,
    required this.caveLinkPartner,
    required this.caveIsB,
    required this.routes,
    this.landmarks = const [],
    this.dekoHaeuser = const [],
    this.gates = const {},
    this.signs = const {},
    this.zones = const {},
    this.gehegeBereich,
    this.gehegeTuer,
  });

  int indexOf(int x, int y) => y * width + x;

  bool inBounds(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;

  Tile tileAt(int x, int y) => tiles[indexOf(x, y)];

  /// Das Land, zu dem eine Kachel gehört (nächstgelegene Stadt).
  Town regionAt(int x, int y) => towns[regionOf[indexOf(x, y)]];

  DoorKind? doorAt(int x, int y) => doors[indexOf(x, y)];

  /// Dienstleistungsgebäude relativ zum Ortszentrum: Art, linke obere Ecke des 3 × 3-Feldes, Türfeld.
  static const List<(DoorKind, int, int, int, int)> serviceLayout = [
    (DoorKind.clinic, -9, -5, -8, -3),
    (DoorKind.post, 5, -5, 6, -3),
    (DoorKind.station, -5, -5, -4, -3),
    (DoorKind.shop, 5, 5, 6, 5),
    (DoorKind.research, -1, -5, 0, -3),
  ];

  static bool isWalkable(Tile tile) =>
      tile == Tile.grass ||
      tile == Tile.tall ||
      tile == Tile.path ||
      tile == Tile.plaza ||
      tile == Tile.cave ||
      tile == Tile.bridge ||
      tile == Tile.sign;

  factory World.generate(
    List<Country> countries, {
    int seed = 7,
    Map<String, List<(String, String)>> wahrzeichen = const {},
  }) {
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

    // Stadtplätze: großer Platz, die Dienstleistungsgebäude stehen verteilt an den Ecken.
    final doors = <int, DoorKind>{};
    final caveLinkPartner = <int, int>{};
    final caveIsB = <int>{};
    for (final t in towns) {
      for (var y = t.cy - 2; y <= t.cy + 4; y++) {
        for (var x = t.cx - 9; x <= t.cx + 9; x++) {
          put(x, y, Tile.plaza);
        }
      }
      for (final s in serviceLayout) {
        final (kind, fx, fy, dx, dy) = s;
        for (var y = t.cy + fy; y < t.cy + fy + 3; y++) {
          for (var x = t.cx + fx; x < t.cx + fx + 3; x++) {
            put(x, y, Tile.building);
          }
        }
        put(t.cx + dx, t.cy + dy, Tile.door);
        doors[idx(t.cx + dx, t.cy + dy)] = kind;
      }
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
      for (final e in near.take(3)) {
        final key = e.a * 1000 + e.b;
        if (!chosenKeys.contains(key)) {
          chosenKeys.add(key);
          chosen.add(e);
        }
      }
    }

    // Zwei Orte mit nur einer Verbindung werden nur über eine Höhle erreichbar.
    final startIdx = towns.indexWhere((t) => t.country.isStart);
    final degree = List<int>.filled(n, 0);
    for (final e in chosen) {
      degree[e.a]++;
      degree[e.b]++;
    }
    final leaves = [
      for (var i = 0; i < n; i++)
        if (degree[i] == 1 && i != startIdx) i,
    ]..shuffle(rng);
    final caveEdges = <_Edge>[];
    for (final leaf in leaves.take(2)) {
      caveEdges.add(chosen.firstWhere((e) => e.a == leaf || e.b == leaf));
    }
    chosen.removeWhere((e) => caveEdges.contains(e));

    // Eine Route darf Gebäude und Plätze nicht zerstören. Höhlen bleiben erhalten.
    final routeCells = <int>{};
    void carve(int x, int y) {
      if (x < 0 || y < 0 || x >= width || y >= height) return;
      final t = tiles[idx(x, y)];
      if (t == Tile.building || t == Tile.door || t == Tile.plaza || t == Tile.cave) return;
      final ri = idx(x, y);
      // Über Meer und Seen führt eine Brücke, über Wald, Fels und Wiese ein Weg.
      tiles[ri] = (t == Tile.sea || t == Tile.water) ? Tile.bridge : Tile.path;
      routeCells.add(ri);
    }

    void carveLine(int x0, int y0, int x1, int y1) {
      var x = x0;
      var y = y0;
      while (x != x1) {
        x += x < x1 ? 1 : -1;
        carve(x, y);
      }
      while (y != y1) {
        y += y < y1 ? 1 : -1;
        carve(x, y);
      }
    }

    void rockLine(int x0, int y0, int x1, int y1) {
      void rock(int x, int y) {
        if (x < 0 || y < 0 || x >= width || y >= height) return;
        final t = tiles[idx(x, y)];
        if (t == Tile.building || t == Tile.door || t == Tile.plaza || t == Tile.cave) return;
        tiles[idx(x, y)] = Tile.rock;
      }

      var x = x0;
      var y = y0;
      while (x != x1) {
        x += x < x1 ? 1 : -1;
        rock(x, y);
      }
      while (y != y1) {
        y += y < y1 ? 1 : -1;
        rock(x, y);
      }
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

    // Höhlen-Verbindungen: Weg zur Höhle A, Höhle B, Weg zum Ort. Dazwischen liegt Fels.
    for (final e in caveEdges) {
      final leafIdx = degree[e.a] == 1 ? e.a : e.b;
      final nIdx = leafIdx == e.a ? e.b : e.a;
      final nt = towns[nIdx];
      final lt = towns[leafIdx];
      final dxAll = lt.entryX - nt.entryX;
      final dyAll = lt.entryY - nt.entryY;
      final ax = nt.entryX + (dxAll * 0.35).round();
      final ay = nt.entryY + (dyAll * 0.35).round();
      final bx = nt.entryX + (dxAll * 0.65).round();
      final by = nt.entryY + (dyAll * 0.65).round();
      carveLine(nt.entryX, nt.entryY, ax, ay);
      carveLine(bx, by, lt.entryX, lt.entryY);
      rockLine(ax, ay, bx, by);
      put(ax, ay, Tile.cave);
      put(bx, by, Tile.cave);
      final ia = idx(ax, ay);
      final ib = idx(bx, by);
      caveLinkPartner[ia] = ib;
      caveLinkPartner[ib] = ia;
      caveIsB.add(ib);
    }

    // Weg um Hindernisse herum (Breitensuche): verbindet zwei Punkte, auch wenn gerade Wege blockiert sind.
    void carvePath(int sx, int sy, int tx, int ty) {
      final start = idx(sx, sy);
      final goal = idx(tx, ty);
      final prev = <int, int>{start: -1};
      final queue = <int>[start];
      var head = 0;
      var found = false;
      while (head < queue.length) {
        final cur = queue[head++];
        if (cur == goal) {
          found = true;
          break;
        }
        final x = cur % width;
        final y = cur ~/ width;
        for (final d in const [
          [1, 0],
          [-1, 0],
          [0, 1],
          [0, -1],
        ]) {
          final nx = x + d[0];
          final ny = y + d[1];
          if (nx < 0 || ny < 0 || nx >= width || ny >= height) continue;
          final ni = idx(nx, ny);
          if (prev.containsKey(ni)) continue;
          final t = tiles[ni];
          if (t == Tile.building || t == Tile.door || t == Tile.cave) continue;
          prev[ni] = cur;
          queue.add(ni);
        }
      }
      if (!found) {
        carveLine(sx, sy, tx, ty);
        return;
      }
      var c = goal;
      while (c != start) {
        carve(c % width, c ~/ width);
        c = prev[c]!;
      }
    }

    // Sicherheitsnetz: Jeder Ort muss vom Startort aus erreichbar sein. Höhlen zählen als Verbindung.
    Set<int> reachableFrom(int sx, int sy) {
      final seen = <int>{idx(sx, sy)};
      final queue = <int>[idx(sx, sy)];
      while (queue.isNotEmpty) {
        final cur = queue.removeLast();
        final partner = caveLinkPartner[cur];
        if (partner != null && seen.add(partner)) queue.add(partner);
        final x = cur % width;
        final y = cur ~/ width;
        for (final d in const [
          [1, 0],
          [-1, 0],
          [0, 1],
          [0, -1],
        ]) {
          final nx = x + d[0];
          final ny = y + d[1];
          if (nx < 0 || ny < 0 || nx >= width || ny >= height) continue;
          final ni = idx(nx, ny);
          if (World.isWalkable(tiles[ni]) && seen.add(ni)) queue.add(ni);
        }
      }
      return seen;
    }

    // Sicherheitsnetz als Funktion: wird nach Routen und Höhlen sowie am Ende aufgerufen.
    void sichereVerbindung() {
    final anchor = towns[startIdx < 0 ? 0 : startIdx];
    for (var attempt = 0; attempt < n; attempt++) {
      final seen = reachableFrom(anchor.entryX, anchor.entryY);
      Town? lost;
      for (final t in towns) {
        if (!seen.contains(idx(t.entryX, t.entryY))) {
          lost = t;
          break;
        }
      }
      final u = lost;
      if (u == null) break;
      Town? near;
      var nearD = double.infinity;
      for (final t in towns) {
        if (!seen.contains(idx(t.entryX, t.entryY))) continue;
        final dx = (t.entryX - u.entryX).toDouble();
        final dy = (t.entryY - u.entryY).toDouble();
        final d = dx * dx + dy * dy;
        if (d < nearD) {
          nearD = d;
          near = t;
        }
      }
      final target = near;
      if (target == null) break;
      carvePath(u.entryX, u.entryY, target.entryX, target.entryY);
    }

    }

    sichereVerbindung();

    // Stadtviertel: Wohnhäuser, Parks und Wahrzeichen rund um jede Hauptstadt. Routen bleiben frei.
    bool frei(int x0, int y0, int w, int h) {
      for (var y = y0; y < y0 + h; y++) {
        for (var x = x0; x < x0 + w; x++) {
          if (x < 2 || y < 2 || x >= width - 2 || y >= height - 2) return false;
          final i = idx(x, y);
          final t = tiles[i];
          if (t != Tile.grass && t != Tile.tall && t != Tile.tree) return false;
          if (routeCells.contains(i)) return false;
        }
      }
      return true;
    }

    final dekoHaeuser = <(int, int, int)>[];
    final landmarks = <Landmark>[];
    final signs = <int, Landmark>{};
    bool istBruecke(String name) {
      final l = name.toLowerCase();
      return l.contains('brücke') || l.contains('bridge');
    }

    bool isFluss(int x, int y) =>
        x >= 0 && y >= 0 && x < width && y < height && tiles[idx(x, y)] == Tile.water;

    // Flüsse: lange, geschwungene Wasserläufe mit zwei Spuren Breite. Kreuzt ein Fluss eine Route,
    // wird die Stelle zur Brücke. Ein Fluss endet im Meer oder an einem anderen Fluss.
    final richtungen = <List<int>>[
      [1, 0],
      [-1, 0],
      [0, 1],
      [0, -1],
    ];
    for (var r = 0; r < 12; r++) {
      var x = 2 + rng.nextInt(width - 4);
      var y = 2 + rng.nextInt(height - 4);
      var richtung = richtungen[rng.nextInt(4)];
      for (var schritt = 0; schritt < 110; schritt++) {
        if (rng.nextDouble() < 0.1) richtung = richtungen[rng.nextInt(4)];
        final seitX = richtung[1] != 0 ? 1 : 0;
        final seitY = richtung[0] != 0 ? 1 : 0;
        for (var spur = 0; spur < 2; spur++) {
          final cx = x + seitX * spur;
          final cy = y + seitY * spur;
          if (cx < 2 || cy < 2 || cx >= width - 2 || cy >= height - 2) continue;
          final i = idx(cx, cy);
          final t0 = tiles[i];
          if (routeCells.contains(i)) {
            tiles[i] = Tile.bridge;
          } else if (t0 == Tile.grass || t0 == Tile.tall || t0 == Tile.tree || t0 == Tile.forest) {
            tiles[i] = Tile.water;
          }
        }
        x += richtung[0];
        y += richtung[1];
        if (x < 2 || y < 2 || x >= width - 2 || y >= height - 2) break;
        final ziel = tiles[idx(x, y)];
        if (ziel == Tile.sea || ziel == Tile.water) break;
      }
    }

    // Brücken-Wahrzeichen: nur dort, wo ein gerader Flussabschnitt mit Ufer auf beiden Seiten liegt.
    for (final t in towns) {
      final list = wahrzeichen[t.country.code] ?? const <(String, String)>[];
      final brueckenNamen = [for (final e in list) if (istBruecke(e.$1)) e];
      if (brueckenNamen.isEmpty) continue;
      bool geht(int x, int y) {
        if (x < 0 || y < 0 || x >= width || y >= height) return false;
        final i = idx(x, y);
        final tt = tiles[i];
        return (tt == Tile.grass || tt == Tile.tall || tt == Tile.tree) && !routeCells.contains(i);
      }

      final kand = <(int, int)>[];
      for (var y = t.cy - 16; y <= t.cy + 16; y++) {
        for (var x = t.cx - 16; x <= t.cx + 16; x++) {
          if (x < 3 || y < 3 || x + 3 >= width || y + 3 >= height) continue;
          var ok = true;
          for (var dy = -1; dy <= 2 && ok; dy++) {
            if (!isFluss(x, y + dy) || !isFluss(x + 1, y + dy)) ok = false;
          }
          for (var dy = -1; dy <= 2 && ok; dy++) {
            for (var dx = -1; dx <= 2 && ok; dx++) {
              final i = idx(x + dx, y + dy);
              final tt = tiles[i];
              final passt = tt == Tile.water || tt == Tile.grass || tt == Tile.tall || tt == Tile.tree;
              if (!passt || routeCells.contains(i)) ok = false;
            }
          }
          if (ok && geht(x - 2, y) && geht(x - 2, y + 1) && geht(x + 3, y) && geht(x + 3, y + 1) && geht(x - 1, y + 3)) {
            kand.add((x, y));
          }
        }
      }
      if (kand.isEmpty) continue;
      final (kx, ky) = kand[rng.nextInt(kand.length)];
      final fx = kx - 1;
      final fy = ky - 1;
      for (var y = fy; y < fy + 4; y++) {
        for (var x = fx; x < fx + 4; x++) {
          tiles[idx(x, y)] = Tile.bridge;
        }
      }
      tiles[idx(fx, fy + 4)] = Tile.sign;
      final (name, datei) = brueckenNamen.first;
      final lm = Landmark(
        x: fx,
        y: fy,
        signX: fx,
        signY: fy + 4,
        name: name,
        datei: datei,
        land: t.country.name,
      );
      landmarks.add(lm);
      signs[idx(fx, fy + 4)] = lm;
    }

    const viertelRadius = 18;
    for (final t in towns) {
      for (var by = t.cy - viertelRadius; by <= t.cy + viertelRadius - 8; by += 9) {
        for (var bx = t.cx - viertelRadius; bx <= t.cx + viertelRadius - 8; bx += 9) {
          final mx = bx + 4 - t.cx;
          final my = by + 4 - t.cy;
          if (mx * mx + my * my > viertelRadius * viertelRadius) continue;
          final roll = rng.nextDouble();
          if (roll < 0.75) {
            for (final p in const [
              [0, 0],
              [4, 0],
              [2, 4],
            ]) {
              final ax = bx + p[0];
              final ay = by + p[1];
              if (rng.nextDouble() < 0.2 || !frei(ax, ay, 3, 3)) continue;
              for (var y = ay; y < ay + 3; y++) {
                for (var x = ax; x < ax + 3; x++) {
                  tiles[idx(x, y)] = Tile.deko;
                }
              }
              dekoHaeuser.add((ax, ay, rng.nextInt(8)));
              if (rng.nextDouble() < 0.4 && frei(ax + 1, ay + 3, 1, 1)) {
                tiles[idx(ax + 1, ay + 3)] = Tile.door;
                doors[idx(ax + 1, ay + 3)] = DoorKind.haus;
              }
            }
          } else if (roll < 0.85) {
            for (var y = by; y < by + 8; y++) {
              for (var x = bx; x < bx + 8; x++) {
                if (frei(x, y, 1, 1) && rng.nextDouble() < 0.35) tiles[idx(x, y)] = Tile.tree;
              }
            }
          }
        }
      }

      final list = [for (final e in wahrzeichen[t.country.code] ?? const <(String, String)>[]) if (!istBruecke(e.$1)) e];
      var naechstes = 0;
      final kandidaten = <(int, int)>[];
      for (var by = t.cy - 14; by <= t.cy + 8; by++) {
        for (var bx = t.cx - 14; bx <= t.cx + 10; bx++) {
          final mx = bx + 2 - t.cx;
          final my = by + 2 - t.cy;
          final d2 = mx * mx + my * my;
          if (d2 < 36 || d2 > 196) continue;
          kandidaten.add((bx, by));
        }
      }
      kandidaten.shuffle(rng);
      for (final (bx, by) in kandidaten) {
        if (naechstes >= 2 || naechstes >= list.length) break;
        if (!frei(bx, by, 4, 5)) continue;
        final (name, datei) = list[naechstes];
        naechstes++;
        for (var y = by; y < by + 4; y++) {
          for (var x = bx; x < bx + 4; x++) {
            tiles[idx(x, y)] = Tile.landmark;
          }
        }
        tiles[idx(bx + 1, by + 4)] = Tile.sign;
        final lm = Landmark(
          x: bx,
          y: by,
          signX: bx + 1,
          signY: by + 4,
          name: name,
          datei: datei,
          land: t.country.name,
        );
        landmarks.add(lm);
        signs[idx(bx + 1, by + 4)] = lm;
      }
    }

    // Wohnhäuser mit Tür: mehrere frei stehende Häuser pro Land, Tür zur Straße hin.
    for (final t in towns) {
      var gebaut = 0;
      for (var versuch = 0; versuch < 600 && gebaut < 4; versuch++) {
        final ax = t.cx + rng.nextInt(33) - 16;
        final ay = t.cy + rng.nextInt(25) - 12;
        if (!frei(ax, ay, 3, 4)) continue;
        if (!frei(ax + 1, ay + 3, 1, 2)) continue;
        if (towns.any((o) => (o.entryX - ax).abs() + (o.entryY - ay).abs() < 6)) continue;
        for (var y = ay; y < ay + 3; y++) {
          for (var x = ax; x < ax + 3; x++) {
            tiles[idx(x, y)] = Tile.deko;
          }
        }
        dekoHaeuser.add((ax, ay, rng.nextInt(8)));
        tiles[idx(ax + 1, ay + 3)] = Tile.door;
        doors[idx(ax + 1, ay + 3)] = DoorKind.haus;
        gebaut++;
      }
    }

    // Tiergehege: ein Haus mit großem Auslauf dahinter, weit weg vom Startort in Deutschland.
    int? gehegeTuer;
    (int, int, int, int)? gehegeBereich;
    final gStart = towns.firstWhere((t) => t.country.isStart, orElse: () => towns.first);
    for (var versuch = 0; versuch < 4000 && gehegeTuer == null; versuch++) {
      final ax = 8 + rng.nextInt(width - 24);
      final ay = 14 + rng.nextInt(height - 26);
      final rg = regionOf[idx(ax, ay)];
      if (towns[rg].country.code != 'DE') continue;
      if ((ax - gStart.cx).abs() + (ay - gStart.cy).abs() < 22) continue;
      if (!frei(ax, ay, 3, 4) || !frei(ax + 1, ay + 3, 1, 2)) continue;
      // Auslauf: 15 × 10 Felder direkt hinter dem Haus, alle im selben Land und frei.
      final x0 = ax - 6;
      final x1 = ax + 8;
      final y0 = ay - 10;
      final y1 = ay - 1;
      var ok = true;
      for (var y = y0; y <= y1 && ok; y++) {
        for (var x = x0; x <= x1 && ok; x++) {
          if (x < 3 || y < 3 || x >= width - 3 || y >= height - 3) {
            ok = false;
            break;
          }
          final ii = idx(x, y);
          final t0 = tiles[ii];
          if (regionOf[ii] != rg) ok = false;
          if (t0 != Tile.grass && t0 != Tile.tall && t0 != Tile.tree) ok = false;
          if (routeCells.contains(ii)) ok = false;
        }
      }
      if (!ok) continue;
      for (var y = y0; y <= y1; y++) {
        for (var x = x0; x <= x1; x++) {
          final randKante = x == x0 || x == x1 || y == y0 || y == y1;
          tiles[idx(x, y)] = randKante ? Tile.rock : Tile.grass;
        }
      }
      for (var y = ay; y < ay + 3; y++) {
        for (var x = ax; x < ax + 3; x++) {
          tiles[idx(x, y)] = Tile.deko;
        }
      }
      dekoHaeuser.add((ax, ay, rng.nextInt(8)));
      tiles[idx(ax + 1, ay + 3)] = Tile.door;
      doors[idx(ax + 1, ay + 3)] = DoorKind.gehege;
      gehegeTuer = idx(ax + 1, ay + 3);
      gehegeBereich = (x0, y0, x1, y1);
      carvePath(ax + 1, ay + 4, gStart.entryX, gStart.entryY);
    }

    // Naturgebiete: abgegrenzte Wald- und Berglandschaften genau auf einer Ländergrenze, an der eine Route
    // hindurchführt. Die Route ist der Eingang, Fels umgibt das Gebiet. Es verbindet beide Länder.
    final zones = <int, NaturGebiet>{};
    final kreuzungen = <(int, int)>[];
    for (final i in routeCells) {
      final x = i % width;
      final y = i ~/ width;
      for (final d in const [
        [1, 0],
        [0, 1],
      ]) {
        final nx = x + d[0];
        final ny = y + d[1];
        if (nx >= width || ny >= height) continue;
        final j = idx(nx, ny);
        if (!routeCells.contains(j) || regionOf[i] == regionOf[j]) continue;
        kreuzungen.add((i, j));
      }
    }
    kreuzungen.shuffle(rng);
    final gewaehlt = <int>[];
    const naturRadius = 6;
    for (final (i, j) in kreuzungen) {
      if (gewaehlt.length >= 5) break;
      final cx = i % width;
      final cy = i ~/ width;
      if (towns.any((t) => (t.entryX - cx).abs() + (t.entryY - cy).abs() < 14)) continue;
      if (gewaehlt.any((g) => (g % width - cx).abs() + (g ~/ width - cy).abs() < 40)) continue;
      gewaehlt.add(i);
      final ta = towns[regionOf[i]];
      final tb = towns[regionOf[j]];
      final zone = NaturGebiet(name: _naturName(ta.country.code, tb.country.code), a: ta.country.code, b: tb.country.code);
      for (var y = cy - naturRadius - 1; y <= cy + naturRadius + 1; y++) {
        for (var x = cx - naturRadius - 1; x <= cx + naturRadius + 1; x++) {
          if (x < 2 || y < 2 || x >= width - 2 || y >= height - 2) continue;
          final d2 = (x - cx) * (x - cx) + (y - cy) * (y - cy);
          if (d2 > (naturRadius + 1) * (naturRadius + 1)) continue;
          final k = idx(x, y);
          if (routeCells.contains(k)) continue;
          final t0 = tiles[k];
          final natuerlich = t0 == Tile.grass || t0 == Tile.tall || t0 == Tile.tree || t0 == Tile.forest;
          if (d2 > naturRadius * naturRadius) {
            // Außenring: geschlossene Felswand
            if (natuerlich) tiles[k] = Tile.rock;
            continue;
          }
          zones[k] = zone;
          if (natuerlich) tiles[k] = rng.nextDouble() < 0.7 ? Tile.tall : Tile.tree;
        }
      }
    }

    // Ländergrenzen: überall Fels. Die einzigen Übergänge sind die Routen (Engpässe).
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final i = idx(x, y);
        if (routeCells.contains(i) || zones.containsKey(i)) continue;
        final t = tiles[i];
        if (t != Tile.grass && t != Tile.tall && t != Tile.tree && t != Tile.forest) continue;
        final r = regionOf[i];
        var border = false;
        for (final d in const [
          [1, 0],
          [-1, 0],
          [0, 1],
          [0, -1],
        ]) {
          final nx = x + d[0];
          final ny = y + d[1];
          if (nx < 0 || ny < 0 || nx >= width || ny >= height) continue;
          if (regionOf[idx(nx, ny)] != r) {
            border = true;
            break;
          }
        }
        if (border) tiles[i] = Tile.rock;
      }
    }

    // Engpässe: Jeder Übergang über eine Route ist ein Engpass. Hat das Zielland eine höhere Stufe, steht dort ein Wächter.
    // Fels engt den Weg an dieser Stelle ein.
    final gates = <int, int>{};
    for (final i in routeCells) {
      final x = i % width;
      final y = i ~/ width;
      for (final d in const [
        [1, 0],
        [0, 1],
      ]) {
        final nx = x + d[0];
        final ny = y + d[1];
        if (nx >= width || ny >= height) continue;
        final j = idx(nx, ny);
        if (!routeCells.contains(j)) continue;
        final ra = regionOf[i];
        final rb = regionOf[j];
        if (ra == rb) continue;
        final sa = towns[ra].country.stufe;
        final sb = towns[rb].country.stufe;
        final gate = sa > sb ? i : j;
        final gx = gate % width;
        final gy = gate ~/ width;
        // Wert 0: Übergang ohne Wächter, sonst die Mindeststufe des höheren Landes.
        gates[gate] = (sa == sb || zones.containsKey(gate)) ? 0 : max(sa, sb);
        if (zones.containsKey(gate)) continue;
        final horizontal = routeCells.contains(idx(gx - 1, gy)) || routeCells.contains(idx(gx + 1, gy));
        for (final off in const [-2, -1, 1, 2]) {
          final ex = horizontal ? gx : gx + off;
          final ey = horizontal ? gy + off : gy;
          if (ex < 0 || ey < 0 || ex >= width || ey >= height) continue;
          final e = idx(ex, ey);
          if (tiles[e] == Tile.grass || tiles[e] == Tile.tall || tiles[e] == Tile.tree) {
            tiles[e] = Tile.rock;
          }
        }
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

    // Hohes Gras abseits der Orte: Felder zwischen den Ländern, auf denen wilde Tiere erscheinen.
    for (var k = 0; k < 40; k++) {
      final cx = 3 + rng.nextInt(width - 6);
      final cy = 3 + rng.nextInt(height - 6);
      var nah = false;
      for (final t in towns) {
        if ((t.cx - cx).abs() + (t.cy - cy).abs() < 8) {
          nah = true;
          break;
        }
      }
      if (nah) continue;
      final rad = 2 + rng.nextInt(2);
      for (var y = cy - rad; y <= cy + rad; y++) {
        for (var x = cx - rad; x <= cx + rad; x++) {
          if (x < 2 || y < 2 || x >= width - 2 || y >= height - 2) continue;
          if ((x - cx) * (x - cx) + (y - cy) * (y - cy) > rad * rad) continue;
          final i = idx(x, y);
          if (tiles[i] == Tile.grass && !routeCells.contains(i)) tiles[i] = Tile.tall;
        }
      }
    }

    sichereVerbindung();

    final routeList = <(int, int, bool)>[
      for (final e in chosen) (e.a, e.b, false),
      for (final e in caveEdges) (e.a, e.b, true),
    ];

    final startTown = towns.firstWhere((t) => t.country.isStart, orElse: () => towns.first);

    return World._(
      width: width,
      height: height,
      tiles: tiles,
      regionOf: regionOf,
      towns: towns,
      doors: doors,
      startTown: startTown,
      caveLinkPartner: caveLinkPartner,
      caveIsB: caveIsB,
      routes: routeList,
      landmarks: landmarks,
      dekoHaeuser: dekoHaeuser,
      gates: gates,
      signs: signs,
      zones: zones,
      gehegeBereich: gehegeBereich,
      gehegeTuer: gehegeTuer,
    );
  }
}
