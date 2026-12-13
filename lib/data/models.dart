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

/// Gattung bestimmt Stärken und Schwächen im Kampf (siehe rules.dart).
const Map<String, String> gattungLabels = {
  'saeugetier': 'Säugetier',
  'vogel': 'Vogel',
  'insekt': 'Insekt',
  'reptil': 'Reptil/Amphibie',
  'wassertier': 'Wassertier',
};

/// Talent: ein besonderer Stern, der dem Tier einen Vorteil gibt.
const Map<String, String> talentLabels = {
  'angriff': 'Angriffskraft',
  'verteidigung': 'Verteidigung',
  'tempo': 'Geschwindigkeit',
  'glueck': 'Glück (kritische Treffer)',
};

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

/// Eine Attacke aus assets/data/attacken.json.
class Attack {
  final String id;
  final String name;
  final String gattung;
  final int power;
  final int accuracy;
  final String effect;
  final int effectValue;
  final String anim;
  final String beschreibung;

  /// Anzahl der Einsätze vor der nächsten Heilung. Starke Attacken haben weniger.
  int get maxPp => power == 0 ? 20 : power <= 40 ? 25 : power <= 70 ? 15 : 10;

  const Attack({
    required this.id,
    required this.name,
    required this.gattung,
    required this.power,
    required this.accuracy,
    required this.effect,
    required this.effectValue,
    required this.anim,
    required this.beschreibung,
  });

  bool get isStatus => power == 0;

  factory Attack.fromJson(Map<String, dynamic> json) => Attack(
        id: json['id'] as String,
        name: json['name'] as String,
        gattung: json['gattung'] as String,
        power: json['power'] as int,
        accuracy: json['accuracy'] as int,
        effect: json['effect'] as String,
        effectValue: json['effectValue'] as int,
        anim: json['anim'] as String,
        beschreibung: json['beschreibung'] as String? ?? '',
      );
}

/// Eine Attacke, die ein Tier ab einer bestimmten Stufe lernt.
class LearnEntry {
  final String attackId;
  final int level;

  const LearnEntry(this.attackId, this.level);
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
  final String gattung;
  final String talent;
  final int talentStufe;
  final List<LearnEntry> learnset;
  /// 'hoehle' für Höhlentiere, sonst 'allgemein'. Höhlentiere erscheinen nur in Höhlen.
  final String lebensraum;

  const Animal({
    required this.id,
    required this.name,
    required this.emoji,
    required this.type,
    required this.rarity,
    required this.stats,
    required this.countries,
    required this.gattung,
    required this.talent,
    required this.talentStufe,
    required this.learnset,
    this.lebensraum = 'allgemein',
  });

  factory Animal.fromJson(Map<String, dynamic> json) => Animal(
        id: json['id'] as String,
        name: json['name'] as String,
        emoji: json['emoji'] as String,
        type: animalTypeFromString(json['type'] as String),
        rarity: json['rarity'] as int,
        stats: BaseStats.fromJson(json['stats'] as Map<String, dynamic>),
        countries: List<String>.from(json['countries'] as List<dynamic>),
        gattung: json['gattung'] as String? ?? 'saeugetier',
        talent: json['talent'] as String? ?? 'glueck',
        talentStufe: json['talentStufe'] as int? ?? 1,
        lebensraum: json['lebensraum'] as String? ?? 'allgemein',
        learnset: [
          for (final l in (json['learnset'] as List<dynamic>? ?? const []))
            LearnEntry((l as Map<String, dynamic>)['id'] as String, l['level'] as int),
        ],
      );
}

class Country {
  final String code;
  final String name;
  final double lat;
  final double lon;
  final bool isStart;
  /// Länderstufe 0 bis 4: bestimmt die Stärke der wilden Tiere.
  final int stufe;

  const Country({
    required this.code,
    required this.name,
    required this.lat,
    required this.lon,
    this.isStart = false,
    this.stufe = 0,
  });

  factory Country.fromJson(Map<String, dynamic> json) => Country(
        code: json['code'] as String,
        name: json['name'] as String,
        lat: (json['lat'] as num).toDouble(),
        lon: (json['lon'] as num).toDouble(),
        isStart: json['start'] as bool? ?? false,
        stufe: json['stufe'] as int? ?? 0,
      );
}

/// Ein Tier im Besitz des Spielers.
class Creature {
  final Animal species;
  int level;
  int xp;
  int currentHp = 0;

  /// Kampfstufen (-3 bis +3). Gelten nur während eines Kampfes.
  int atkStage = 0;
  int defStage = 0;
  int spdStage = 0;

  /// Spitzname. Nur einmal beim Fangen vergeben (renamed).
  String? nickname;
  bool renamed = false;

  String get displayName => nickname ?? species.name;

  /// Zusätzlich gelernte Attacken (von Lehrern außerhalb der Entwicklung).
  final Set<String> gelernt = {};

  /// Verbleibende Einsätze je Attacke-ID. Fehlt ein Eintrag, ist die Attacke voll.
  final Map<String, int> pp = {};
  int ppOf(Attack a) => pp[a.id] ?? a.maxPp;
  void usePp(Attack a) => pp[a.id] = ppOf(a) - 1;

  Creature({required this.species, required this.level, this.xp = 0}) {
    currentHp = maxHp;
  }

  /// Entwicklungsstufe nach Level: Jungtier, ausgewachsen, Senior.
  String get stageName => level < 10 ? 'Jungtier' : (level < 20 ? 'Ausgewachsen' : 'Senior');
  double get stageFactor => level < 10 ? 0.85 : (level < 20 ? 1.0 : 1.1);
  /// Größe des Sprites im Kampf.
  double get stageScale => level < 10 ? 0.8 : 1.0;
  int _stufe(int wert) => (wert * stageFactor).round();

  int get maxHp => _stufe(species.stats.hp * level ~/ 25 + level + 10);
  int get attack => _stufe(species.stats.atk * level ~/ 50 + 5);
  int get defense => _stufe(species.stats.def * level ~/ 50 + 5);
  int get speed => _stufe(species.stats.spd * level ~/ 50 + 5);
  bool get fainted => currentHp <= 0;
  int get xpForNextLevel => xpForLevel(level);

  /// Stärke des Talents: 0.1 pro Stufe, z. B. Angriff +20 % bei Stufe 2.
  double get talentBonus => 1 + 0.1 * species.talentStufe;

  /// Bis zu vier zuletzt gelernte Attacken bis zum aktuellen Level.
  List<Attack> moves(Map<String, Attack> byId) {
    final known = species.learnset.where((e) => e.level <= level).toList();
    final last = known.length > 4 ? known.sublist(known.length - 4) : known;
    final liste = [
      for (final e in last)
        if (byId[e.attackId] != null) byId[e.attackId]!,
      for (final id in gelernt)
        if (byId[id] != null) byId[id]!,
    ];
    return liste.length > 4 ? liste.sublist(liste.length - 4) : liste;
  }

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

  void resetStages() {
    atkStage = 0;
    defStage = 0;
    spdStage = 0;
  }

  void heal() {
    currentHp = maxHp;
    pp.clear();
  }

  Map<String, dynamic> toJson() => {
        'id': species.id,
        'level': level,
        'xp': xp,
        'hp': currentHp,
      };
}

/// Erfahrung bis zum nächsten Level. Am Anfang schnell, damit man nach ein bis zwei Kämpfen aufsteigt.
int xpForLevel(int level) => 10 + 2 * level * level;

/// Erfahrung für einen besiegten Gegner.
int xpGainFor(int wildLevel, int rarity) => max(1, wildLevel * rarity * 10);
