import 'dart:math';

import '../data/game_data.dart';
import '../data/models.dart';

/// Das Team einer Forscherin: drei typische Tiere ihres Landes, immer dieselben.
/// Die Stufe steigt mit der Länderstufe, innerhalb des Teams um je eine Stufe.
List<Creature> arenaTeam(GameData data, Country land) {
  final pool = data.nativeAnimals(land.code).where((a) => a.rarity <= 2).toList()
    ..sort((a, b) => a.id.compareTo(b.id));
  if (pool.isEmpty) return [];
  final n = min(3, pool.length);
  final base = 5 + 5 * land.stufe;
  return [
    for (var k = 0; k < n; k++)
      Creature(species: pool[(k * pool.length) ~/ n], level: base + k),
  ];
}
