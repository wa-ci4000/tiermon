import 'dart:math';

enum AnimalType { land, wasser, luft }

AnimalType animalTypeFromString(String value) =>
    AnimalType.values.firstWhere((t) => t.name == value, orElse: () => AnimalType.land);

String animalTypeLabel(AnimalType type) {
  switch (type) {
    case AnimalType.land:
      return 'Land';
    case AnimalType.wasser:
      return 'Wasser';
    case AnimalType.luft:
      return 'Luft';
  }
}

class BaseStats {
  final int hp;
  final int atk;
  final int def;
  final int spd;

  const BaseStats({required this.hp, required this.atk, required this.def, required this.spd});

  factory BaseStats.fromJson(Map<String, dynamic> json) => BaseStats(
        hp: json['hp'] as int,
        atk: json['atk'] as int,
        def: json['def'] as int,
        spd: json['spd'] as int,
      );
}

/// Ein echtes Tier. [countries] enthält nur die Ländercodes, in denen es heimisch ist.
class Animal {
  final String id;
  final String name;
  final String emoji;
  final AnimalType type;
  final int rarity;
  final BaseStats stats;
  final List<String> countries;

  const Animal({
    required this.id,
    required this.name,
    required this.emoji,
    required this.type,
    required this.rarity,
    required this.stats,
    required this.countries,
  });

  factory Animal.fromJson(Map<String, dynamic> json) => Animal(
        id: json['id'] as String,
        name: json['name'] as String,
        emoji: json['emoji'] as String,
        type: animalTypeFromString(json['type'] as String),
        rarity: json['rarity'] as int,
        stats: BaseStats.fromJson(json['stats'] as Map<String, dynamic>),
        countries: List<String>.from(json['countries'] as List<dynamic>),
      );
}

class Country {
  final String code;
  final String name;
  final double lat;
  final double lon;
  final bool isStart;

  const Country({
    required this.code,
    required this.name,
    required this.lat,
    required this.lon,
    this.isStart = false,
  });

  factory Country.fromJson(Map<String, dynamic> json) => Country(
        code: json['code'] as String,
        name: json['name'] as String,
        lat: (json['lat'] as num).toDouble(),
        lon: (json['lon'] as num).toDouble(),
        isStart: json['start'] as bool? ?? false,
      );
}

/// Ein Tier im Besitz des Spielers.
class Creature {
  final Animal species;
  int level;
  int xp;
  int currentHp = 0;

  Creature({required this.species, required this.level, this.xp = 0}) {
    currentHp = maxHp;
  }

  int get maxHp => species.stats.hp * level ~/ 25 + level + 10;
  int get attack => species.stats.atk * level ~/ 50 + 5;
  int get defense => species.stats.def * level ~/ 50 + 5;
  int get speed => species.stats.spd * level ~/ 50 + 5;
  bool get fainted => currentHp <= 0;
  int get xpForNextLevel => level * level * level;

  /// Gibt true zurück, wenn das Tier dabei mindestens eine Stufe aufgestiegen ist.
  bool gainXp(int amount) {
    xp += amount;
    final oldMax = maxHp;
    var leveled = false;
    while (level < 100 && xp >= xpForNextLevel) {
      xp -= xpForNextLevel;
      level++;
      leveled = true;
    }
    if (leveled) {
      currentHp = min(currentHp + (maxHp - oldMax), maxHp);
    }
    return leveled;
  }

  void heal() => currentHp = maxHp;
}
