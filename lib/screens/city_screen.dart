import 'package:flutter/material.dart';

import '../data/models.dart';
import '../game/city.dart';
import '../game/player_state.dart';
import '../widgets/animal_sprite.dart';
import '../game/shop.dart';
import '../widgets/dpad.dart';

const double kCityTile = 32;

/// Stadtansicht: Gebäude als Pixelgrafik, Personen zum Ansprechen, Kamera folgt dem Spieler.
class CityScreen extends StatefulWidget {
  final CityMap city;
  final PlayerState player;

  const CityScreen({super.key, required this.city, required this.player});

  @override
  State<CityScreen> createState() => _CityScreenState();
}

class _CityScreenState extends State<CityScreen> with TickerProviderStateMixin {
  late int _x;
  late int _y;
  bool _busy = false;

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
    _x = widget.city.spawnX;
    _y = widget.city.spawnY;
  }

  @override
  void dispose() {
    _cross.dispose();
    _courier.dispose();
    super.dispose();
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
    );
  }

  void _move(int dx, int dy) {
    if (_busy) return;
    final nx = _x + dx;
    final ny = _y + dy;
    final city = widget.city;
    final npc = city.npcAt(nx, ny);
    if (npc != null) {
      _talk(npc);
      return;
    }
    if (!city.isWalkable(nx, ny)) return;
    setState(() {
      _x = nx;
      _y = ny;
    });
    if (city.isExit(nx, ny)) {
      Navigator.pop(context);
      return;
    }
    final building = city.buildingAtEntrance(nx, ny);
    if (building != null) _enter(building);
  }

  /// Betritt ein Gebäude. Gebäude mit Innenraum öffnen die Innenraum-Karte.
  Future<void> _enter(CityBuilding building) async {
    final interiorId = building.interior;
    if (interiorId == null) {
      _snack('${building.name}: ${building.text}');
      return;
    }
    final interior = await CityMap.load(interiorId, folder: 'interiors');
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CityScreen(city: interior, player: widget.player)),
    );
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
    }
  }

  Future<void> _homeTalk(CityNpc npc) async {
    final player = widget.player;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(npc.name),
        content: Text(
          'Du hast ${player.party.length}/6 Tiere im Team und ${player.box.length} im Gehege.',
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
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text('${npc.name}: Was darf es sein?'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                Text('Deine Münzen: ${player.coins}'),
                const SizedBox(height: 8),
                for (final item in shopItems)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text(item.emoji, style: const TextStyle(fontSize: 26)),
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
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(question),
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
    return showDialog<int>(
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
    final cx = (_x + 0.5) * kCityTile;
    final cy = (_y + 0.5) * kCityTile;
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
                    left: n.x * kCityTile,
                    top: n.y * kCityTile,
                    width: kCityTile,
                    height: kCityTile,
                    child: Center(child: Text(n.emoji, style: const TextStyle(fontSize: 24))),
                  ),
                Positioned(
                  left: _x * kCityTile,
                  top: _y * kCityTile,
                  width: kCityTile,
                  height: kCityTile,
                  child: Center(child: Text(avatarEmojis[widget.player.avatar], style: const TextStyle(fontSize: 24))),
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
          const Text('🛵', style: TextStyle(fontSize: 22)),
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
          Expanded(child: LayoutBuilder(builder: (context, box) => _viewport(box))),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                DPad(onMove: _move),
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

/// Zeichnet die Bodenkacheln. Gebäude, Personen und Animationen liegen darüber.
class CityPainter extends CustomPainter {
  final CityMap city;

  const CityPainter({required this.city});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var y = 0; y < city.height; y++) {
      for (var x = 0; x < city.width; x++) {
        final tile = city.tileAt(x, y);
        final rect = Rect.fromLTWH(x * kCityTile, y * kCityTile, kCityTile, kCityTile);
        final Color base;
        switch (tile) {
          case CityTile.water:
            base = const Color(0xFF3B8ED0);
          case CityTile.road:
          case CityTile.entrance:
          case CityTile.exit:
            base = const Color(0xFFE3CC8E);
          case CityTile.plaza:
            base = const Color(0xFFD9D3C4);
          case CityTile.floor:
            base = const Color(0xFFD9B48F);
          case CityTile.wall:
            base = const Color(0xFF5A4636);
          case CityTile.furniture:
            base = const Color(0xFFB0875A);
          default:
            base = const Color(0xFF7CC162);
        }
        paint.color = base;
        canvas.drawRect(rect, paint);

        if (tile == CityTile.tree) {
          paint.color = const Color(0xFF6B4226);
          canvas.drawRect(Rect.fromCenter(center: rect.center + const Offset(0, 8), width: 4, height: 8), paint);
          paint.color = const Color(0xFF2D5E2A);
          canvas.drawCircle(rect.center - const Offset(0, 3), kCityTile * 0.42, paint);
        } else if (tile == CityTile.entrance) {
          paint.color = const Color(0xFF6B4226);
          canvas.drawRect(Rect.fromCenter(center: rect.center, width: 12, height: 14), paint);
        } else if (tile == CityTile.exit) {
          paint.color = Colors.white;
          canvas.drawRect(Rect.fromCenter(center: rect.center, width: 14, height: 6), paint);
        } else if (tile == CityTile.furniture) {
          paint.style = PaintingStyle.stroke;
          paint.strokeWidth = 2;
          paint.color = const Color(0xFF5A3A22);
          canvas.drawRect(rect.deflate(3), paint);
          paint.style = PaintingStyle.fill;
        } else if (tile == CityTile.station) {
          // Umzäunte Tierstation
          final fence = rect.deflate(3);
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0xFF6B4226);
          canvas.drawRect(fence, paint);
          paint.style = PaintingStyle.fill;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CityPainter oldDelegate) => oldDelegate.city != city;
}
