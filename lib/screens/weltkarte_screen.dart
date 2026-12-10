import 'package:flutter/material.dart';

import '../game/player_state.dart';
import '../game/rules.dart';
import '../game/world.dart';
import '../data/game_data.dart';

/// Übersicht über alle Länder und die Verbindungen zwischen ihnen.
class WeltkarteScreen extends StatelessWidget {
  final World world;
  final PlayerState player;
  final GameData data;
  final int teamLevel;

  const WeltkarteScreen({
    super.key,
    required this.world,
    required this.player,
    required this.data,
    required this.teamLevel,
  });

  static const double px = 3;

  void _onTap(BuildContext context, Offset p) {
    Town? best;
    var bestD = 18.0 * 18.0;
    for (final t in world.towns) {
      final dx = t.cx * px - p.dx;
      final dy = t.cy * px - p.dy;
      final d = dx * dx + dy * dy;
      if (d < bestD) {
        bestD = d;
        best = t;
      }
    }
    final town = best;
    if (town == null) return;
    final stufe = town.country.stufe;
    final need = requiredLead(stufe);
    final besucht = player.besucht.contains(town.country.code);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(town.country.name),
        content: Text(
          [
            besucht ? 'Du warst hier schon.' : 'Noch nicht besucht.',
            'Länderstufe: $stufe',
            'Mindest-Level deines stärksten Tieres: $need',
            teamLevel < need
                ? 'Gesperrt: Dein stärkstes Tier ist noch zu niedrig.'
                : 'Zugang frei.',
          ].join('\n'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Schließen')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = world.width * px;
    final h = world.height * px;
    return Scaffold(
      appBar: AppBar(title: const Text('Weltkarte')),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              'Grün: besucht · Grau: noch nicht besucht · Blau: wo du gerade bist\n'
              'Orange Ring: Grenze gesperrt · Braun: Höhlenweg · Tippe auf ein Land für Details.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
          ),
          Expanded(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4,
              constrained: false,
              child: GestureDetector(
                onTapUp: (d) => _onTap(context, d.localPosition),
                child: CustomPaint(
                  size: Size(w, h),
                  painter: _WeltPainter(world: world, player: player, teamLevel: teamLevel),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeltPainter extends CustomPainter {
  final World world;
  final PlayerState player;
  final int teamLevel;

  _WeltPainter({required this.world, required this.player, required this.teamLevel});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFBFE3F5));

    for (final r in world.routes) {
      final a = world.towns[r.$1];
      final b = world.towns[r.$2];
      final cave = r.$3;
      final paint = Paint()
        ..color = cave ? const Color(0xFF8D6E63) : const Color(0xFF9E9E9E)
        ..strokeWidth = cave ? 3 : 2;
      canvas.drawLine(
        Offset(a.cx * WeltkarteScreen.px, a.cy * WeltkarteScreen.px),
        Offset(b.cx * WeltkarteScreen.px, b.cy * WeltkarteScreen.px),
        paint,
      );
    }

    final current = world.regionAt(player.x, player.y).index;
    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (final t in world.towns) {
      final c = Offset(t.cx * WeltkarteScreen.px, t.cy * WeltkarteScreen.px);
      final besucht = player.besucht.contains(t.country.code);
      final gesperrt = teamLevel < requiredLead(t.country.stufe);
      final Color fill;
      if (t.index == current) {
        fill = const Color(0xFF1E88E5);
      } else if (besucht) {
        fill = const Color(0xFF43A047);
      } else {
        fill = const Color(0xFF9E9E9E);
      }
      canvas.drawCircle(c, 7, Paint()..color = fill);
      if (gesperrt) {
        canvas.drawCircle(
          c,
          10,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0xFFFB8C00),
        );
      }
      tp.text = TextSpan(
        text: t.country.name,
        style: const TextStyle(color: Colors.black87, fontSize: 11, fontWeight: FontWeight.w600),
      );
      tp.layout();
      tp.paint(canvas, c + Offset(-tp.width / 2, 10));
    }
  }

  @override
  bool shouldRepaint(covariant _WeltPainter oldDelegate) => true;
}
