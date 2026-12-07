import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../data/models.dart';
import '../game/player_state.dart';
import '../widgets/animal_sprite.dart';

class TeamScreen extends StatelessWidget {
  final PlayerState player;

  const TeamScreen({super.key, required this.player});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Team (${player.party.length}/6)')),
      body: ListView(
        children: [
          for (final c in player.party)
            ListTile(
              leading: AnimalSprite(animal: c.species, size: 48),
              title: Text('${c.species.name} · Lv ${c.level}'),
              subtitle: Text('KP ${c.currentHp}/${c.maxHp} · EP ${c.xp}/${c.xpForNextLevel}'),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.inventory_2_outlined),
            title: Text('Box: ${player.box.length} Tiere'),
          ),
        ],
      ),
    );
  }
}

class PokedexScreen extends StatelessWidget {
  final GameData data;
  final PlayerState player;

  const PokedexScreen({super.key, required this.data, required this.player});

  String _countryNames(Animal a) =>
      a.countries.map((code) => data.countryByCode(code)?.name ?? code).join(', ');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Tierdex (${player.caught.length}/${data.animals.length})')),
      body: ListView(
        children: [
          for (final a in data.animals)
            player.caught.contains(a.id)
                ? ListTile(
                    leading: AnimalSprite(animal: a, size: 40),
                    title: Text(a.name),
                    subtitle: Text('Heimisch in: ${_countryNames(a)}'),
                    isThreeLine: false,
                  )
                : const ListTile(
                    leading: Text('❔', style: TextStyle(fontSize: 26)),
                    title: Text('???'),
                    subtitle: Text('Noch nicht gefangen'),
                  ),
        ],
      ),
    );
  }
}
