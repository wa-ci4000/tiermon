import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/game_data.dart';
import '../data/models.dart';
import 'world.dart';

/// Auswahl der Figuren beim Start. Der Index wird im Spielstand gespeichert.
const List<String> avatarEmojis = ['🧑', '👧', '👩', '👨'];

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
  });

  factory PlayerState.newGame(World world, Animal starter, {String name = 'Trainer', int avatar = 0}) =>
      PlayerState(
        name: name,
        avatar: avatar,
        x: world.startTown.entryX,
        y: world.startTown.entryY,
        party: [Creature(species: starter, level: 5)],
        box: [],
        coins: 100,
        nets: 10,
        greatNets: 2,
        caught: {starter.id},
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
    );
  }
}

Map<String, dynamic> _creatureToJson(Creature c) => {
      'id': c.species.id,
      'level': c.level,
      'xp': c.xp,
      'hp': c.currentHp,
    };

Creature? _creatureFromJson(Map<String, dynamic> json, GameData data) {
  final species = data.animalById(json['id'] as String);
  if (species == null) return null;
  final creature = Creature(species: species, level: json['level'] as int, xp: json['xp'] as int);
  creature.currentHp = (json['hp'] as int).clamp(0, creature.maxHp).toInt();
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

  static Future<void> save(PlayerState player) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(player.toJson()));
  }
}
