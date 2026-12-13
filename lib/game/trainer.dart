import 'dart:math';

import 'world.dart';

/// Ein Tierhalter. Er fordert den Spieler zum Kampf, sobald der ihn in seiner Sichtlinie betritt.
class Tierhalter {
  final String id;
  final String name;
  final String land;
  final int seed;
  int x;
  int y;
  /// Blickrichtung (fx, fy): von der Grenze weg. Aktiviert wird nur, wer aus dieser Richtung kommt.
  final int fx;
  final int fy;
  /// Platz neben dem Weg, auf den der Tierhalter nach dem Sieg tritt, damit der Weg frei ist.
  final int sx;
  final int sy;

  Tierhalter({
    required this.id,
    required this.name,
    required this.land,
    required this.seed,
    required this.x,
    required this.y,
    required this.fx,
    required this.fy,
    required this.sx,
    required this.sy,
  });
}

const List<String> _namen = [
  'Jonas', 'Mara', 'Tobias', 'Lisa', 'Karim', 'Sofia', 'Paul', 'Nina',
  'Ruben', 'Elif', 'Milan', 'Anja', 'Felix', 'Lukas', 'Ingrid', 'Bastian',
];

/// Verteilt Tierhalter auf die Wege an den Ländergrenzen, auf der Seite des Landes, aus dem man kommt.
/// Dort gibt es kein Ausweichen: der Weg ist eng, Fels auf beiden Seiten.
List<Tierhalter> spawnTierhalter(World w) {
  final rng = Random(4242);
  final out = <Tierhalter>[];
  final gates = w.gates.keys.toList()..sort();
  for (final g in gates) {
    if (rng.nextDouble() > 0.6) continue;
    final gx = g % w.width;
    final gy = g ~/ w.width;
    final gateRegion = w.regionAt(gx, gy);
    var gesetzt = false;
    for (final d in const [
      [1, 0],
      [-1, 0],
      [0, 1],
      [0, -1],
    ]) {
      if (gesetzt) break;
      // Auf dem Weg vom Engpass weg zum anderen Land: erste Stelle mit freiem Platz neben dem Weg.
      for (var k = 1; k <= 6 && !gesetzt; k++) {
        final nx = gx + d[0] * k;
        final ny = gy + d[1] * k;
        if (!w.inBounds(nx, ny)) break;
        if (w.tileAt(nx, ny) != Tile.path) break;
        final ni = w.indexOf(nx, ny);
        if (w.gates.containsKey(ni) || w.zones.containsKey(ni)) break;
        final other = w.regionAt(nx, ny);
        if (other.index == gateRegion.index) break;
        if (k < 2) continue;
        final seiten = d[0] != 0 ? [[0, 1], [0, -1]] : [[1, 0], [-1, 0]];
        int? sxF;
        int? syF;
        for (final s in seiten) {
          final ax = nx + s[0];
          final ay = ny + s[1];
          if (!w.inBounds(ax, ay)) continue;
          final at = w.tileAt(ax, ay);
          final ai = w.indexOf(ax, ay);
          if ((at == Tile.grass || at == Tile.tall) && !w.gates.containsKey(ai) && !w.zones.containsKey(ai)) {
            sxF = ax;
            syF = ay;
            break;
          }
        }
        if (sxF == null || syF == null) continue;
        out.add(
          Tierhalter(
            id: 'th_${out.length}',
            name: _namen[rng.nextInt(_namen.length)],
            land: other.country.code,
            seed: rng.nextInt(1 << 30),
            x: nx,
            y: ny,
            fx: d[0],
            fy: d[1],
            sx: sxF,
            sy: syF,
          ),
        );
        gesetzt = true;
      }
    }
  }
  return out;
}

/// Sieht der Tierhalter den Spieler? Nur geradeaus, bis zu vier Felder weit, ohne Hindernis dazwischen.
bool siehtSpieler(Tierhalter t, World w, int px, int py) {
  final dx = px - t.x;
  final dy = py - t.y;
  // Nur in Blickrichtung, bis zu vier Felder weit.
  final k = dx * t.fx + dy * t.fy;
  if (k < 1 || k > 4) return false;
  if (dx != k * t.fx || dy != k * t.fy) return false;
  for (var s = 1; s < k; s++) {
    if (!World.isWalkable(w.tileAt(t.x + t.fx * s, t.y + t.fy * s))) return false;
  }
  return true;
}

/// Steht der Spieler direkt vor dem Tierhalter (in Blickrichtung)?
bool vonVorne(Tierhalter t, int px, int py) => px == t.x + t.fx && py == t.y + t.fy;
