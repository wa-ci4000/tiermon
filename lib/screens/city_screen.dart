import 'package:flutter/material.dart';

import '../game/city.dart';
import '../game/player_state.dart';
import '../widgets/dpad.dart';

const double kCityTile = 32;

/// Stadtansicht: Gebäude als Pixelgrafik, Kamera folgt dem Spieler.
class CityScreen extends StatefulWidget {
  final CityMap city;
  final PlayerState player;

  const CityScreen({super.key, required this.city, required this.player});

  @override
  State<CityScreen> createState() => _CityScreenState();
}

class _CityScreenState extends State<CityScreen> {
  late int _x;
  late int _y;

  @override
  void initState() {
    super.initState();
    _x = widget.city.spawnX;
    _y = widget.city.spawnY;
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
    );
  }

  void _move(int dx, int dy) {
    final nx = _x + dx;
    final ny = _y + dy;
    final city = widget.city;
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

  Future<void> _enter(CityBuilding building) async {
    final player = widget.player;
    switch (building.action) {
      case 'clinic':
        setState(() {
          for (final c in [...player.party, ...player.box]) {
            c.heal();
          }
        });
        await SaveStore.save(player);
        _snack('${building.name}: Deine Tiere sind wieder fit!');
      case 'post':
        _snack('${building.name}: Der Tiertausch mit Kurieren folgt im nächsten Schritt.');
      case 'home':
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Zuhause'),
            content: Text(
              'Team: ${player.party.length}/6 Tiere\nGehege: ${player.box.length} Tiere',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Schließen')),
            ],
          ),
        );
      default:
        _snack('${building.name}: ${building.text}');
    }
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
                Positioned(
                  left: _x * kCityTile,
                  top: _y * kCityTile,
                  width: kCityTile,
                  height: kCityTile,
                  child: const Center(child: Text('🧑', style: TextStyle(fontSize: 24))),
                ),
              ],
            ),
          ),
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

/// Zeichnet die Bodenkacheln. Gebäude und Spieler liegen darüber.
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
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CityPainter oldDelegate) => oldDelegate.city != city;
}
