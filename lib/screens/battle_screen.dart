import 'dart:math';

import 'package:flutter/material.dart';

import '../audio/audio.dart';
import '../data/game_data.dart';
import '../data/models.dart';
import '../game/player_state.dart';
import '../game/rules.dart';
import '../game/settings.dart';
import '../render/attack_fx.dart';
import '../render/strip_painter.dart';
import '../render/tile_assets.dart';
import '../widgets/strip_frame.dart';

enum BattleOutcome { won, caught, fled, lost }

/// Anzeigegröße der Kampf-Sprites (64 × 64 Quelle, auf 128 skaliert).
const double _spriteBox = 128;
/// Platz, in dem ein Tier und seine Angriffsanimation Platz haben.
const double _boxSize = 260;
/// Vergrößerung der Angriffsbilder im Kampf.
const double _attScale = 3.9;
/// Kantenlänge eines Angriffsbildes nach dem Beschneiden (siehe assets/kampf).
const int _attFrame = 66;

/// Rundenbasierter Kampf mit Attacken, Gattungen und Animation.
class BattleScreen extends StatefulWidget {
  final PlayerState player;
  final GameData data;
  final Creature wild;
  final Random rng;
  /// Team der Forscherin. Ist es gesetzt, ist der Kampf ein Trainerkampf: kein Fangen, keine Flucht.
  final List<Creature>? trainerTeam;
  final String? trainerName;
  /// Demo beim Tutorial: der Fang gelingt immer, das Tier kommt nicht ins Team.
  final bool demo;

  const BattleScreen({
    super.key,
    required this.player,
    required this.data,
    required this.wild,
    required this.rng,
    this.trainerTeam,
    this.trainerName,
    this.demo = false,
  });

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen> with TickerProviderStateMixin {
  late Creature _active;
  BattleOutcome? _outcome;
  bool _baitActive = false;
  bool _busy = false;
  bool _moveMenu = false;

  bool _attackerIsPlayer = true;
  String _animName = 'kratzen';
  String _animId = 'kratzen';
  bool _effectVisible = false;
  bool _netVisible = false;
  bool _baitVisible = false;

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
  late final AnimationController _net = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 840),
  );
  late final AnimationController _bait = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 440),
  );

  late Creature _enemy = widget.wild;
  Creature get _wild => _enemy;
  bool get _trainer => widget.trainerTeam != null;
  late final List<Creature> _trainerQueue = [...?widget.trainerTeam?.skip(1)];

  // Dialogbox: Meldungen erscheinen nacheinander mit Schreibmaschinen-Effekt.
  final List<String> _queue = [];
  bool _pumping = false;
  String _text = '';
  late final AnimationController _type = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..addListener(() => setState(() {}));

  bool get _over => _outcome != null;

  List<Attack> get _myMoves => _active.moves(widget.data.attacks);

  @override
  void initState() {
    super.initState();
    _active = widget.player.party.firstWhere((c) => !c.fainted);
    _active.resetStages();
    _wild.resetStages();
    widget.player.seen.add(_wild.species.id);
    Audio.instance.setScene('kampf');
    if (_trainer) {
      _add('${widget.trainerName} fordert dich heraus!');
      _add('${widget.trainerName} schickt ${_wild.species.name} (Lv ${_wild.level}) los!');
    } else {
      _add('Ein wildes ${_wild.species.name} (Lv ${_wild.level}) erscheint!');
    }
    if (widget.demo) {
      _add('Oma Ilse zeigt dir jetzt, wie man ein Tier fängt. Schau gut zu!');
      Future<void>.delayed(const Duration(seconds: 4), () {
        if (mounted) _throwNet(great: false);
      });
    }
  }

  @override
  void dispose() {
    _attack.dispose();
    _effect.dispose();
    _hit.dispose();
    _shake.dispose();
    _net.dispose();
    _bait.dispose();
    _type.dispose();
    Audio.instance.zurueck();
    super.dispose();
  }

  void _add(String line) {
    _queue.add(line);
    Future.microtask(_pump);
  }

  Future<void> _pump() async {
    if (_pumping) return;
    if (mounted) setState(() => _pumping = true);
    while (_queue.isNotEmpty) {
      if (!mounted) return;
      final line = _queue.removeAt(0);
      setState(() => _text = line);
      _type.duration = Duration(
        milliseconds: (35 * line.length / GameSettings.textSpeed).round().clamp(200, 6000).toInt(),
      );
      await _type.forward(from: 0);
      await Future<void>.delayed(Duration(milliseconds: (900 / GameSettings.textSpeed).round()));
    }
    if (mounted) setState(() => _pumping = false);
  }

  /// Wartet, bis alle Meldungen gelesen sind.
  Future<void> _waitText() async {
    while (mounted && (_pumping || _queue.isNotEmpty)) {
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
  }

  /// Stufenänderung von Angriff, Verteidigung oder Tempo.
  String _applyStage(Creature target, String effect, int value) {
    final delta = effect.endsWith('erhoehen') ? value : -value;
    final name = target.species.name;
    switch (effect) {
      case 'angriff_senken':
        target.atkStage = (target.atkStage + delta).clamp(-3, 3).toInt();
        return '$name: Angriff ${delta > 0 ? 'steigt' : 'sinkt'}.';
      case 'verteidigung_senken':
        target.defStage = (target.defStage + delta).clamp(-3, 3).toInt();
        return '$name: Verteidigung ${delta > 0 ? 'steigt' : 'sinkt'}.';
      case 'tempo_erhoehen':
        target.spdStage = (target.spdStage + delta).clamp(-3, 3).toInt();
        return '$name: Tempo ${delta > 0 ? 'steigt' : 'sinkt'}.';
      default:
        return '';
    }
  }

  /// Eine Attacke mit Animation. Schaden oder Statuseffekt werden nach dem Treffer angewendet.
  Future<void> _strike({required bool byPlayer, required Attack move}) async {
    final attacker = byPlayer ? _active : _wild;
    final defender = byPlayer ? _wild : _active;
    if (attacker.fainted || defender.fainted) return;

    final result = move.isStatus
        ? const DamageResult(hit: true, damage: 0, crit: false, effectiveness: 1)
        : computeDamage(attacker: attacker, defender: defender, move: move, rng: widget.rng);

    setState(() {
      _busy = true;
      _attackerIsPlayer = byPlayer;
      _animName = move.anim;
      _animId = move.id;
      _add('${attacker.species.name} setzt ${move.name} ein!');
    });
    if (!move.isStatus) {
      Audio.instance.attack(attacker.species.id);
    } else {
      Audio.instance.sfx('menue');
    }
    await _attack.forward(from: 0);
    if (!mounted) return;

    final showEffect = move.anim != 'keine' && result.hit;
    if (showEffect) {
      setState(() => _effectVisible = true);
      await _effect.forward(from: 0);
      if (!mounted) return;
    }

    setState(() {
      _effectVisible = false;
      if (!result.hit) {
        _add('${attacker.species.name} verfehlt!');
        return;
      }
      if (move.isStatus) {
        final text = _applyStage(move.effect == 'tempo_erhoehen' ? attacker : defender, move.effect, move.effectValue);
        if (text.isNotEmpty) _add(text);
        return;
      }
      defender.currentHp = max(0, defender.currentHp - result.damage);
      _add('${defender.species.name} verliert ${result.damage} KP.');
      if (result.crit) _add('Kritischer Treffer!');
      final eff = effektivitaetText(result.effectiveness);
      if (eff.isNotEmpty) _add(eff);
    });
    if (result.hit && !move.isStatus) {
      Audio.instance.sfx('treffer');
      await _hit.forward(from: 0);
      if (!mounted) return;
    }
    setState(() => _busy = false);
  }

  /// Gegner wählt zufällig eine seiner Attacken.
  Attack _wildMove() {
    final moves = _wild.moves(widget.data.attacks);
    if (moves.isEmpty) {
      return Attack(
        id: 'kratzen',
        name: 'Kratzen',
        gattung: _wild.species.gattung,
        power: 35,
        accuracy: 95,
        effect: 'keiner',
        effectValue: 0,
        anim: 'kratzen',
        beschreibung: '',
      );
    }
    return moves[widget.rng.nextInt(moves.length)];
  }

  /// Nach jeder Aktion prüfen, ob gewonnen, gewechselt oder verloren wurde.
  void _afterTurn() {
    if (_wild.fainted) {
      if (_trainer && _trainerQueue.isNotEmpty) {
        final gain = xpGainFor(_wild.level, _wild.species.rarity);
        final leveled = _active.gainXp(gain);
        _add('${_wild.species.name} ist besiegt! ${_active.species.name} erhält $gain EP.');
        if (leveled) _add('${_active.species.name} steigt auf Level ${_active.level}!');
        _enemy = _trainerQueue.removeAt(0);
        _enemy.resetStages();
        widget.player.seen.add(_enemy.species.id);
        _add('${widget.trainerName} schickt ${_enemy.species.name} (Lv ${_enemy.level}) los!');
        return;
      }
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
      _active.resetStages();
      _moveMenu = false;
      _add('Los, ${_active.species.name}!');
    }
  }

  void _win() {
    _outcome = BattleOutcome.won;
    final xpGain = xpGainFor(_wild.level, _wild.species.rarity);
    final coins = max(1, _wild.level * _wild.species.rarity);
    final leveled = _active.gainXp(xpGain);
    widget.player.coins += coins;
    _add('Gewonnen! +$xpGain EP, +$coins Münzen.');
    if (leveled) {
      _add('${_active.species.name} steigt auf Level ${_active.level}!');
      final newMoves = _active.species.learnset.where((e) => e.level == _active.level);
      for (final e in newMoves) {
        final name = widget.data.attacks[e.attackId]?.name;
        if (name != null) _add('${_active.species.name} lernt $name!');
      }
    }
  }

  /// Angriff des Spielers: erst die Attacke wählen, dann die Runde.
  Future<void> _attackTurn(Attack move, {bool notfall = false}) async {
    if (_busy || _over) return;
    if (!notfall) {
      if (_active.ppOf(move) <= 0) return;
      _active.usePp(move);
    }
    setState(() => _moveMenu = false);
    final wildMove = _wildMove();
    final playerFirst = effectiveSpeed(_active) >= effectiveSpeed(_wild);
    if (playerFirst) {
      await _strike(byPlayer: true, move: move);
      if (!_wild.fainted && !_active.fainted) await _strike(byPlayer: false, move: wildMove);
    } else {
      await _strike(byPlayer: false, move: wildMove);
      if (!_active.fainted && !_wild.fainted) await _strike(byPlayer: true, move: move);
    }
    if (!mounted) return;
    setState(_afterTurn);
    await _waitText();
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
      _moveMenu = false;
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

    if (widget.demo || widget.rng.nextDouble() < chance) {
      Audio.instance.sfx('fangen');
      setState(() {
        _busy = false;
        _catchWild();
      });
      await _askNickname();
      return;
    }
    setState(() => _add('${_wild.species.name} hat sich aus dem Netz befreit!'));
    await _strike(byPlayer: false, move: _wildMove());
    if (!mounted) return;
    setState(() {
      _busy = false;
      _afterTurn();
    });
    await _waitText();
  }

  void _catchWild() {
    Audio.instance.sfx('erfolg.wav');
    if (widget.demo) {
      _outcome = BattleOutcome.caught;
      _add('${_wild.species.name} ist gefangen! (Demo: Das Tier gehört nicht zu deinem Team.)');
      return;
    }
    if (widget.player.party.length < 6) {
      widget.player.party.add(_wild);
    } else {
      widget.player.box.add(_wild);
    }
    widget.player.caught.add(_wild.species.id);
    _outcome = BattleOutcome.caught;
    _add('${_wild.species.name} wurde gefangen!');
  }

  /// Einmalig beim Fangen: dem Tier einen Spitznamen geben.
  Future<void> _askNickname() async {
    if (!mounted || _wild.renamed) return;
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('Gib ${_wild.species.name} einen Spitznamen?'),
        content: TextField(
          controller: controller,
          maxLength: 12,
          decoration: const InputDecoration(labelText: 'Spitzname'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, ''), child: const Text('Später')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Speichern'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted) return;
    if (name != null && name.isNotEmpty) {
      setState(() {
        _wild.nickname = name;
        _wild.renamed = true;
      });
    }
  }

  Future<void> _flee() async {
    if (_busy || _over) return;
    final chance = fleeChance(playerSpeed: effectiveSpeed(_active), wildSpeed: effectiveSpeed(_wild));
    if (widget.demo || widget.rng.nextDouble() < chance) {
      setState(() {
        _outcome = BattleOutcome.fled;
        _add('Flucht gelungen!');
      });
      return;
    }
    setState(() => _add('Flucht fehlgeschlagen!'));
    await _strike(byPlayer: false, move: _wildMove());
    if (!mounted) return;
    setState(_afterTurn);
    await _waitText();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Begegnung')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(flex: 6, child: _arena()),
            Expanded(flex: 4, child: _controls()),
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
        final enemy = Offset(w * 0.70, h * 0.34);
        final ally = Offset(w * 0.30, h * 0.64);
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
            Positioned(right: 8, bottom: 8, child: _infoCard(_active, showXp: true)),
          ],
        );
      },
    );
  }

  /// Schatten direkt unter den Füßen des Tieres. Das Tier steht mittig in seinem Bild.
  Widget _ground(Offset center, double width, double height) {
    final feet = center.dy + 0.28 * _spriteBox;
    return Positioned(
      left: center.dx - 0.28 * _spriteBox,
      top: feet - 0.08 * _spriteBox,
      width: 0.56 * _spriteBox,
      height: 0.16 * _spriteBox,
      child: const DecoratedBox(
        decoration: BoxDecoration(color: Color(0x33305A20), shape: BoxShape.circle),
      ),
    );
  }

  Widget _placed(Offset center, Widget child) {
    return Positioned(
      left: center.dx - _boxSize / 2,
      top: center.dy - _boxSize / 2,
      width: _boxSize,
      height: _boxSize,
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
            frameW: _attFrame,
            frameH: _attFrame,
            frames: 6,
            frame: frame,
            scale: _attScale * c.stageScale,
          );
        } else {
          image = Image.asset(
            'assets/kampf/$folder/${c.species.id}.png',
            width: _spriteBox * c.stageScale,
            height: _spriteBox * c.stageScale,
            filterQuality: FilterQuality.none,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stack) => Center(
              child: Text(c.species.emoji, style: const TextStyle(fontSize: 72)),
            ),
          );
        }
        return Center(
          child: Transform.translate(
            offset: Offset(dx, 0),
            child: Opacity(opacity: opacity, child: image),
          ),
        );
      },
    );
  }

  /// Effekte: Kratzen, Spucken, Treffer, Netzwurf und Köder.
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
              children.add(Positioned(
                left: defenderPos.dx - 110,
                top: defenderPos.dy - 110,
                width: 220,
                height: 220,
                child: CustomPaint(
                  painter: AttackFxPainter(
                    stil: fxFuer(_animId),
                    t: _effect.value,
                    farbe: _animName == 'spucken' ? const Color(0xFF64B5F6) : Colors.white,
                  ),
                ),
              ));
            }
            if (_hit.isAnimating) {
              children.add(_stripAt(
                defenderPos,
                'treffer',
                'assets/kampf/effekte/treffer.png',
                64,
                64,
                min(5, (_hit.value * 6).floor()),
                96,
              ));
            }
            if (_netVisible) {
              final frame = min(11, (_net.value * 12).floor());
              final pos = frame <= 4 ? Offset.lerp(ally, enemy, frame / 4)! : enemy;
              children.add(_stripAt(pos, 'netzwurf', 'netzwurf', 96, 96, frame, 96));
            }
            if (_baitVisible) {
              final frame = min(7, (_bait.value * 8).floor());
              children.add(_stripAt(ally, 'koeder', 'koeder', 64, 64, frame, 80));
            }
            return Stack(children: children);
          },
        ),
      ),
    );
  }

  Widget _stripAt(Offset pos, String key, String asset, int frameW, int frameH, int frame, double size) {
    final image = key == 'netzwurf' || key == 'koeder' ? TileAssets.instance.strip(key) : null;
    return Positioned(
      left: pos.dx - size / 2,
      top: pos.dy - size / 2,
      width: size,
      height: size,
      child: image != null
          ? CustomPaint(painter: StripPainter(image, frameW, frameH, frame))
          : StripFrame(
              asset: asset,
              frameW: frameW,
              frameH: frameH,
              frames: 6,
              frame: frame,
              scale: size / frameW,
            ),
    );
  }

  Widget _infoCard(Creature c, {bool showXp = false}) {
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
            '${c.displayName} · Lv ${c.level}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text('${gattungLabels[c.species.gattung] ?? ''} · ${c.stageName}', style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 4),
          LinearProgressIndicator(value: c.currentHp / c.maxHp),
          const SizedBox(height: 2),
          Text('${c.currentHp} / ${c.maxHp} KP'),
          if (showXp) ...[
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: (c.xp / c.xpForNextLevel).clamp(0.0, 1.0).toDouble(),
              color: const Color(0xFF1E88E5),
            ),
            const SizedBox(height: 2),
            Text('EP ${c.xp} / ${c.xpForNextLevel}', style: const TextStyle(fontSize: 12)),
          ],
        ],
      ),
    );
  }

  Widget _controls() {
    final p = widget.player;
    final idle = !_busy && !_over && !_pumping && !widget.demo;
    final count = (_text.length * _type.value).floor().clamp(0, _text.length).toInt();
    final shown = _text.substring(0, count);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFF3C3C3C), width: 3),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(shown, style: const TextStyle(fontSize: 21, height: 1.35)),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Icon(
                      _pumping ? Icons.more_horiz : Icons.arrow_drop_down,
                      color: const Color(0xFF3C3C3C),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (_over)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _pumping ? null : () => Navigator.pop(context, _outcome),
                child: const Text('Weiter'),
              ),
            )
          else if (_moveMenu)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final m in _myMoves)
                  FilledButton(
                    onPressed: idle && _active.ppOf(m) > 0 ? () => _attackTurn(m) : null,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${m.name} · ${gattungLabels[m.gattung] ?? m.gattung}',
                          textAlign: TextAlign.center,
                        ),
                        Text('PP ${_active.ppOf(m)}/${m.maxPp}', style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                if (_myMoves.every((m) => _active.ppOf(m) <= 0))
                  FilledButton(
                    onPressed: idle
                        ? () => _attackTurn(widget.data.attacks['kratzen']!, notfall: true)
                        : null,
                    child: const Text('Notangriff'),
                  ),
                OutlinedButton(
                  onPressed: idle ? () => setState(() => _moveMenu = false) : null,
                  child: const Text('Zurück'),
                ),
              ],
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FilledButton(
                  onPressed: idle
                      ? () {
                          _add('Welche Attacke setzt ${_active.species.name} ein?');
                          setState(() => _moveMenu = true);
                        }
                      : null,
                  child: const Text('Attacke'),
                ),
                FilledButton.tonal(
                  onPressed: idle && !_trainer && p.nets > 0 ? () => _throwNet(great: false) : null,
                  child: Text('Netz (${p.nets})'),
                ),
                FilledButton.tonal(
                  onPressed: idle && !_trainer && p.greatNets > 0 ? () => _throwNet(great: true) : null,
                  child: Text('Großnetz (${p.greatNets})'),
                ),
                FilledButton.tonal(
                  onPressed: idle && !_trainer && p.bait > 0 && !_baitActive ? _useBait : null,
                  child: Text('Köder (${p.bait})'),
                ),
                OutlinedButton(
                  onPressed: idle && !_trainer ? _flee : null,
                  child: const Text('Flucht'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
