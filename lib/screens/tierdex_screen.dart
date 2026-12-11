import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../data/models.dart';
import '../game/player_state.dart';
import '../widgets/animal_sprite.dart';

/// Status eines Tieres in der Tierdex.
enum DexStatus { unknown, seen, caught }

DexStatus dexStatus(PlayerState player, String id) {
  if (player.caught.contains(id)) return DexStatus.caught;
  if (player.seen.contains(id)) return DexStatus.seen;
  return DexStatus.unknown;
}

const _silhouette = ColorFilter.mode(Color(0xFF202020), BlendMode.srcATop);

/// Tierdex nach Vorbild des Pokédex: jedes Tier mit Nummer und Status.
class TierdexScreen extends StatelessWidget {
  final GameData data;
  final PlayerState player;

  const TierdexScreen({super.key, required this.data, required this.player});

  @override
  Widget build(BuildContext context) {
    final total = data.animals.length;
    final caught = data.animals.where((a) => dexStatus(player, a.id) == DexStatus.caught).length;
    final seen = data.animals.where((a) => dexStatus(player, a.id) != DexStatus.unknown).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Tierdex')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Gefangen $caught · Begegnet $seen · Gesamt $total',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: total,
              itemBuilder: (context, i) {
                final a = data.animals[i];
                final status = dexStatus(player, a.id);
                return ListTile(
                  leading: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 40,
                        child: Text('${i + 1}'.padLeft(3, '0'), style: const TextStyle(color: Colors.black54)),
                      ),
                      _thumb(a, status, 40),
                    ],
                  ),
                  title: Text(status == DexStatus.unknown ? '???' : a.name),
                  subtitle: Text(_statusText(status)),
                  trailing: Icon(_statusIcon(status), color: _statusColor(status)),
                  onTap: status == DexStatus.unknown
                      ? () => _hint(context, a, data)
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => TierdexDetail(data: data, player: player, animal: a)),
                          ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Widget _thumb(Animal a, DexStatus status, double size) {
  switch (status) {
    case DexStatus.caught:
      return AnimalSprite(animal: a, size: size);
    case DexStatus.seen:
      return ColorFiltered(colorFilter: _silhouette, child: AnimalSprite(animal: a, size: size));
    case DexStatus.unknown:
      return SizedBox(width: size, height: size, child: const Icon(Icons.help_outline, color: Colors.grey));
  }
}

String _statusText(DexStatus status) {
  switch (status) {
    case DexStatus.caught:
      return 'Gefangen';
    case DexStatus.seen:
      return 'Begegnet – noch nicht gefangen';
    case DexStatus.unknown:
      return 'Noch nie gesehen';
  }
}

IconData _statusIcon(DexStatus status) {
  switch (status) {
    case DexStatus.caught:
      return Icons.check_circle;
    case DexStatus.seen:
      return Icons.visibility;
    case DexStatus.unknown:
      return Icons.radio_button_unchecked;
  }
}

Color _statusColor(DexStatus status) {
  switch (status) {
    case DexStatus.caught:
      return Colors.green;
    case DexStatus.seen:
      return Colors.orange;
    case DexStatus.unknown:
      return Colors.grey;
  }
}

/// Detailseite eines Tieres. Gesehene Tiere zeigen nur die Silhouette.
class TierdexDetail extends StatelessWidget {
  final GameData data;
  final PlayerState player;
  final Animal animal;

  const TierdexDetail({super.key, required this.data, required this.player, required this.animal});

  @override
  Widget build(BuildContext context) {
    final status = dexStatus(player, animal.id);
    final countries = animal.countries.map((c) => data.countryByCode(c)?.name ?? c).join(', ');
    final stars = List.generate(animal.rarity, (_) => '★').join();
    return Scaffold(
      appBar: AppBar(title: Text(status == DexStatus.caught ? animal.name : 'Tierdex')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(child: _thumb(animal, status, 160)),
          const SizedBox(height: 16),
          Center(
            child: Text(
              _statusText(status),
              style: TextStyle(color: _statusColor(status), fontWeight: FontWeight.bold),
            ),
          ),
          const Divider(height: 32),
          if (status == DexStatus.caught) ...[
            Text(animal.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Typ: ${animalTypeLabel(animal.type)}'),
            Text('Gattung: ${gattungLabels[animal.gattung] ?? animal.gattung}'),
            Text('Talent: ${talentLabels[animal.talent] ?? animal.talent} (Stufe ${animal.talentStufe})'),
            const SizedBox(height: 8),
            const Text('Attacken:', style: TextStyle(fontWeight: FontWeight.bold)),
            for (final e in animal.learnset)
              Text('Lv ${e.level}: ${data.attacks[e.attackId]?.name ?? e.attackId}'),
            Text('Seltenheit: $stars'),
            const SizedBox(height: 8),
            Text('KP ${animal.stats.hp} · Angriff ${animal.stats.atk} · Verteidigung ${animal.stats.def} · Tempo ${animal.stats.spd}'),
          ],
          if (status != DexStatus.unknown) ...[
            const SizedBox(height: 12),
            const Text('Heimisch in:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(countries),
          ],
        ],
      ),
    );
  }
}

/// Für ein noch nicht begegnetes Tier: nur der Hinweis, wo es zu finden ist.
void _hint(BuildContext context, Animal a, GameData data) {
  final orte = [for (final c in data.countries) if (a.countries.contains(c.code)) c.name];
  final text = a.lebensraum == 'hoehle'
      ? 'Dieses Tier lebt nur in Höhlen. Suche nach Höhleneingängen.'
      : orte.isEmpty
          ? 'Der Fundort ist noch unbekannt.'
          : 'Zu finden in: ${orte.join(', ')}';
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Noch nicht begegnet'),
      content: Text(text),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Schließen'))],
    ),
  );
}
