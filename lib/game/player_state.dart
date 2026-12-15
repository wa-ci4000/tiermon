import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/game_data.dart';
import '../data/models.dart';
import 'world.dart';

/// Anzahl der Spielerfiguren zur Auswahl (figur1 bis figur4 im Kartenpaket).
const int avatarCount = 4;

class PlayerState {
  String name;
  int avatar;
  int x;
  int y;
  int bait;
  int repellentSteps;
  int facingX;
  int facingY;
  final List<Creature> party;
  final List<Creature> box;
  int coins;
  int nets;
  int greatNets;
  final Set<String> caught;
  /// Tiere, denen der Spieler schon begegnet ist. Gefangene Tiere sind immer gesehen.
  final Set<String> seen;
  /// Länder, deren Ort schon zu Fuß erreicht wurde (für die Schnellreise).
  final Set<String> besucht;
  /// Gewonnene Forschungsabzeichen (Ländercodes).
  final Set<String> badges;
  /// Bereits erhaltene Geschenke (NPC-IDs).
  final Set<String> geschenkt;
  /// Zeitpunkt (ms) des letzten Sieges gegen einen Tierhalter, je Tierhalter-ID.
  final Map<String, int> tierhalterSieg;
  /// Land des zuletzt besuchten Tierarztes, dort startet man nach einer Niederlage.
  String? heilCode;
  /// Tür des Hauses, in dem Oma Ilse wohnt (Index), gesetzt in der Anfangsszene.
  int? zuhauseIdx;
  /// Die Angel: bekommt man als Geschenk in einem Wohnhaus.
  bool angel;
  /// Schrittzähler für den Laufwechsel der Figur (wird nicht gespeichert).
  int stepFrame = 0;

  PlayerState({
    required this.name,
    required this.avatar,
    this.bait = 0,
    this.repellentSteps = 0,
    required this.x,
    required this.y,
    required this.party,
    required this.box,
    required this.coins,
    required this.nets,
    required this.greatNets,
    required this.caught,
    this.facingX = 0,
    this.facingY = 1,
    Set<String>? seen,
    Set<String>? besucht,
    Set<String>? badges,
    Set<String>? geschenkt,
    Map<String, int>? tierhalterSieg,
    String? heilCode,
    int? zuhauseIdx,
    bool? angel,
  }) : seen = seen ?? <String>{},
       besucht = besucht ?? <String>{},
       badges = badges ?? <String>{},
       geschenkt = geschenkt ?? <String>{},
       tierhalterSieg = tierhalterSieg ?? <String, int>{},
       heilCode = heilCode,
       zuhauseIdx = zuhauseIdx,
       angel = angel ?? false;

  factory PlayerState.newGame(World world, {String name = 'Trainer', int avatar = 0}) =>
      PlayerState(
        name: name,
        avatar: avatar,
        x: world.startTown.entryX,
        y: world.startTown.entryY,
        party: [],
        box: [],
        coins: 40,
        nets: 10,
        greatNets: 2,
        caught: {},
        seen: {},
        besucht: {'DE'},
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'avatar': avatar,
        'bait': bait,
        'repellentSteps': repellentSteps,
        'x': x,
        'y': y,
        'party': party.map(_creatureToJson).toList(),
        'box': box.map(_creatureToJson).toList(),
        'coins': coins,
        'nets': nets,
        'greatNets': greatNets,
        'caught': caught.toList(),
        'seen': seen.toList(),
        'besucht': besucht.toList(),
      'badges': badges.toList(),
      'geschenkt': geschenkt.toList(),
      'tierhalterSieg': tierhalterSieg,
      'heilCode': heilCode,
      'zuhauseIdx': zuhauseIdx,
      'angel': angel,
      };

  factory PlayerState.fromJson(Map<String, dynamic> json, GameData data) {
    List<Creature> readList(String key) => (json[key] as List<dynamic>)
        .map((e) => _creatureFromJson(e as Map<String, dynamic>, data))
        .whereType<Creature>()
        .toList();

    return PlayerState(
      name: json['name'] as String? ?? 'Trainer',
      avatar: json['avatar'] as int? ?? 0,
      bait: json['bait'] as int? ?? 0,
      repellentSteps: json['repellentSteps'] as int? ?? 0,
      x: json['x'] as int,
      y: json['y'] as int,
      party: readList('party'),
      box: readList('box'),
      coins: json['coins'] as int,
      nets: json['nets'] as int,
      greatNets: json['greatNets'] as int,
      caught: Set<String>.from(json['caught'] as List<dynamic>),
      besucht: Set<String>.from(json['besucht'] as List<dynamic>? ?? const ['DE']),
      badges: Set<String>.from(json['badges'] as List<dynamic>? ?? const []),
      geschenkt: Set<String>.from(json['geschenkt'] as List<dynamic>? ?? const []),
      tierhalterSieg: Map<String, int>.from(json['tierhalterSieg'] as Map? ?? const {}),
      heilCode: json['heilCode'] as String?,
      zuhauseIdx: json['zuhauseIdx'] as int?,
      angel: json['angel'] as bool?,
      seen: {
        ...Set<String>.from(json['seen'] as List<dynamic>? ?? const []),
        ...Set<String>.from(json['caught'] as List<dynamic>),
      },
    );
  }
}

Map<String, dynamic> _creatureToJson(Creature c) => {
      'id': c.species.id,
      'level': c.level,
      'xp': c.xp,
      'hp': c.currentHp,
      'nickname': c.nickname,
      'renamed': c.renamed,
      'pp': c.pp,
      'gelernt': c.gelernt.toList(),
    };

Creature? _creatureFromJson(Map<String, dynamic> json, GameData data) {
  final species = data.animalById(json['id'] as String);
  if (species == null) return null;
  final creature = Creature(species: species, level: json['level'] as int, xp: json['xp'] as int);
  creature.currentHp = (json['hp'] as int).clamp(0, creature.maxHp).toInt();
  creature.nickname = json['nickname'] as String?;
  creature.renamed = json['renamed'] as bool? ?? false;
  creature.pp.addAll(Map<String, int>.from(json['pp'] as Map? ?? const {}));
  creature.gelernt.addAll(List<String>.from(json['gelernt'] as List<dynamic>? ?? const []));
  return creature;
}

/// Speichert den Spielstand lokal auf dem Gerät.
class SaveStore {
  static const _key = 'tiermon_save_v1';

  static Future<PlayerState?> load(GameData data) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      return PlayerState.fromJson(jsonDecode(raw) as Map<String, dynamic>, data);
    } catch (_) {
      return null;
    }
  }

  static Future<bool> hasSave() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_key);
  }

  static Future<void> save(PlayerState player) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(player.toJson()));
  }
}
