import 'dart:math';

import 'package:flutter/material.dart';

import '../game/player_state.dart';
import '../game/world.dart';

/// Zeichnet nur den sichtbaren Ausschnitt der Karte und folgt dem Spieler.
class WorldPainter extends CustomPainter {
  static const double tileSize = 32;

  final World world;
  final PlayerState player;
  final Paint _paint = Paint();

  WorldPainter({required this.world, required this.player});

  @override
  void paint(Canvas canvas, Size size) {
    final mapW = world.width * tileSize;
    final mapH = world.height * tileSize;
    final camX = size.width / 2 - (player.x + 0.5) * tileSize;
    final camY = size.height / 2 - (player.y + 0.5) * tileSize;
    final double ox = mapW <= size.width
        ? (size.width - mapW) / 2
        : camX.clamp(size.width - mapW, 0.0).toDouble();
    final double oy = mapH <= size.height
        ? (size.height - mapH) / 2
        : camY.clamp(size.height - mapH, 0.0).toDouble();

    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF1B3B1F));

    canvas.save();
    canvas.translate(ox, oy);

    final x0 = max(0, (-ox / tileSize).floor());
    final x1 = min(world.width - 1, ((-ox + size.width) / tileSize).ceil());
    final y0 = max(0, (-oy / tileSize).floor());
    final y1 = min(world.height - 1, ((-oy + size.height) / tileSize).ceil());

    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        _drawTile(canvas, x, y, world.tileAt(x, y));
      }
    }
    _drawLabels(canvas, x0, x1, y0, y1);
    _drawPlayer(canvas);

    canvas.restore();
  }

  void _fill(Canvas canvas, Rect rect, Color color) {
    _paint
      ..style = PaintingStyle.fill
      ..color = color;
    canvas.drawRect(rect, _paint);
  }

  void _drawTile(Canvas canvas, int x, int y, Tile tile) {
    final rect = Rect.fromLTWH(x * tileSize, y * tileSize, tileSize, tileSize);
    final variant = (x * 7 + y * 13) % 5;

    switch (tile) {
      case Tile.sea:
        _fill(canvas, rect, const Color(0xFF2B6CB0));
      case Tile.water:
        _fill(canvas, rect, const Color(0xFF4FA3E0));
        _paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF9ED2F5);
        canvas.drawLine(rect.topLeft + const Offset(6, 12), rect.topLeft + const Offset(26, 12), _paint);
        canvas.drawLine(rect.topLeft + const Offset(10, 24), rect.topLeft + const Offset(22, 24), _paint);
      case Tile.grass:
        _fill(canvas, rect, variant == 0 ? const Color(0xFF86C96E) : const Color(0xFF7CC162));
      case Tile.tall:
        _fill(canvas, rect, const Color(0xFF3F8F3F));
        _paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF6DBE5E);
        for (final dx in [8.0, 16.0, 24.0]) {
          canvas.drawLine(rect.topLeft + Offset(dx, 22), rect.topLeft + Offset(dx - 3, 12), _paint);
        }
      case Tile.path:
        _fill(canvas, rect, const Color(0xFFE6CF94));
      case Tile.tree:
        _fill(canvas, rect, const Color(0xFF86C96E));
        _fill(canvas, Rect.fromLTWH(rect.left + 14, rect.top + 20, 4, 10), const Color(0xFF6B4226));
        _paint
          ..style = PaintingStyle.fill
          ..color = const Color(0xFF2D5E2A);
        canvas.drawCircle(rect.center - const Offset(0, 4), tileSize * 0.42, _paint);
      case Tile.wall:
        _fill(canvas, rect, const Color(0xFFF3E6C8));
      case Tile.roof:
        _fill(canvas, rect, const Color(0xFFB4533A));
      case Tile.door:
        _fill(canvas, rect, const Color(0xFF6B4226));
        _fill(canvas, Rect.fromLTWH(rect.left + 12, rect.top + 12, 8, 20), const Color(0xFF3B2414));
      case Tile.plaza:
        _fill(canvas, rect, const Color(0xFFD8D2C2));
    }
  }

  void _drawLabels(Canvas canvas, int x0, int x1, int y0, int y1) {
    for (final town in world.towns) {
      if (town.cx < x0 - 6 || town.cx > x1 + 6 || town.cy < y0 - 6 || town.cy > y1 + 6) continue;
      final tp = TextPainter(
        text: TextSpan(
          text: town.country.name,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            shadows: [Shadow(blurRadius: 3, color: Colors.black)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset((town.cx - 5) * tileSize, (town.cy - 5.5) * tileSize));
    }
  }

  void _drawPlayer(Canvas canvas) {
    final center = Offset((player.x + 0.5) * tileSize, (player.y + 0.5) * tileSize);
    _paint
      ..style = PaintingStyle.fill
      ..color = const Color(0xFFE63946);
    canvas.drawCircle(center + const Offset(0, -2), tileSize * 0.36, _paint);
    _paint.color = const Color(0xFFF1C27D);
    canvas.drawCircle(center + const Offset(0, 3), tileSize * 0.24, _paint);
    _paint.color = Colors.white;
    canvas.drawCircle(
      center + Offset(player.facingX * tileSize * 0.34, player.facingY * tileSize * 0.34 + 3),
      3,
      _paint,
    );
  }

  @override
  bool shouldRepaint(covariant WorldPainter oldDelegate) => true;
}
