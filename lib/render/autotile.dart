/// Wählt für jedes Feld die passende Kachel aus dem Kartenpaket.
///
/// Namenskonvention: Bei Kanten und Außenecken liegt das benannte Gelände an der
/// genannten Seite beziehungsweise Ecke. Bei Innenecken liegt dort der Ausschnitt
/// für Wiese oder Sand.

/// Prüft, ob das Nachbarfeld (dx, dy) zum selben Gelände gehört.
typedef SameTerrain = bool Function(int dx, int dy);

/// Nummer der Variante aus einer Position, damit Muster nicht gleich wirken.
int cellHash(int x, int y) => ((x * 73856093) ^ (y * 19349663)) & 0x7fffffff;

String grassName(int hash) {
  if (hash % 17 == 0) {
    const flowers = ['blumen_rosa', 'blumen_gelb', 'blumen_weiss'];
    return flowers[(hash ~/ 17) % flowers.length];
  }
  const grass = ['wiese_1', 'wiese_2', 'wiese_3'];
  return grass[hash % grass.length];
}

String tallGrassName(int hash) => hash.isEven ? 'hohes_gras_1' : 'hohes_gras_2';

String forestFillName(int hash) => hash.isEven ? 'wald_dicht_1' : 'wald_dicht_2';

String pavementName(int hash) => hash.isEven ? 'stadt/pflaster_1' : 'stadt/pflaster_2';

/// Name für Wald, Meer oder Binnenwasser. prefix ist 'wald', 'meer' oder 'binnenwasser'.
/// Die Kachel zeigt das Gelände auf der Seite, die dem Nachbarn ohne Gelände gegenüber liegt.
String terrainName({
  required String prefix,
  required SameTerrain same,
  required int hash,
  String? fill,
}) {
  final n = same(0, -1);
  final e = same(1, 0);
  final s = same(0, 1);
  final w = same(-1, 0);

  // Seiten, auf denen das Gelände liegt: gegenüber von jedem Nachbarn ohne Gelände.
  final sides = <String>[];
  if (!n) sides.add('s');
  if (!e) sides.add('w');
  if (!s) sides.add('n');
  if (!w) sides.add('o');

  if (sides.isEmpty) {
    // Alle vier Seiten sind Gelände. Eine fehlende Ecke ergibt eine Innenecke.
    if (!same(1, -1)) return '${prefix}_innenecke_no';
    if (!same(1, 1)) return '${prefix}_innenecke_so';
    if (!same(-1, 1)) return '${prefix}_innenecke_sw';
    if (!same(-1, -1)) return '${prefix}_innenecke_nw';
    return fill ?? '${prefix}_dicht_${hash.isEven ? 1 : 2}';
  }
  if (sides.length == 1) return '${prefix}_kante_${sides.first}';
  if (sides.length == 2) {
    final corner = _corner(sides[0], sides[1]);
    if (corner != null) return '${prefix}_aussenecke_$corner';
    return '${prefix}_kante_${sides[0]}';
  }
  // Drei Seiten ohne Gelände: die Kante liegt auf der Seite des Geländenachbarn.
  final own = same(0, -1) ? 'n' : same(1, 0) ? 'o' : same(0, 1) ? 's' : 'w';
  return '${prefix}_kante_$own';
}

String? _corner(String a, String b) {
  final set = {a, b};
  if (set.containsAll(['n', 'o'])) return 'no';
  if (set.containsAll(['s', 'o'])) return 'so';
  if (set.containsAll(['s', 'w'])) return 'sw';
  if (set.containsAll(['n', 'w'])) return 'nw';
  return null; // gegenüberliegende Seiten: keine Ecke
}

/// Name für einen Weg. Die Flags geben an, zu welchen Seiten der Weg weiterführt.
String pathName({required bool n, required bool e, required bool s, required bool w}) {
  final count = [n, e, s, w].where((b) => b).length;
  switch (count) {
    case 4:
      return 'weg_kreuzung';
    case 3:
      if (!n) return 'weg_abzweig_ohne_n';
      if (!e) return 'weg_abzweig_ohne_o';
      if (!s) return 'weg_abzweig_ohne_s';
      return 'weg_abzweig_ohne_w';
    case 2:
      if (n && s) return 'weg_gerade_ns';
      if (e && w) return 'weg_gerade_ow';
      if (n && e) return 'weg_kurve_no';
      if (e && s) return 'weg_kurve_os';
      if (s && w) return 'weg_kurve_sw';
      return 'weg_kurve_wn';
    case 1:
      if (n) return 'weg_ende_n';
      if (e) return 'weg_ende_o';
      if (s) return 'weg_ende_s';
      return 'weg_ende_w';
    default:
      return 'weg_gerade_ow';
  }
}
