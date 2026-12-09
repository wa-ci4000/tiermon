import 'dart:math';

import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../audio/audio.dart';
import '../data/models.dart';
import '../data/texte.dart';
import '../render/transitions.dart';
import '../game/city.dart';
import '../game/player_state.dart';
import '../game/rules.dart';
import '../game/world.dart';
import '../widgets/dpad.dart';
import 'battle_screen.dart';
import 'character_screen.dart';
import 'tierdex_screen.dart';
import 'city_screen.dart';
import 'menu_screens.dart';
import 'world_painter.dart';

/// Welche Länder eine Stadtkarte haben. Der Eingang liegt am Startfeld der Stadt im Overworld.
const Map<String, String> cityForCountry = {
  'DE': 'berlin',
  'AT': 'lindenau',
  'CH': 'felsbrueck',
  'NL': 'hafenwiek',
};

class OverworldScreen extends StatefulWidget {
  final GameData data;

  /// startNew: Spielstand ignorieren und mit der Figurenwahl beginnen.
  final bool startNew;

  const OverworldScreen({super.key, required this.data, this.startNew = false});

  @override
  State<OverworldScreen> createState() => _OverworldScreenState();
}

class _OverworldScreenState extends State<OverworldScreen> {
  final _rng = Random();
  late final World _world;
  PlayerState? _player;
  bool _busy = false;
  int _lastRegion = -1;
  final Map<String, CityMap> _cities = {};

  @override
  void initState() {
    super.initState();
    _world = World.generate(widget.data.countries);
    _init();
  }

  Future<void> _init() async {
    for (final entry in cityForCountry.entries) {
      _cities[entry.key] = await CityMap.load(entry.value);
    }
    final saved = widget.startNew ? null : await SaveStore.load(widget.data);
    if (!mounted) return;
    if (saved != null) {
      if (!_world.inBounds(saved.x, saved.y) || !World.isWalkable(_world.tileAt(saved.x, saved.y))) {
        saved.x = _world.startTown.entryX;
        saved.y = _world.startTown.entryY;
      }
      setState(() => _player = saved);
      _lastRegion = _world.regionAt(saved.x, saved.y).index;
      return;
    }
    final choice = await Navigator.of(context).push<CharacterChoice>(
      MaterialPageRoute(builder: (_) => const CharacterScreen(), fullscreenDialog: true),
    );
    if (!mounted) return;
    final starter = await _chooseStarter();
    if (!mounted || starter == null) return;
    final player = PlayerState.newGame(
      _world,
      starter,
      name: choice?.name ?? 'Trainer',
      avatar: choice?.avatar ?? 0,
    );
    setState(() => _player = player);
    _lastRegion = _world.startTown.index;
    await SaveStore.save(player);
  }

  Future<Animal?> _chooseStarter() {
    const ids = ['igel', 'rotfuchs', 'eichhoernchen'];
    final options = ids.map(widget.data.animalById).whereType<Animal>().toList();
    return showDialog<Animal>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Willkommen bei Tiermon!'),
        content: const Text('Du startest in Deutschland. Wähle dein erstes Tier:'),
        actions: [
          for (final a in options)
            TextButton(
              onPressed: () => Navigator.pop(ctx, a),
              child: Text('${a.emoji} ${a.name}'),
            ),
        ],
      ),
    );
  }

  void _showSnack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
    );
  }

  /// Ein Schritt. Gibt true zurück, wenn der Schritt gelungen ist und das Halten weiterlaufen darf.
  bool _move(int dx, int dy) {
    final player = _player;
    if (player == null || _busy) return false;
    setState(() {
      player.facingX = dx;
      player.facingY = dy;
    });

    final nx = player.x + dx;
    final ny = player.y + dy;
    if (!_world.inBounds(nx, ny)) return false;

    final door = _world.doorAt(nx, ny);
    if (door != null) {
      _enterBuilding(door);
      return false;
    }

    final tile = _world.tileAt(nx, ny);
    if (!World.isWalkable(tile)) return false;

    setState(() {
      player.x = nx;
      player.y = ny;
      player.stepFrame = 1 - player.stepFrame;
      if (player.repellentSteps > 0) player.repellentSteps--;
    });

    Audio.instance.sfx('schritt');
    final region = _world.regionAt(nx, ny);
    if (region.index != _lastRegion) {
      _lastRegion = region.index;
      _showSnack('Willkommen in ${region.country.name}!');
    }

    if (tile == Tile.cave) {
      _enterCave();
      return false;
    }
    if (tile == Tile.tall && player.repellentSteps == 0 && _rng.nextDouble() < tallGrassEncounterChance) {
      _wildEncounter(region.country.code, fishing: false);
      return false;
    }
    return true;
  }

  Future<void> _onActionPressed() async {
    final player = _player;
    if (player == null || _busy) return;
    final fx = player.x + player.facingX;
    final fy = player.y + player.facingY;
    if (_world.inBounds(fx, fy) && (_world.tileAt(fx, fy) == Tile.water || _world.tileAt(fx, fy) == Tile.sea)) {
      await _wildEncounter(_world.regionAt(fx, fy).country.code, fishing: true);
      return;
    }
    final town = _world.regionAt(player.x, player.y);
    final city = _cities[town.country.code];
    if (city != null && player.x == town.entryX && player.y == town.entryY) {
      await _openCity(city, player);
      return;
    }
    _showSnack('Hier gibt es nichts zu tun.');
  }

  /// Betritt eine Höhle. Die Höhle ist ein Innenraum mit Ausgang zurück in die Wildnis.
  Future<void> _enterCave() async {
    final player = _player;
    if (player == null) return;
    _busy = true;
    final cave = await CityMap.load('hoehle', folder: 'interiors');
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CityScreen(city: cave, player: player)),
    );
    Audio.instance.setScene('karte');
    if (!mounted) return;
    _busy = false;
    await SaveStore.save(player);
    setState(() {});
  }

  Future<void> _openCity(CityMap city, PlayerState player) async {
    _busy = true;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CityScreen(city: city, player: player)),
    );
    Audio.instance.setScene('karte');
    if (!mounted) return;
    _busy = false;
    await SaveStore.save(player);
    setState(() {});
  }

  Future<void> _enterBuilding(DoorKind kind) async {
    final player = _player;
    if (player == null) return;
    if (kind == DoorKind.clinic) {
      setState(() {
        for (final c in [...player.party, ...player.box]) {
          c.heal();
        }
      });
      _showSnack('Deine Tiere sind wieder fit!');
    } else {
      await _openShop(player);
    }
    await SaveStore.save(player);
  }

  Future<void> _openShop(PlayerState player) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Fangladen'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Münzen: ${player.coins}'),
              Text('Netze: ${player.nets} · Großnetze: ${player.greatNets}'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: player.coins >= 10
                    ? () {
                        setState(() {
                          player.coins -= 10;
                          player.nets += 5;
                        });
                        setDialog(() {});
                      }
                    : null,
                child: const Text('5 Netze – 10 Münzen'),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: player.coins >= 30
                    ? () {
                        setState(() {
                          player.coins -= 30;
                          player.greatNets += 3;
                        });
                        setDialog(() {});
                      }
                    : null,
                child: const Text('3 Großnetze – 30 Münzen'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Schließen')),
          ],
        ),
      ),
    );
  }

  /// Begegnung: nur Tiere, die im jeweiligen Land heimisch sind.
  Future<void> _wildEncounter(String countryCode, {required bool fishing}) async {
    final player = _player;
    if (player == null) return;

    final pool = widget.data.nativeAnimals(countryCode).where((a) {
      return fishing ? a.type == AnimalType.wasser : a.type != AnimalType.wasser;
    }).toList();

    final species = pickWildAnimal(pool: pool, rng: _rng);
    if (species == null) {
      _showSnack(fishing
          ? 'Hier gibt es keine heimischen Wassertiere.'
          : 'Hier gibt es keine heimischen Tiere.');
      return;
    }

    final healthy = player.party.where((c) => !c.fainted).toList();
    if (healthy.isEmpty) {
      _showSnack('Alle Tiere sind erschöpft! Bring sie zur Tierklinik.');
      return;
    }

    final level = (healthy.first.level + _rng.nextInt(5) - 2).clamp(2, 60).toInt();
    await _startBattle(Creature(species: species, level: level));
  }

  Future<void> _startBattle(Creature wild) async {
    final player = _player;
    if (player == null) return;
    _busy = true;
    final outcome = await battleTransition<BattleOutcome>(
      context,
      () => BattleScreen(player: player, wild: wild, rng: _rng),
    );
    if (!mounted) return;
    _busy = false;
    Audio.instance.setScene('karte');

    if (outcome == BattleOutcome.lost) {
      final start = _world.startTown;
      setState(() {
        for (final c in [...player.party, ...player.box]) {
          c.heal();
        }
        player.x = start.entryX;
        player.y = start.entryY;
      });
      _lastRegion = start.index;
      _showSnack('Alle Tiere wurden in ${start.country.name} versorgt.');
    } else {
      setState(() {});
    }
    await SaveStore.save(player);
  }

  void _showGoal() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(Texte.hauptzielTitel()),
        content: Text(Texte.hauptzielText()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Schließen')),
        ],
      ),
    );
  }

  void _openMenu() {
    final player = _player;
    if (player == null) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.pets),
              title: const Text('Team'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => TeamScreen(player: player)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.menu_book),
              title: const Text('Tierdex'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => TierdexScreen(data: widget.data, player: player)),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.flag),
              title: const Text('Hauptziel'),
              onTap: () {
                Navigator.pop(ctx);
                _showGoal();
              },
            ),
            ListTile(
              leading: const Icon(Icons.save),
              title: const Text('Speichern'),
              onTap: () async {
                Navigator.pop(ctx);
                await SaveStore.save(player);
                _showSnack('Gespeichert.');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    if (player == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final regionName = _world.regionAt(player.x, player.y).country.name;

    return Scaffold(
      backgroundColor: const Color(0xFF1B3B1F),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: WorldPainter(world: _world, player: player)),
            ),
            Positioned(
              top: 8,
              left: 8,
              right: 72,
              child: _Hud(
                text: '${player.name} · 📍 $regionName\n'
                    '💰 ${player.coins}   🥅 ${player.nets} / ${player.greatNets}   🪱 ${player.bait}'
                    '${player.repellentSteps > 0 ? '   🧴 ${player.repellentSteps}' : ''}',
              ),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton.filledTonal(onPressed: _openMenu, icon: const Icon(Icons.menu)),
            ),
            Positioned(left: 12, bottom: 12, child: DPad(onMove: _move)),
            Positioned(
              right: 20,
              bottom: 28,
              child: FilledButton(
                onPressed: _onActionPressed,
                style: FilledButton.styleFrom(minimumSize: const Size(72, 72), shape: const CircleBorder()),
                child: const Text('A', style: TextStyle(fontSize: 22)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  final String text;

  const _Hud({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      ),
    );
  }
}
