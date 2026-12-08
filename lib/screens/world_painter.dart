import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../game/player_state.dart';
import '../game/world.dart';
import '../render/tile_assets.dart';

/// Zeichnet nur den sichtbaren Ausschnitt der Karte und folgt dem Spieler.
class WorldPainter extends CustomPainter {
  static const double tileSize = 32;

  final World world;
  final PlayerState player;
  final Paint _paint = Paint()..filterQuality = FilterQuality.none;

  WorldPainter({required this.world, required this.player});

  @override
  void paint(Canvas canvas, Size size) {
    final assets = TileAssets.instance;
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
    _drawTowns(canvas, assets, x0, x1, y0, y1);
    _drawPlayer(canvas);

    canvas.restore();
  }

  void _drawTile(Canvas canvas, int x, int y, Tile tile) {
    final dst = Rect.fromLTWH(x * tileSize, y * tileSize, tileSize, tileSize);
    switch (tile) {
      case Tile.grass:
        drawAtlasTile(canvas, 'gras', dst, _paint);
      case Tile.tall:
        drawAtlasTile(canvas, 'hohes_gras', dst, _paint);
      case Tile.path:
      case Tile.plaza:
        drawAtlasTile(canvas, 'weg', dst, _paint);
      case Tile.water:
        drawAtlasTile(canvas, 'wasser', dst, _paint);
      case Tile.sea:
        drawAtlasTile(canvas, 'wasser', dst, _paint);
        canvas.drawRect(dst, Paint()..color = const Color(0x552B4A80));
      case Tile.tree:
        drawAtlasTile(canvas, 'gras', dst, _paint);
        drawAtlasTile(canvas, 'baum', dst, _paint);
      case Tile.rock:
        drawAtlasTile(canvas, 'gras', dst, _paint);
        drawAtlasTile(canvas, 'felsen', dst, _paint);
      case Tile.cave:
        drawAtlasTile(canvas, 'gras', dst, _paint);
        drawAtlasTile(canvas, 'hoehle', dst, _paint);
      case Tile.building:
      case Tile.door:
        drawAtlasTile(canvas, 'gras', dst, _paint);
    }
  }

  /// Gebäude als Pixelgrafik über den Stadtplätzen, dazu der Stadtname.
  void _drawTowns(Canvas canvas, TileAssets assets, int x0, int x1, int y0, int y1) {
    for (final town in world.towns) {
      if (town.cx < x0 - 8 || town.cx > x1 + 8 || town.cy < y0 - 8 || town.cy > y1 + 8) continue;
      _drawBuilding(canvas, assets.sprites['tierarztpraxis']!, (town.cx - 4) * tileSize, (town.cy - 4) * tileSize);
      _drawBuilding(canvas, assets.sprites['baeckerei']!, (town.cx + 2) * tileSize, (town.cy - 4) * tileSize);

      final tp = TextPainter(
        text: TextSpan(
          text: town.country.name,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            shadows: [Shadow(blurRadius: 3, color: Colors.black)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset((town.cx - 5) * tileSize, (town.cy - 6) * tileSize));
    }
  }

  void _drawBuilding(Canvas canvas, ui.Image sprite, double left, double top) {
    final src = Rect.fromLTWH(0, 0, sprite.width.toDouble(), sprite.height.toDouble());
    canvas.drawImageRect(sprite, src, Rect.fromLTWH(left, top, 3 * tileSize, 3 * tileSize), _paint);
  }

  void _drawPlayer(Canvas canvas) {
    final center = Offset((player.x + 0.5) * tileSize, (player.y + 0.5) * tileSize);
    final tp = TextPainter(
      text: TextSpan(
        text: avatarEmojis[player.avatar],
        style: const TextStyle(fontSize: 26),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant WorldPainter oldDelegate) => true;
}
