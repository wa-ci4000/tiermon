import 'dart:math';

import '../data/models.dart';

/// Chance, mit der auf Gras pro Schritt eine Begegnung stattfindet.
const double tallGrassEncounterChance = 0.12;

/// Die Gattungen bilden einen Fünferkreis. Jede ist gegen die zwei folgenden stark
/// und gegen die zwei vorhergehenden schwach.
const List<String> gattungReihe = ['saeugetier', 'vogel', 'insekt', 'reptil', 'wassertier'];

/// Wirkung einer Gattung auf eine andere: 1,5 stark, 0,67 schwach, sonst 1.
double gattungMultiplier(String angreifer, String ziel) {
  final a = gattungReihe.indexOf(angreifer);
  final z = gattungReihe.indexOf(ziel);
  if (a < 0 || z < 0 || a == z) return 1.0;
  final d = (z - a + 5) % 5;
  return (d == 1 || d == 2) ? 1.5 : 0.67;
}

/// Kurzer Hinweis zur Wirkung, leer bei normalem Treffer.
String effektivitaetText(double multiplier) {
  if (multiplier > 1.2) return 'Sehr effektiv!';
  if (multiplier < 0.8) return 'Nicht sehr effektiv.';
  return '';
}

/// Kampfstufen: -3 bis +3, wie in Tierspielen üblich.
double stageMultiplier(int stage) {
  final s = stage.clamp(-3, 3).toInt();
  return s >= 0 ? (2 + s) / 2 : 2 / (2 - s);
}

/// Mindest-Level des stärksten Tieres, um in ein Land mit dieser Stufe zu kommen.
const List<int> _mindestLevel = [1, 7, 13, 19, 25];

int requiredLead(int stufe) => _mindestLevel[stufe.clamp(0, 4).toInt()];

/// Level eines wilden Tieres. Es bleibt unter dem führenden Tier, damit man trainieren kann.
/// Mit der Länderstufe steigt das Niveau, sodass man in späteren Ländern nachtrainieren muss.
int wildLevel({required int stufe, required int leadLevel, required Random rng}) {
  final base = 3 + stufe * 4;
  final level = base + rng.nextInt(3) - 1;
  return max(2, min(level, leadLevel - 1));
}

/// Seltene Tiere erscheinen seltener.
int rarityWeight(int rarity) {
  switch (rarity) {
    case 1:
      return 60;
    case 2:
      return 25;
    default:
      return 6;
  }
}

/// Wählt zufällig ein Tier aus der Liste der heimischen Tiere. Gibt null zurück, wenn keine da sind.
/// Tiere, die nur nachts (18 bis 7 Uhr) erscheinen.
const Set<String> nachtaktiv = {
  'uhu', 'igel', 'dachs', 'wildkatze', 'grosses_mausohr', 'zwergfledermaus', 'braunes_langohr', 'grosse_hufeisennase',
};

/// Nachtzeit: 18 bis 7 Uhr.
bool istNacht(DateTime t) => t.hour >= 18 || t.hour < 7;

Animal? pickWildAnimal({required List<Animal> pool, required Random rng, bool nacht = true}) {
  if (!nacht) pool = pool.where((a) => !nachtaktiv.contains(a.id)).toList();
  if (pool.isEmpty) return null;
  final total = pool.fold<int>(0, (sum, a) => sum + rarityWeight(a.rarity));
  var roll = rng.nextInt(total);
  for (final animal in pool) {
    roll -= rarityWeight(animal.rarity);
    if (roll < 0) return animal;
  }
  return pool.last;
}

/// Ergebnis eines Angriffs mit Schaden.
class DamageResult {
  final bool hit;
  final int damage;
  final bool crit;
  final double effectiveness;

  const DamageResult({
    required this.hit,
    required this.damage,
    required this.crit,
    required this.effectiveness,
  });
}

/// Schaden einer Attacke. Gattung, Kampfstufen, Talent und Glück fließen ein.
DamageResult computeDamage({
  required Creature attacker,
  required Creature defender,
  required Attack move,
  required Random rng,
}) {
  if (rng.nextInt(100) >= move.accuracy) {
    return const DamageResult(hit: false, damage: 0, crit: false, effectiveness: 1);
  }
  final atk = attacker.attack *
      stageMultiplier(attacker.atkStage) *
      (attacker.species.talent == 'angriff' ? attacker.talentBonus : 1);
  final def = defender.defense *
      stageMultiplier(defender.defStage) *
      (defender.species.talent == 'verteidigung' ? defender.talentBonus : 1);
  final base = ((2 * attacker.level / 5 + 2) * move.power * atk / max(1.0, def)) / 50 + 2;
  final eff = gattungMultiplier(move.gattung, defender.species.gattung);
  final critChance = 0.06 +
      (attacker.species.talent == 'glueck' ? 0.04 * attacker.species.talentStufe : 0.0);
  final crit = rng.nextDouble() < critChance;
  final random = 0.85 + rng.nextDouble() * 0.15;
  final damage = max(1, (base * eff * (crit ? 1.5 : 1.0) * random).floor());
  return DamageResult(hit: true, damage: damage, crit: crit, effectiveness: eff);
}

/// Schneller Tiere greifen zuerst an. Tempo-Talent und Tempostufen zählen mit.
double effectiveSpeed(Creature c) {
  final talent = c.species.talent == 'tempo' ? c.talentBonus : 1.0;
  return c.speed * stageMultiplier(c.spdStage) * talent;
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

double fleeChance({required double playerSpeed, required double wildSpeed}) =>
    (0.25 + 0.5 * playerSpeed / max(1.0, wildSpeed)).clamp(0.1, 0.95).toDouble();
