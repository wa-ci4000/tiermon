import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/render/autotile.dart';

/// Baut eine Nachbarschaft aus einer Liste von Gelände-Feldern relativ zur Mitte.
SameTerrain _area(Set<List<int>> land) =>
    (dx, dy) => land.any((p) => p[0] == dx && p[1] == dy);

void main() {
  const center = [0, 0];

  test('Vollständig umgeben ergibt Füllung', () {
    final all = {
      [0, -1], [1, -1], [1, 0], [1, 1], [0, 1], [-1, 1], [-1, 0], [-1, -1], center,
    };
    expect(terrainName(prefix: 'wald', same: _area(all), hash: 0), 'wald_dicht_1');
    expect(terrainName(prefix: 'wald', same: _area(all), hash: 1), 'wald_dicht_2');
  });

  test('Gelände nur im Süden: Kante Süd', () {
    // Nachbar im Norden ist kein Gelände, alle anderen Seiten sind Gelände
    final land = {
      [1, 0], [0, 1], [-1, 0], [1, 1], [-1, 1], [1, -1], [-1, -1],
    };
    expect(terrainName(prefix: 'wald', same: _area(land), hash: 0), 'wald_kante_s');
  });

  test('Zwei benachbarte Seiten ohne Gelände: Außenecke', () {
    // Norden und Osten frei, Süden und Westen Gelände -> Gelände liegt in der Südwest-Ecke
    final land = {
      [0, 1], [-1, 0], [-1, 1],
    };
    expect(terrainName(prefix: 'wald', same: _area(land), hash: 0), 'wald_aussenecke_sw');
  });

  test('Vier Seiten Gelände, eine Ecke frei: Innenecke', () {
    final land = {
      [0, -1], [1, 0], [0, 1], [-1, 0], [1, 1], [-1, 1], [-1, -1], center,
    };
    expect(terrainName(prefix: 'meer', same: _area(land), hash: 0), 'meer_innenecke_no');
  });

  test('Einzelnes Feld im Meer bekommt eine Kante, nie eine Füllung', () {
    expect(terrainName(prefix: 'meer', same: _area({}), hash: 0), startsWith('meer_kante_'));
  });

  test('Wege verbinden sich passend', () {
    expect(pathName(n: true, e: true, s: true, w: true), 'weg_kreuzung');
    expect(pathName(n: true, e: false, s: true, w: false), 'weg_gerade_ns');
    expect(pathName(n: false, e: true, s: false, w: true), 'weg_gerade_ow');
    expect(pathName(n: true, e: true, s: false, w: false), 'weg_kurve_no');
    expect(pathName(n: false, e: true, s: true, w: false), 'weg_kurve_os');
    expect(pathName(n: false, e: false, s: true, w: false), 'weg_ende_s');
    expect(pathName(n: true, e: true, s: true, w: false), 'weg_abzweig_ohne_w');
  });

  test('Varianten für Gras und Wege sind stabil', () {
    expect(grassName(17), grassName(17));
    expect(tallGrassName(2), 'hohes_gras_1');
  });
}
