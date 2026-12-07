import 'dart:math';

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../game/player_state.dart';
import '../game/rules.dart';
import '../widgets/animal_sprite.dart';

enum BattleOutcome { won, caught, fled, lost }

/// Rundenbasierter Kampf gegen ein wildes Tier. Der Spielstand wird direkt verändert.
class BattleScreen extends StatefulWidget {
  final PlayerState player;
  final Creature wild;
  final Random rng;

  const BattleScreen({super.key, required this.player, required this.wild, required this.rng});

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen> {
  late Creature _active;
  final List<String> _log = [];
  BattleOutcome? _outcome;
  bool _baitActive = false;

  Creature get _wild => widget.wild;

  bool get _over => _outcome != null;

  @override
  void initState() {
    super.initState();
    _active = widget.player.party.firstWhere((c) => !c.fainted);
    _add('Ein wildes ${_wild.species.name} (Lv ${_wild.level}) erscheint!');
  }

  void _add(String line) => _log.add(line);

  void _playerStrike() {
    final dmg = computeDamage(attacker: _active, defender: _wild, rng: widget.rng);
    _wild.currentHp = max(0, _wild.currentHp - dmg);
    _add('${_active.species.name} verursacht $dmg Schaden.');
  }

  void _wildStrike() {
    final dmg = computeDamage(attacker: _wild, defender: _active, rng: widget.rng);
    _active.currentHp = max(0, _active.currentHp - dmg);
    _add('${_wild.species.name} verursacht $dmg Schaden.');
  }

  /// Prüft nach jeder Aktion, ob gewonnen, gewechselt oder verloren wurde.
  void _afterTurn() {
    if (_wild.fainted) {
      _win();
      return;
    }
    if (_active.fainted) {
      _add('${_active.species.name} ist erschöpft!');
      final next = widget.player.party.where((c) => !c.fainted).toList();
      if (next.isEmpty) {
        _outcome = BattleOutcome.lost;
        _add('Alle Tiere sind erschöpft ...');
        return;
      }
      _active = next.first;
      _add('Los, ${_active.species.name}!');
    }
  }

  void _win() {
    _outcome = BattleOutcome.won;
    final xpGain = max(1, _wild.level * _wild.species.rarity * 6);
    final coins = max(1, _wild.level * _wild.species.rarity);
    final leveled = _active.gainXp(xpGain);
    widget.player.coins += coins;
    _add('Gewonnen! +$xpGain EP, +$coins Münzen.');
    if (leveled) _add('${_active.species.name} steigt auf Level ${_active.level}!');
  }

  void _attack() {
    if (_over) return;
    setState(() {
      if (_active.speed >= _wild.speed) {
        _playerStrike();
        if (!_wild.fainted) _wildStrike();
      } else {
        _wildStrike();
        if (!_active.fainted) _playerStrike();
      }
      _afterTurn();
    });
  }

  void _throwNet({required bool great}) {
    if (_over) return;
    final stock = great ? widget.player.greatNets : widget.player.nets;
    if (stock <= 0) {
      setState(() => _add(great ? 'Keine Großnetze mehr!' : 'Keine Netze mehr!'));
      return;
    }
    setState(() {
      if (great) {
        widget.player.greatNets--;
      } else {
        widget.player.nets--;
      }
      final chance = catchChance(
        rarity: _wild.species.rarity,
        currentHp: _wild.currentHp,
        maxHp: _wild.maxHp,
        netFactor: (great ? 1.6 : 1.0) * (_baitActive ? 1.35 : 1.0),
      );
      _baitActive = false;
      if (widget.rng.nextDouble() < chance) {
        _catchWild();
        return;
      }
      _add('${_wild.species.name} hat sich aus dem Netz befreit!');
      _wildStrike();
      _afterTurn();
    });
  }

  void _useBait() {
    if (_over || _baitActive || widget.player.bait <= 0) return;
    setState(() {
      widget.player.bait--;
      _baitActive = true;
      _add('Ein Köder liegt bereit. Das nächste Netz fängt besser!');
    });
  }

  void _catchWild() {
    if (widget.player.party.length < 6) {
      widget.player.party.add(_wild);
    } else {
      widget.player.box.add(_wild);
    }
    widget.player.caught.add(_wild.species.id);
    _outcome = BattleOutcome.caught;
    _add('${_wild.species.name} wurde gefangen!');
  }

  void _flee() {
    if (_over) return;
    setState(() {
      final chance = fleeChance(playerSpeed: _active.speed, wildSpeed: _wild.speed);
      if (widget.rng.nextDouble() < chance) {
        _outcome = BattleOutcome.fled;
        _add('Flucht gelungen!');
        return;
      }
      _add('Flucht fehlgeschlagen!');
      _wildStrike();
      _afterTurn();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.player;
    final recentLog = _log.reversed.take(5).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Begegnung')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _CreatureCard(creature: _wild, label: 'Wild'),
              const SizedBox(height: 12),
              _CreatureCard(creature: _active, label: 'Dein Tier'),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListView(
                    children: [for (final line in recentLog) Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(line),
                        )],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_over)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _outcome),
                    child: const Text('Weiter'),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton(onPressed: _attack, child: const Text('Angriff')),
                    FilledButton.tonal(
                      onPressed: p.nets > 0 ? () => _throwNet(great: false) : null,
                      child: Text('Netz (${p.nets})'),
                    ),
                    FilledButton.tonal(
                      onPressed: p.greatNets > 0 ? () => _throwNet(great: true) : null,
                      child: Text('Großnetz (${p.greatNets})'),
                    ),
                    FilledButton.tonal(
                      onPressed: p.bait > 0 && !_baitActive ? _useBait : null,
                      child: Text('Köder (${p.bait})'),
                    ),
                    OutlinedButton(onPressed: _flee, child: const Text('Flucht')),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreatureCard extends StatelessWidget {
  final Creature creature;
  final String label;

  const _CreatureCard({required this.creature, required this.label});

  @override
  Widget build(BuildContext context) {
    final stars = List.generate(creature.species.rarity, (_) => '★').join();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: AnimalSprite(animal: creature.species, size: 64)),
            Text(
              '$label · ${creature.species.emoji} ${creature.species.name} · Lv ${creature.level}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('${animalTypeLabel(creature.species.type)} · $stars'),
            const SizedBox(height: 6),
            LinearProgressIndicator(value: creature.currentHp / creature.maxHp),
            const SizedBox(height: 4),
            Text('${creature.currentHp} / ${creature.maxHp} KP'),
          ],
        ),
      ),
    );
  }
}
