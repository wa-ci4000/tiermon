import 'dart:math';

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../game/player_state.dart';
import '../game/rules.dart';
import '../audio/audio.dart';
import '../render/strip_painter.dart';
import '../render/tile_assets.dart';
import '../widgets/strip_frame.dart';

enum BattleOutcome { won, caught, fled, lost }

/// Anzeigegröße der Kampf-Sprites (64 × 64 Quelle, ganzzahlig auf 128 skaliert).
const double _spriteBox = 128;

/// Rundenbasierter Kampf mit Animation. Das eigene Tier steht unten links von hinten,
/// das wilde Tier oben rechts von vorne.
class BattleScreen extends StatefulWidget {
  final PlayerState player;
  final Creature wild;
  final Random rng;

  const BattleScreen({super.key, required this.player, required this.wild, required this.rng});

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen> with TickerProviderStateMixin {
  late Creature _active;
  final List<String> _log = [];
  BattleOutcome? _outcome;
  bool _baitActive = false;
  bool _busy = false;

  bool _attackerIsPlayer = true;
  String _effectName = 'kratzen';
  bool _effectVisible = false;
  bool _netVisible = false;
  bool _baitVisible = false;

  // Netzwurf: 12 Frames à 70 ms. Köder: 8 Frames à 55 ms.
  late final AnimationController _net = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 840),
  );
  late final AnimationController _bait = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 440),
  );

  // Angriff: 490 ms laut kampf/animationen.json. Effekt und Treffer je 390 ms (6 Frames à 65 ms).
  late final AnimationController _attack = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 490),
  );
  late final AnimationController _effect = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 390),
  );
  late final AnimationController _hit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 390),
  );
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  Creature get _wild => widget.wild;

  bool get _over => _outcome != null;

  @override
  void initState() {
    super.initState();
    _active = widget.player.party.firstWhere((c) => !c.fainted);
    widget.player.seen.add(_wild.species.id);
    Audio.instance.setScene('kampf');
    _log.add('Ein wildes ${_wild.species.name} (Lv ${_wild.level}) erscheint!');
  }

  @override
  void dispose() {
    _attack.dispose();
    _effect.dispose();
    _hit.dispose();
    _shake.dispose();
    _net.dispose();
    _bait.dispose();
    super.dispose();
  }

  void _add(String line) => _log.add(line);

  /// Landtiere kratzen, Wasser- und Lufttiere spucken.
  String _effectFor(AnimalType type) => type == AnimalType.land ? 'kratzen' : 'spucken';

  /// Ein Angriff mit Animation: Ausholen und Vorstoß, dann Effekt, Treffer, Schaden.
  Future<void> _strike({required bool byPlayer}) async {
    final attacker = byPlayer ? _active : _wild;
    final defender = byPlayer ? _wild : _active;
    if (attacker.fainted || defender.fainted) return;
    final dmg = computeDamage(attacker: attacker, defender: defender, rng: widget.rng);

    setState(() {
      _busy = true;
      _attackerIsPlayer = byPlayer;
      _effectName = _effectFor(attacker.species.type);
      _add('${attacker.species.name} greift an!');
    });
    Audio.instance.attack(attacker.species.id);
    await _attack.forward(from: 0);
    if (!mounted) return;

    setState(() => _effectVisible = true);
    await _effect.forward(from: 0);
    if (!mounted) return;

    Audio.instance.sfx('treffer');
    setState(() {
      _effectVisible = false;
      defender.currentHp = max(0, defender.currentHp - dmg);
      _add('${defender.species.name} verliert $dmg KP.');
    });
    await _hit.forward(from: 0);
    if (!mounted) return;
    setState(() => _busy = false);
  }

  /// Nach jeder Aktion prüfen, ob gewonnen, gewechselt oder verloren wurde.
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

  Future<void> _attackTurn() async {
    if (_busy || _over) return;
    if (_active.speed >= _wild.speed) {
      await _strike(byPlayer: true);
      if (!_wild.fainted && !_active.fainted) await _strike(byPlayer: false);
    } else {
      await _strike(byPlayer: false);
      if (!_active.fainted && !_wild.fainted) await _strike(byPlayer: true);
    }
    if (!mounted) return;
    setState(_afterTurn);
  }

  void _useBait() {
    if (_busy || _over || _baitActive || widget.player.bait <= 0) return;
    setState(() {
      widget.player.bait--;
      _baitActive = true;
      _add('Ein Köder liegt bereit. Das nächste Netz fängt besser!');
    });
    _playBait();
  }

  Future<void> _playBait() async {
    setState(() => _baitVisible = true);
    await _bait.forward(from: 0);
    if (mounted) setState(() => _baitVisible = false);
  }

  Future<void> _throwNet({required bool great}) async {
    if (_busy || _over) return;
    final stock = great ? widget.player.greatNets : widget.player.nets;
    if (stock <= 0) {
      setState(() => _add(great ? 'Keine Großnetze mehr!' : 'Keine Netze mehr!'));
      return;
    }
    setState(() {
      _busy = true;
      if (great) {
        widget.player.greatNets--;
      } else {
        widget.player.nets--;
      }
    });
    setState(() => _netVisible = true);
    await _net.forward(from: 0);
    if (!mounted) return;
    setState(() => _netVisible = false);

    final chance = catchChance(
      rarity: _wild.species.rarity,
      currentHp: _wild.currentHp,
      maxHp: _wild.maxHp,
      netFactor: (great ? 1.6 : 1.0) * (_baitActive ? 1.35 : 1.0),
    );
    _baitActive = false;

    if (widget.rng.nextDouble() < chance) {
      Audio.instance.sfx('fangen');
      setState(() {
        _busy = false;
        _catchWild();
      });
      return;
    }
    setState(() => _add('${_wild.species.name} hat sich aus dem Netz befreit!'));
    await _strike(byPlayer: false);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _afterTurn();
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

  Future<void> _flee() async {
    if (_busy || _over) return;
    final chance = fleeChance(playerSpeed: _active.speed, wildSpeed: _wild.speed);
    if (widget.rng.nextDouble() < chance) {
      setState(() {
        _outcome = BattleOutcome.fled;
        _add('Flucht gelungen!');
      });
      return;
    }
    setState(() => _add('Flucht fehlgeschlagen!'));
    await _strike(byPlayer: false);
    if (!mounted) return;
    setState(_afterTurn);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Begegnung')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(flex: 5, child: _arena()),
            Expanded(flex: 3, child: _controls()),
          ],
        ),
      ),
    );
  }

  Widget _arena() {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final enemy = Offset(w * 0.70, h * 0.36);
        final ally = Offset(w * 0.30, h * 0.70);
        return Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF9BD8F5), Color(0xFFB7E38C), Color(0xFF6DBF4F)],
                    stops: [0, 0.5, 1],
                  ),
                ),
              ),
            ),
            _ground(enemy, w * 0.42, h * 0.10),
            _ground(ally, w * 0.48, h * 0.12),
            _placed(enemy, _sprite(_wild, front: true)),
            _placed(ally, _sprite(_active, front: false)),
            _overlay(enemy, ally),
            Positioned(left: 8, top: 8, child: _infoCard(_wild)),
            Positioned(right: 8, bottom: 8, child: _infoCard(_active)),
          ],
        );
      },
    );
  }

  Widget _ground(Offset center, double width, double height) {
    return Positioned(
      left: center.dx - width / 2,
      top: center.dy + _spriteBox / 2 - height / 2,
      width: width,
      height: height,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0x33305A20),
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Widget _placed(Offset center, Widget child) {
    return Positioned(
      left: center.dx - _spriteBox / 2,
      top: center.dy - _spriteBox / 2,
      width: _spriteBox,
      height: _spriteBox,
      child: child,
    );
  }

  /// Gegner von vorne (front), eigenes Tier von hinten (back).
  Widget _sprite(Creature c, {required bool front}) {
    final mine = !front;
    final folder = front ? 'front' : 'back';
    return AnimatedBuilder(
      animation: Listenable.merge([_attack, _hit, _shake]),
      builder: (context, _) {
        final isAttacker = _attack.isAnimating && mine == _attackerIsPlayer;
        final isDefender = _hit.isAnimating && mine != _attackerIsPlayer;

        // Vorstoß zum Gegner und Wackeln beim Fangversuch
        var dx = 0.0;
        if (isAttacker) dx = (front ? -1 : 1) * 18 * sin(_attack.value * pi);
        if (front && _shake.isAnimating) dx += sin(_shake.value * pi * 6) * 10;

        final flicker = isDefender && ((_hit.value * 6).floor()).isEven;
        final opacity = flicker ? 0.35 : 1.0;

        final Widget image;
        if (isAttacker) {
          final frame = min(5, (_attack.value * 6).floor());
          image = StripFrame(
            asset: 'assets/kampf/$folder/${c.species.id}_angriff.png',
            frameW: 80,
            frameH: 80,
            frames: 6,
            frame: frame,
            scale: _spriteBox / 80,
          );
        } else {
          image = Image.asset(
            'assets/kampf/$folder/${c.species.id}.png',
            width: _spriteBox,
            height: _spriteBox,
            filterQuality: FilterQuality.none,
            errorBuilder: (context, error, stack) => Center(
              child: Text(c.species.emoji, style: const TextStyle(fontSize: 72)),
            ),
          );
        }
        return Transform.translate(
          offset: Offset(dx, 0),
          child: Opacity(opacity: opacity, child: image),
        );
      },
    );
  }

  /// Projektil oder Kratzer, Trefferblitz, Netzwurf und Köder-Effekt.
  Widget _overlay(Offset enemy, Offset ally) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: Listenable.merge([_effect, _hit, _net, _bait]),
          builder: (context, _) {
            final attackerPos = _attackerIsPlayer ? ally : enemy;
            final defenderPos = _attackerIsPlayer ? enemy : ally;
            final children = <Widget>[];

            if (_effectVisible) {
              final spit = _effectName == 'spucken';
              final pos = spit
                  ? Offset.lerp(attackerPos, defenderPos, Curves.easeIn.transform(_effect.value))!
                  : defenderPos;
              children.add(Positioned(
                left: pos.dx - 48,
                top: pos.dy - 48,
                width: 96,
                height: 96,
                child: StripFrame(
                  asset: 'assets/kampf/effekte/$_effectName.png',
                  frameW: 64,
                  frameH: 64,
                  frames: 6,
                  frame: min(5, (_effect.value * 6).floor()),
                  scale: 1.5,
                ),
              ));
            }
            if (_hit.isAnimating) {
              children.add(Positioned(
                left: defenderPos.dx - 48,
                top: defenderPos.dy - 48,
                width: 96,
                height: 96,
                child: StripFrame(
                  asset: 'assets/kampf/effekte/treffer.png',
                  frameW: 64,
                  frameH: 64,
                  frames: 6,
                  frame: min(5, (_hit.value * 6).floor()),
                  scale: 1.5,
                ),
              ));
            }
            if (_netVisible) {
              // Flug (Frames 0–4) vom eigenen Tier zum Gegner, danach Öffnen und Landen am Gegner.
              final frame = min(11, (_net.value * 12).floor());
              final pos = frame <= 4 ? Offset.lerp(ally, enemy, frame / 4)! : enemy;
              children.add(_stripAt(pos, 'netzwurf', 96, 96, frame, 96));
            }
            if (_baitVisible) {
              final frame = min(7, (_bait.value * 8).floor());
              children.add(_stripAt(ally, 'koeder', 64, 64, frame, 80));
            }
            return Stack(children: children);
          },
        ),
      ),
    );
  }

  Widget _stripAt(Offset pos, String name, int frameW, int frameH, int frame, double size) {
    return Positioned(
      left: pos.dx - size / 2,
      top: pos.dy - size / 2,
      width: size,
      height: size,
      child: CustomPaint(
        painter: StripPainter(TileAssets.instance.strip(name), frameW, frameH, frame),
      ),
    );
  }

  Widget _infoCard(Creature c) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${c.species.name} · Lv ${c.level}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(value: c.currentHp / c.maxHp),
          const SizedBox(height: 2),
          Text('${c.currentHp} / ${c.maxHp} KP'),
        ],
      ),
    );
  }

  Widget _controls() {
    final p = widget.player;
    final idle = !_busy && !_over;
    final lines = _log.length > 4 ? _log.sublist(_log.length - 4) : _log;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [for (final line in lines) Text(line)],
              ),
            ),
          ),
          const SizedBox(height: 10),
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
                FilledButton(
                  onPressed: idle ? _attackTurn : null,
                  child: const Text('Angriff'),
                ),
                FilledButton.tonal(
                  onPressed: idle && p.nets > 0 ? () => _throwNet(great: false) : null,
                  child: Text('Netz (${p.nets})'),
                ),
                FilledButton.tonal(
                  onPressed: idle && p.greatNets > 0 ? () => _throwNet(great: true) : null,
                  child: Text('Großnetz (${p.greatNets})'),
                ),
                FilledButton.tonal(
                  onPressed: idle && p.bait > 0 && !_baitActive ? _useBait : null,
                  child: Text('Köder (${p.bait})'),
                ),
                OutlinedButton(
                  onPressed: idle ? _flee : null,
                  child: const Text('Flucht'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
