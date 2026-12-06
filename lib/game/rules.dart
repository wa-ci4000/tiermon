import 'dart:math';

import '../data/models.dart';

/// Chance, mit der auf Gras pro Schritt eine Begegnung stattfindet.
const double tallGrassEncounterChance = 0.12;

const Map<AnimalType, AnimalType> _strongAgainst = {
  AnimalType.wasser: AnimalType.land,
  AnimalType.land: AnimalType.luft,
  AnimalType.luft: AnimalType.wasser,
};

double typeMultiplier(AnimalType attacker, AnimalType defender) {
  if (attacker == defender) return 1.0;
  if (_strongAgainst[attacker] == defender) return 1.5;
  if (_strongAgainst[defender] == attacker) return 0.67;
  return 1.0;
}

/// Seltene Tiere erscheinen seltener.
int rarityWeight(int rarity) {
  switch (rarity) {
    case 1:
      return 60;
    case 2:
      return 30;
    default:
      return 10;
  }
}

/// Wählt zufällig ein Tier aus der Liste der heimischen Tiere. Gibt null zurück, wenn keine da sind.
Animal? pickWildAnimal({required List<Animal> pool, required Random rng}) {
  if (pool.isEmpty) return null;
  final total = pool.fold<int>(0, (sum, a) => sum + rarityWeight(a.rarity));
  var roll = rng.nextInt(total);
  for (final animal in pool) {
    roll -= rarityWeight(animal.rarity);
    if (roll < 0) return animal;
  }
  return pool.last;
}

int computeDamage({required Creature attacker, required Creature defender, required Random rng}) {
  final base = ((2 * attacker.level / 5 + 2) * 40 * attacker.attack / max(1, defender.defense)) / 50 + 2;
  final random = 0.85 + rng.nextDouble() * 0.15;
  final multiplier = typeMultiplier(attacker.species.type, defender.species.type);
  return max(1, (base * multiplier * random).floor());
}

double catchChance({
  required int rarity,
  required int currentHp,
  required int maxHp,
  required double netFactor,
}) {
  final double rarityBase;
  switch (rarity) {
    case 1:
      rarityBase = 0.75;
      break;
    case 2:
      rarityBase = 0.45;
      break;
    default:
      rarityBase = 0.25;
  }
  final hpFactor = 1.6 - 1.2 * (currentHp / max(1, maxHp));
  return (rarityBase * hpFactor * netFactor).clamp(0.05, 0.95).toDouble();
}

double fleeChance({required int playerSpeed, required int wildSpeed}) =>
    (0.25 + 0.5 * playerSpeed / max(1, wildSpeed)).clamp(0.1, 0.95).toDouble();
