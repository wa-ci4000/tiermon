import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../game/city.dart';
import '../game/player_state.dart';
import '../widgets/animal_sprite.dart';
import '../audio/audio.dart';
import '../widgets/speech.dart';
import '../data/texte.dart';
import '../game/shop.dart';
import '../render/tile_assets.dart';
import '../widgets/dpad.dart';
import '../render/walker.dart';
import '../widgets/tile_widgets.dart';
import '../widgets/toast.dart';
import '../render/autotile.dart';

const double kCityTile = 32;

/// Stadtansicht: Gebäude als Pixelgrafik, Personen zum Ansprechen, Kamera folgt dem Spieler.
class CityScreen extends StatefulWidget {
  final CityMap city;
  final PlayerState player;
  /// Wird beim Wählen eines Starttiers im Gehege mit der Tier-ID aufgerufen.
  final void Function(String animalId)? onStarter;
  /// Betritt man die Höhle von Norden (Seite B), beginnt man oben.
  final bool startNorth;
  /// Wird in der Höhle mit einer gewissen Wahrscheinlichkeit pro Schritt aufgerufen.
  final Future<void> Function()? onWildEncounter;
  /// Forscherin-Kampf. Liefert true, wenn der Spieler gewonnen hat.
  final Future<bool> Function(String trainerName)? onArena;
  /// Anfangsszene: Gespräche, danach wird automatisch weitergegangen.
  final List<(String, String)>? introSkript;
  final VoidCallback? onIntroDone;
  /// Musikszene des Ortes: 'haus' oder 'forschung'.
  final String musik;
  /// Haustier-Herausforderung und Attacken-Lehrer in Wohnhäusern.
  final Future<void> Function(String name)? onDuel;
  final Future<void> Function()? onTeach;

  const CityScreen({
    super.key,
    required this.city,
    required this.player,
    this.onStarter,
    this.startNorth = false,
    this.onWildEncounter,
    this.onArena,
    this.introSkript,
    this.onIntroDone,
    this.onDuel,
    this.onTeach,
    this.musik = 'haus',
  });

  @override
  State<CityScreen> createState() => _CityScreenState();
}

class _CityScreenState extends State<CityScreen> with TickerProviderStateMixin {
  late int _x;
  late int _y;
  bool _busy = false;
  final Random _encRng = Random();
  /// Aktuelle Position der Starttiere im Gehege (sie wandern umher).
  final Map<String, Offset> _npcPos = {};
  Timer? _wander;
  late final SmoothWalker _walker = SmoothWalker(this);
  String _toast = '';
  bool _toastVisible = false;
  Timer? _toastTimer;

  /// Rotes Kreuz über der Tierärztin beim Heilen.
  late final AnimationController _cross = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  /// Zwei Kuriere: einer bringt das Team-Tier zur Tierstation, der andere holt das neue Tier.
  late final AnimationController _courier = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  bool _courierVisible = false;
  Animal? _outgoing;
  Animal? _incoming;
  Offset _playerTile = Offset.zero;

  @override
  void initState() {
    super.initState();
    if (widget.introSkript != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _runIntro());
    }
    _x = widget.city.spawnX;
    _y = widget.city.spawnY;
    if (widget.startNorth && widget.city.spawnNordX >= 0) {
      _x = widget.city.spawnNordX;
      _y = widget.city.spawnNordY;
    }
    for (final n in widget.city.npcs) {
      _npcPos[n.id] = Offset(n.x.toDouble(), n.y.toDouble());
    }
    if (widget.city.npcs.any((n) => n.role == 'starter')) {
      _wander = Timer.periodic(const Duration(milliseconds: 1100), (_) => _wanderStarters());
    }
    Audio.instance.setScene(_szene());
  }

  @override
  void dispose() {
    _cross.dispose();
    _courier.dispose();
    _wander?.cancel();
    _walker.dispose();
    _toastTimer?.cancel();
    super.dispose();
  }

  CityNpc? _npcAt(int x, int y) {
    for (final n in widget.city.npcs) {
      final p = _npcPos[n.id] ?? Offset(n.x.toDouble(), n.y.toDouble());
      if (p.dx.toInt() == x && p.dy.toInt() == y) return n;
    }
    return null;
  }

  bool _npcOccupied(int x, int y, {required String except}) {
    for (final n in widget.city.npcs) {
      if (n.id == except) continue;
      final p = _npcPos[n.id] ?? Offset(n.x.toDouble(), n.y.toDouble());
      if (p.dx.toInt() == x && p.dy.toInt() == y) return true;
    }
    return false;
  }

  /// Starttiere schlendern zufällig durchs Gehege.
  void _wanderStarters() {
    if (!mounted) return;
    final rng = Random();
    final dirs = [
      [1, 0],
      [-1, 0],
      [0, 1],
      [0, -1],
      [0, 0],
    ];
    setState(() {
      for (final n in widget.city.npcs) {
        if (n.role != 'starter') continue;
        final cur = _npcPos[n.id]!;
        final d = dirs[rng.nextInt(dirs.length)];
        final nx = cur.dx.toInt() + d[0];
        final ny = cur.dy.toInt() + d[1];
        if (!widget.city.isWalkable(nx, ny)) continue;
        if (nx == _x && ny == _y) continue;
        if (_npcOccupied(nx, ny, except: n.id)) continue;
        _npcPos[n.id] = Offset(nx.toDouble(), ny.toDouble());
      }
    });
  }

  /// Ein Starttier ansprechen: groß zeigen und fragen.
  Future<void> _starterTalk(CityNpc npc) async {
    if (widget.player.party.isNotEmpty) {
      _snack('Du hast schon ein Starttier.');
      return;
    }
    final yes = await dialogUnten<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(npc.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/kampf/front/${npc.id}.png',
              width: 180,
              height: 180,
              filterQuality: FilterQuality.none,
            ),
            const SizedBox(height: 8),
            Text('Möchtest du ${npc.name} als Starttier haben?', textAlign: TextAlign.center),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Nein')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ja')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    widget.onStarter?.call(npc.id);
    _snack('${npc.name} ist jetzt dein Starttier!');
    setState(() => widget.city.npcs.remove(npc));
  }

  void _snack(String text) {
    if (!mounted) return;
    _toastTimer?.cancel();
    setState(() {
      _toast = text;
      _toastVisible = true;
    });
    _toastTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _toastVisible = false);
    });
  }

  /// Interaktion nur mit der A-Taste: Gespräch mit dem NPC vor einem.
  void _interact() {
    if (_busy) return;
    final npc = _npcAt(_x + widget.player.facingX, _y + widget.player.facingY);
    if (npc != null) _talk(npc);
  }

  static const _plauder = [
    'Im Ort sagt man, bei Nebel kommen die seltenen Tiere an den Waldrand.',
    'Mein Kater hat heute schon dreimal den Briefträger verjagt.',
    'Sonntags gibt es hier den besten Apfelkuchen des Landes.',
    'Die Forscherin im Labor sucht immer neue Proben. Vielleicht hast du etwas für sie?',
  ];

  String _szene() {
    if (widget.city.tileset == 'stadt') return 'stadt';
    if (widget.city.tileset == 'hoehle') return 'hoehle';
    return widget.musik;
  }

  Future<void> _sprich(String name, String text) => sprich(context, name, text);

  Future<void> _sprichAlt(String name, String text) {
    return dialogUnten<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(name),
        content: TypeText(text),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Weiter'))],
      ),
    );
  }

  Future<void> _giftTalk(CityNpc npc) async {
    final p = widget.player;
    if (p.geschenkt.contains(npc.id)) {
      await _sprich(npc.name, 'Ich habe dir schon etwas gegeben. Viel Glück!');
      return;
    }
    p.geschenkt.add(npc.id);
    var item = npc.id.codeUnits.fold(0, (a, b) => a + b) % 4;
    if (item == 3 && p.angel) item = 0;
    final String text;
    final String label;
    if (item == 0) {
      p.nets += 3;
      label = 'Netze (3)';
      text = 'Hier, drei Netze für dich!';
    } else if (item == 1) {
      p.bait += 2;
      label = 'Köder (2)';
      text = 'Nimm das, zwei Köder!';
    } else if (item == 2) {
      p.repellentSteps += 20;
      label = 'Abwehrspray';
      text = 'Dieses Spray hält wilde Tiere eine Weile von dir fern.';
    } else {
      p.angel = true;
      label = 'Angel';
      text = 'Das ist eine Angel. Damit kannst du am Wasser fischen.';
    }
    await _sprich(npc.name, '$text\n\nDu erhältst: $label');
    if (mounted) setState(() {});
  }

  Future<void> _duelTalk(CityNpc npc) async {
    final cb = widget.onDuel;
    if (cb == null) return;
    final kampf = await dialogUnten<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(npc.name),
        content: TypeText('Mein Haustier ist bereit! Zeig mir, was du kannst.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Später')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kampf!')),
        ],
      ),
    );
    if (kampf == true) await cb(npc.name);
  }

  Future<void> _runIntro() async {
    for (final (name, text) in widget.introSkript ?? const <(String, String)>[]) {
      if (!mounted) return;
      await _sprich(name, text);
    }
    if (mounted) widget.onIntroDone?.call();
  }

  bool _move(int dx, int dy) {
    if (_busy) return false;
    if (_walker.busy) return true;
    final nx = _x + dx;
    final ny = _y + dy;
    final city = widget.city;
    widget.player.facingX = dx;
    widget.player.facingY = dy;

    if (_npcAt(nx, ny) != null) {
      setState(() {});
      return false;
    }
    if (!city.isWalkable(nx, ny)) {
      setState(() {});
      return false;
    }
    final from = Offset(_x + 0.5, _y + 0.5);
    widget.player.stepFrame = 1 - widget.player.stepFrame;
    setState(() {
      _x = nx;
      _y = ny;
    });
    _walker.step(from, Offset(nx + 0.5, ny + 0.5));
    if (city.isExit(nx, ny)) {
      if (city.id == 'gehege_start' && widget.player.party.isEmpty) {
        _snack('Wähle zuerst dein Starttier.');
        return false;
      }
      Navigator.pop(context, city.exitCode(nx, ny));
      return false;
    }
    final building = city.buildingAtEntrance(nx, ny);
    if (building != null) {
      _enter(building);
      return false;
    }
    if (city.tileset == 'hoehle' && widget.onWildEncounter != null && _encRng.nextDouble() < 0.08) {
      widget.onWildEncounter!();
      return false;
    }
    return true;
  }

  Future<void> _enter(CityBuilding building) async {
    final interiorId = building.interior;
    if (interiorId == null) {
      _snack('${building.name}: ${Texte.ort(building.id) ?? building.text}');
      return;
    }
    final interior = await CityMap.load(interiorId, folder: 'interiors');
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CityScreen(city: interior, player: widget.player)),
    );
    Audio.instance.setScene(_szene());
  }

  Future<void> _talk(CityNpc npc) async {
    if (_busy) return;
    switch (npc.role) {
      case 'nurse':
        await _healTalk(npc);
      case 'post':
        await _postTalk(npc);
      case 'shop':
        await _shopTalk(npc);
      case 'home':
        await _homeTalk(npc);
      case 'starter':
        await _starterTalk(npc);
      case 'arena':
        await _arenaTalk(npc);
      case 'gift':
        await _giftTalk(npc);
      case 'chat':
        await _sprich(npc.name, _plauder[npc.id.codeUnits.fold(0, (a, b) => a + b) % _plauder.length]);
      case 'teach':
        await widget.onTeach?.call();
      case 'duel':
        await _duelTalk(npc);
    }
  }

  Future<void> _arenaTalk(CityNpc npc) async {
    final cb = widget.onArena;
    if (cb == null) return;
    final kampf = await dialogUnten<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(npc.name),
        content: TypeText(
          'Du willst ein Forschungsabzeichen? Dann zeig mir, was deine Tiere können. '
          'Drei gegen drei, eins nach dem anderen.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Nicht jetzt')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kampf beginnen')),
        ],
      ),
    );
    if (kampf != true || !mounted) return;
    final won = await cb(npc.name);
    if (!mounted || !won) return;
    await dialogUnten<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Forschungsabzeichen'),
        content: TypeText('${npc.name} überreicht dir das Abzeichen. Es ist jetzt in deiner Sammlung.'),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Danke'))],
      ),
    );
  }

  Future<void> _homeTalk(CityNpc npc) async {
    final player = widget.player;
    await dialogUnten<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(npc.name),
        content: TypeText(
          '${Texte.dialog(npc.id).join("\n\n")}\n\nDu hast ${player.party.length}/6 Tiere im Team und ${player.box.length} im Gehege.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Schließen')),
        ],
      ),
    );
  }

  /// Kassiererin: Liste der Artikel mit Kaufknöpfen.
  Future<void> _shopTalk(CityNpc npc) async {
    final player = widget.player;
    await dialogUnten<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text('${npc.name}: Was darf es sein?'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final line in Texte.dialog(npc.id))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('„$line“'),
                  ),
                const SizedBox(height: 4),
                Text('Deine Münzen: ${player.coins}'),
                const SizedBox(height: 8),
                for (final item in shopItems)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: TileIcon(tile: item.tile, size: 40),
                    title: Text(item.name),
                    subtitle: Text('${item.price} Münzen · ${item.description}'),
                    trailing: FilledButton.tonal(
                      onPressed: player.coins >= item.price
                          ? () {
                              setState(() => buyItem(player, item));
                              setDialog(() {});
                              _snack('${item.name} gekauft.');
                            }
                          : null,
                      child: const Text('Kaufen'),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tschüss')),
          ],
        ),
      ),
    );
    await SaveStore.save(player);
  }

  Future<bool> _ask(String title, String question, String yesLabel, String noLabel) async {
    Audio.instance.sfx('menue');
    final result = await dialogUnten<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TypeText(question),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(noLabel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(yesLabel)),
        ],
      ),
    );
    return result ?? false;
  }

  /// Tierärztin: fragt, zeigt ein rotes Kreuz über sich und heilt danach alle Tiere.
  Future<void> _healTalk(CityNpc npc) async {
    final yes = await _ask(npc.name, 'Soll ich deine Tiere heilen?', 'Ja, bitte', 'Nein');
    if (!yes || !mounted) return;
    setState(() => _busy = true);
    await _cross.forward(from: 0);
    if (!mounted) return;
    final player = widget.player;
    setState(() {
      for (final c in [...player.party, ...player.box]) {
        c.heal();
      }
      _busy = false;
    });
    await SaveStore.save(player);
    Audio.instance.sfx('heilung');
    _snack('Deine Tiere sind wieder fit!');
  }

  /// Postbeamtin: Team-Tier gegen Gehege-Tier tauschen. Die Kuriere laufen sichtbar,
  /// der Tausch ist sofort gültig und wartet nicht auf die Animation.
  Future<void> _postTalk(CityNpc npc) async {
    final player = widget.player;
    final yes = await _ask(
      npc.name,
      'Möchtest du ein Tier aus deinem Gehege gegen ein Team-Tier tauschen?',
      'Tauschen',
      'Abbrechen',
    );
    if (!yes || !mounted) return;
    if (player.box.isEmpty) {
      _snack('Dein Gehege ist leer. Es gibt nichts zum Tauschen.');
      return;
    }
    final i = await _pick('Welches Team-Tier geht zur Tierstation?', player.party);
    if (i == null || !mounted) return;
    final j = await _pick('Welches Gehege-Tier soll kommen?', player.box);
    if (j == null || !mounted) return;
    _swap(i, j);
  }

  Future<int?> _pick(String title, List<Creature> list) {
    return dialogUnten<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: [
          for (var k = 0; k < list.length; k++)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, k),
              child: Row(
                children: [
                  AnimalSprite(animal: list[k].species, size: 36),
                  const SizedBox(width: 12),
                  Expanded(child: Text('${list[k].species.name} · Lv ${list[k].level}')),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _swap(int i, int j) {
    final player = widget.player;
    final outgoing = player.party[i];
    final incoming = player.box.removeAt(j);
    player.party[i] = incoming;
    player.box.add(outgoing);
    SaveStore.save(player);
    _outgoing = outgoing.species;
    _incoming = incoming.species;
    _playerTile = Offset(_x + 0.5, _y + 0.5);
    _runCourier();
  }

  Future<void> _runCourier() async {
    setState(() => _courierVisible = true);
    await _courier.forward(from: 0);
    if (!mounted) return;
    setState(() => _courierVisible = false);
  }

  Widget _viewport(BoxConstraints box) {
    final city = widget.city;
    final mapW = city.width * kCityTile;
    final mapH = city.height * kCityTile;
    final pos = _walker.position(Offset(_x + 0.5, _y + 0.5));
    final cx = pos.dx * kCityTile;
    final cy = pos.dy * kCityTile;
    final double ox = mapW <= box.maxWidth
        ? (box.maxWidth - mapW) / 2
        : (box.maxWidth / 2 - cx).clamp(box.maxWidth - mapW, 0.0).toDouble();
    final double oy = mapH <= box.maxHeight
        ? (box.maxHeight - mapH) / 2
        : (box.maxHeight / 2 - cy).clamp(box.maxHeight - mapH, 0.0).toDouble();

    return ClipRect(
      child: Stack(
        children: [
          Positioned(
            top: 8,
            left: 12,
            right: 12,
            child: IgnorePointer(child: ToastBubble(text: _toast, visible: _toastVisible)),
          ),
          Positioned(
            left: ox,
            top: oy,
            width: mapW,
            height: mapH,
            child: Stack(
              children: [
                CustomPaint(size: Size(mapW, mapH), painter: CityPainter(city: city)),
                for (final b in city.buildings)
                  Positioned(
                    left: b.x * kCityTile,
                    top: b.y * kCityTile,
                    child: Image.asset(
                      'assets/sprites/buildings/${b.sprite}.png',
                      width: 3 * kCityTile,
                      height: 3 * kCityTile,
                      filterQuality: FilterQuality.none,
                    ),
                  ),
                for (final n in city.npcs)
                  Positioned(
                    left: (_npcPos[n.id]?.dx ?? n.x.toDouble()) * kCityTile,
                    top: (_npcPos[n.id]?.dy ?? n.y.toDouble()) * kCityTile,
                    width: kCityTile,
                    height: kCityTile,
                    child: n.role == 'starter'
                        ? Image.asset(
                            'assets/kampf/front/${n.id}.png',
                            width: kCityTile,
                            height: kCityTile,
                            filterQuality: FilterQuality.none,
                          )
                        : FigurePreview(sheet: n.id, size: kCityTile),
                  ),
                Positioned(
                  left: (pos.dx - 0.5) * kCityTile,
                  top: (pos.dy - 0.5 - _walker.bob * 0.1) * kCityTile,
                  width: kCityTile,
                  height: kCityTile,
                  child: FigurePreview(sheet: 'figur${widget.player.avatar + 1}', col: widget.player.stepFrame, row: sheetRowFor(dx: widget.player.facingX, dy: widget.player.facingY), size: kCityTile),
                ),
                _crossOverlay(),
                _courierOverlay(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Rotes Kreuz über der Tierärztin, blendet ein und wieder aus.
  Widget _crossOverlay() {
    final nurse = widget.city.npcWithRole('nurse');
    if (nurse == null) return const SizedBox.shrink();
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _cross,
          builder: (context, _) {
            final t = _cross.value;
            final opacity = (t <= 0 || t >= 1) ? 0.0 : 1 - (2 * t - 1).abs();
            if (opacity <= 0) return const SizedBox.shrink();
            return Stack(
              children: [
                Positioned(
                  left: nurse.x * kCityTile - 4,
                  top: (nurse.y - 1.2) * kCityTile,
                  child: Opacity(
                    opacity: opacity,
                    child: Transform.scale(
                      scale: 0.8 + 0.4 * opacity,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.local_hospital, color: Color(0xFFE53935), size: 30),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Zwei Kuriere: Team-Tier zur Tierstation, Gehege-Tier von der Tierstation zurück zum Spieler.
  Widget _courierOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _courier,
          builder: (context, _) {
            if (!_courierVisible || _outgoing == null || _incoming == null) {
              return const SizedBox.shrink();
            }
            final t = Curves.easeInOut.transform(_courier.value);
            final station = Offset(widget.city.stationX + 0.5, widget.city.stationY + 0.5);
            final out = Offset.lerp(_playerTile, station, t)!;
            final back = Offset.lerp(station, _playerTile, t)!;
            return Stack(
              children: [
                _courierAt(out, _outgoing!),
                _courierAt(back, _incoming!),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _courierAt(Offset tile, Animal animal) {
    return Positioned(
      left: tile.dx * kCityTile - 30,
      top: tile.dy * kCityTile - 22,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const FigurePreview(sheet: 'kurier', size: 32),
          AnimalSprite(animal: animal, size: 28),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    return Scaffold(
      appBar: AppBar(title: Text(widget.city.name)),
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => AnimatedBuilder(
                animation: _walker.controller,
                builder: (context, _) => _viewport(box),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                DPad(onMove: _move),
                const SizedBox(width: 16),
                FilledButton(
                  onPressed: _interact,
                  style: FilledButton.styleFrom(minimumSize: const Size(64, 64), shape: const CircleBorder()),
                  child: const Text('A', style: TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Team ${player.party.length}/6\nGehege ${player.box.length}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Zeichnet die Bodenkacheln. Außen wird das Stadtset genutzt, in Gebäuden das Innenraumset.
class CityPainter extends CustomPainter {
  final CityMap city;

  const CityPainter({required this.city});

  String _at(int x, int y) => city.inBounds(x, y) ? city.rows[y][x] : ' ';

  bool _isRoadChar(String c) => c == '=' || c == '_' || c == 'D' || c == 'E';

  @override
  void paint(Canvas canvas, Size size) {
    final a = TileAssets.instance;
    final paint = Paint()..filterQuality = FilterQuality.none;
    final interior = city.tileset != 'stadt';
    final floor = city.tileset == 'hoehle' ? 'innenraum/hoehlenboden' : 'innenraum/holzboden';
    final wall = city.tileset == 'hoehle' ? 'innenraum/hoehlenwand' : 'innenraum/wand';

    for (var y = 0; y < city.height; y++) {
      for (var x = 0; x < city.width; x++) {
        final ch = city.rows[y][x];
        final dst = Rect.fromLTWH(x * kCityTile, y * kCityTile, kCityTile, kCityTile);
        final h = cellHash(x, y);

        if (interior) {
          if (ch == '~') {
            a.drawTile(
              canvas,
              terrainName(prefix: 'binnenwasser', same: (dx, dy) => _at(x + dx, y + dy) == '~', hash: h, fill: 'binnenwasser_mitte'),
              dst,
              paint,
            );
            continue;
          }
          if (ch == 'u') {
            a.drawTile(canvas, floor, dst, paint);
            canvas.drawRect(dst.deflate(4), Paint()..color = const Color(0xCC8D6E63));
            continue;
          }
          final name = switch (ch) {
            'w' => wall,
            'k' => 'innenraum/tisch',
            'c' => 'innenraum/theke_mitte',
            'r' => 'innenraum/regal',
            'b' => 'innenraum/bett',
            'E' => 'innenraum/tuer',
            _ => floor,
          };
          a.drawTile(canvas, name, dst, paint);
          continue;
        }

        switch (ch) {
          case '=':
          case 'D':
          case 'E':
            a.drawTile(
              canvas,
              pathName(
                n: _isRoadChar(_at(x, y - 1)),
                e: _isRoadChar(_at(x + 1, y)),
                s: _isRoadChar(_at(x, y + 1)),
                w: _isRoadChar(_at(x - 1, y)),
              ),
              dst,
              paint,
            );
          case '_':
            a.drawTile(canvas, pavementName(h), dst, paint);
          case 'T':
            a.drawTile(canvas, grassName(h), dst, paint);
            a.drawTile(canvas, 'baum', dst, paint);
          case '~':
            a.drawTile(
              canvas,
              terrainName(prefix: 'binnenwasser', same: (dx, dy) => _at(x + dx, y + dy) == '~', hash: h, fill: 'binnenwasser_mitte'),
              dst,
              paint,
            );
          case 'S':
            a.drawTile(canvas, grassName(h), dst, paint);
            a.drawTile(canvas, 'zaun_gerade_ow', dst, paint);
          default:
            a.drawTile(canvas, grassName(h), dst, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CityPainter oldDelegate) => oldDelegate.city != city;
}
