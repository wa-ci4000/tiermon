import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../game/player_state.dart';
import '../game/trainer.dart';
import '../game/rules.dart';
import '../game/world.dart';
import '../render/autotile.dart';
import '../render/tile_assets.dart';

/// Zeichnet nur den sichtbaren Ausschnitt der Karte und folgt dem Spieler.
class WorldPainter extends CustomPainter {
  static const double tileSize = 32;

  final World world;
  final PlayerState player;
  /// Gezeichnete Position der Figur in Kacheln (Feldmitte) und Wipp-Höhe.
  final Offset playerPos;
  final double bob;
  /// Angelpunkt auf dem Wasser (Kacheln) und Wellenphase, nur beim Angeln gesetzt.
  final Offset? bobber;
  final double bobT;
  /// Mindest-Level-Prüfung für die Engpässe: Wächter stehen, solange das Team zu niedrig ist.
  final int teamLevel;
  /// Tierhalter auf der Karte, der gerade auf den Spieler zuläuft (Sprechblase), und die Nachtfärbung.
  final List<Tierhalter> trainers;
  final String? alarmId;
  final double nightAlpha;
  /// Position der Begleiterin Oma Ilse (Tutorial), oder null.
  final Offset? begleiter;
  /// Zeitlicher Takt 0..1 für die Bewegung der Tiere im Auslauf.
  final double takt;
  final Paint _paint = Paint()..filterQuality = FilterQuality.none;

  WorldPainter({
    required this.world,
    required this.player,
    required this.playerPos,
    this.bob = 0,
    this.bobber,
    this.bobT = 0,
    this.teamLevel = 0,
    this.trainers = const [],
    this.alarmId,
    this.nightAlpha = 0,
    this.begleiter,
    this.takt = 0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final assets = TileAssets.instance;
    final mapW = world.width * tileSize;
    final mapH = world.height * tileSize;
    final camX = size.width / 2 - playerPos.dx * tileSize;
    final camY = size.height / 2 - playerPos.dy * tileSize;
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
        _drawTile(canvas, assets, x, y);
      }
    }
    _drawTowns(canvas, assets, x0, x1, y0, y1);
    _drawDistrict(canvas, assets, x0, x1, y0, y1);
    _drawPlayer(canvas, assets);
    _drawRod(canvas);
    _drawTrainers(canvas, assets, x0, x1, y0, y1);
    _drawGehege(canvas, assets);
    final oma = begleiter;
    if (oma != null) {
      assets.drawSheetFrame(
        canvas,
        'oma_ilse',
        0,
        sheetRowFor(dx: 0, dy: 1),
        Rect.fromLTWH((oma.dx - 0.5) * tileSize, (oma.dy - 0.5) * tileSize, tileSize, tileSize),
        _paint,
      );
    }

    canvas.restore();
    if (nightAlpha > 0) {
      canvas.drawRect(Offset.zero & size, Paint()..color = Color.fromRGBO(8, 16, 48, nightAlpha));
    }
  }

  Tile? _tileOrNull(int x, int y) => world.inBounds(x, y) ? world.tileAt(x, y) : null;

  bool _isRoad(int x, int y) {
    final t = _tileOrNull(x, y);
    return t == Tile.path || t == Tile.plaza || t == Tile.bridge;
  }

  void _drawTile(Canvas canvas, TileAssets a, int x, int y) {
    final dst = Rect.fromLTWH(x * tileSize, y * tileSize, tileSize, tileSize);
    final t = world.tileAt(x, y);
    final h = cellHash(x, y);

    switch (t) {
      case Tile.grass:
        a.drawTile(canvas, grassName(h), dst, _paint);
      case Tile.tall:
        a.drawTile(canvas, tallGrassName(h), dst, _paint);
      case Tile.path:
        a.drawTile(
          canvas,
          pathName(n: _isRoad(x, y - 1), e: _isRoad(x + 1, y), s: _isRoad(x, y + 1), w: _isRoad(x - 1, y)),
          dst,
          _paint,
        );
      case Tile.plaza:
        a.drawTile(canvas, pavementName(h), dst, _paint);
      case Tile.bridge:
        final horizontal = _isRoad(x - 1, y) || _isRoad(x + 1, y);
        a.drawTile(canvas, horizontal ? 'bruecke_ow' : 'bruecke_ns', dst, _paint);
      case Tile.sea:
        a.drawTile(
          canvas,
          terrainName(
            prefix: 'meer',
            fill: 'meer_wasser',
            same: (dx, dy) => _tileOrNull(x + dx, y + dy) == Tile.sea,
            hash: h,
          ),
          dst,
          _paint,
        );
      case Tile.water:
        a.drawTile(
          canvas,
          terrainName(
            prefix: 'binnenwasser',
            fill: 'binnenwasser_mitte',
            same: (dx, dy) => _tileOrNull(x + dx, y + dy) == Tile.water,
            hash: h,
          ),
          dst,
          _paint,
        );
      case Tile.forest:
        a.drawTile(
          canvas,
          terrainName(
            prefix: 'wald',
            same: (dx, dy) => _tileOrNull(x + dx, y + dy) == Tile.forest,
            hash: h,
          ),
          dst,
          _paint,
        );
      case Tile.tree:
        a.drawTile(canvas, grassName(h), dst, _paint);
        a.drawTile(canvas, 'baum', dst, _paint);
      case Tile.rock:
        a.drawTile(canvas, grassName(h), dst, _paint);
        a.drawTile(canvas, 'felsen', dst, _paint);
      case Tile.cave:
        a.drawTile(canvas, grassName(h), dst, _paint);
        a.drawTile(canvas, 'hoehlenbogen', dst, _paint);
      case Tile.building:
      case Tile.door:
      case Tile.deko:
      case Tile.landmark:
        a.drawTile(canvas, grassName(h), dst, _paint);
      case Tile.sign:
        a.drawTile(canvas, 'weg_gerade_ow', dst, _paint);
        a.drawTile(canvas, 'stadt/stadtschild', dst, _paint);
    }
  }

  /// Gebäude als Pixelgrafik über den Stadtplätzen, dazu der Stadtname.
  void _drawTowns(Canvas canvas, TileAssets assets, int x0, int x1, int y0, int y1) {
    for (final town in world.towns) {
      if (town.cx < x0 - 8 || town.cx > x1 + 8 || town.cy < y0 - 8 || town.cy > y1 + 8) continue;
      for (final sv in World.serviceLayout) {
        final (kind, fx, fy, _, _) = sv;
        final name = switch (kind) {
          DoorKind.clinic => 'tierarztpraxis_top',
          DoorKind.post => 'postfiliale_top',
          DoorKind.station => 'bahnhof_top',
          DoorKind.shop => 'supermarkt_top',
          DoorKind.research => 'forschungsstation_top',
          DoorKind.haus => 'postfiliale_top',
          DoorKind.gehege => 'postfiliale_top',
        };
        final img = assets.sprites[name];
        if (img == null) continue;
        _drawBuilding(canvas, img, (town.cx + fx) * tileSize, (town.cy + fy) * tileSize);
      }

    }
  }

  /// Wohnhäuser, Wahrzeichen und die Wächter an den Engpässen.
  void _drawDistrict(Canvas canvas, TileAssets a, int x0, int x1, int y0, int y1) {
    for (final h in world.dekoHaeuser) {
      final (x, y, v) = h;
      if (x > x1 || x + 3 < x0 || y > y1 || y + 3 < y0) continue;
      final img = a.sprites['haus_$v'];
      if (img == null) continue;
      _drawBuilding(canvas, img, x * tileSize, y * tileSize);
    }
    for (final lm in world.landmarks) {
      if (lm.x > x1 + 2 || lm.x + 4 < x0 || lm.y > y1 + 2 || lm.y + 4 < y0) continue;
      final img = a.wahrzeichen[lm.datei];
      if (img == null) continue;
      final box = Rect.fromLTWH((lm.x - 1) * tileSize, (lm.y - 2) * tileSize, 6 * tileSize, 6 * tileSize);
      final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
      final scale = min(box.width / img.width, box.height / img.height).toDouble();
      final w = img.width * scale;
      final hgt = img.height * scale;
      canvas.drawImageRect(
        img,
        src,
        Rect.fromLTWH(box.center.dx - w / 2, box.bottom - hgt, w, hgt),
        _paint,
      );
    }
    for (final entry in world.gates.entries) {
      final i = entry.key;
      final x = i % world.width;
      final y = i ~/ world.width;
      if (x < x0 || x > x1 || y < y0 || y > y1) continue;
      if (teamLevel >= requiredLead(entry.value)) continue;
      a.drawSheetFrame(
        canvas,
        'passant_${(i % 8) + 1}',
        0,
        0,
        Rect.fromLTWH(x * tileSize, y * tileSize, tileSize, tileSize),
        _paint,
      );
    }
  }

  void _drawBuilding(Canvas canvas, ui.Image sprite, double left, double top) {
    final src = Rect.fromLTWH(0, 0, sprite.width.toDouble(), sprite.height.toDouble());
    canvas.drawImageRect(sprite, src, Rect.fromLTWH(left, top, 3 * tileSize, 3 * tileSize), _paint);
  }

  void _drawTrainers(Canvas canvas, TileAssets a, int x0, int x1, int y0, int y1) {
    for (final t in trainers) {
      if (t.x < x0 - 1 || t.x > x1 + 1 || t.y < y0 - 1 || t.y > y1 + 1) continue;
      final dst = Rect.fromLTWH(t.x * tileSize, (t.y - 0.5) * tileSize, tileSize, tileSize);
      a.drawSheetFrame(
        canvas,
        'passant_${(t.seed % 8) + 1}',
        0,
        sheetRowFor(dx: t.fx, dy: t.fy),
        dst,
        _paint,
      );
      if (alarmId == t.id) {
        final c = Offset((t.x + 0.5) * tileSize, (t.y - 0.9) * tileSize);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: 24, height: 24), const Radius.circular(8)),
          Paint()..color = Colors.white,
        );
        final tp = TextPainter(
          text: const TextSpan(
            text: '!',
            style: TextStyle(color: Colors.red, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  /// Der Auslauf hinter dem Tiergehege: die Tiere laufen darin umher.
  void _drawGehege(Canvas canvas, TileAssets a) {
    final b = world.gehegeBereich;
    if (b == null) return;
    final (x0, y0, x1, y1) = b;
    const tiere = ['igel', 'rotfuchs', 'eichhoernchen', 'uhu', 'dachs'];
    for (var k = 0; k < tiere.length; k++) {
      final img = a.sprites['tier_${tiere[k]}'];
      if (img == null) continue;
      final p = takt + k * 0.2;
      final fx = 0.5 + 0.38 * sin(2 * pi * p);
      final fy = 0.5 + 0.3 * cos(2 * pi * (p * 1.3 + k * 0.37));
      final cx = (x0 + 1.5 + (x1 - x0 - 2.5) * fx) * tileSize;
      final cy = (y0 + 1.5 + (y1 - y0 - 2.5) * fy) * tileSize;
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromCenter(center: Offset(cx, cy), width: tileSize * 1.4, height: tileSize * 1.4),
        _paint,
      );
    }
  }

  void _drawPlayer(Canvas canvas, TileAssets assets) {
    final dst = Rect.fromLTWH(
      (playerPos.dx - 0.5) * tileSize,
      (playerPos.dy - 0.5 - bob * 0.1) * tileSize,
      tileSize,
      tileSize,
    );
    assets.drawSheetFrame(
      canvas,
      'figur${player.avatar + 1}',
      player.stepFrame,
      sheetRowFor(dx: player.facingX, dy: player.facingY),
      dst,
      _paint,
    );
  }

  /// Angel in der Hand und Schwimmer auf dem Wasser.
  void _drawRod(Canvas canvas) {
    final b = bobber;
    if (b == null) return;
    final hand = Offset((playerPos.dx + 0.35) * tileSize, (playerPos.dy - 0.1) * tileSize);
    final tip = Offset(hand.dx + 12, hand.dy - 26);
    final float = Offset(b.dx * tileSize, (b.dy + sin(bobT * pi * 2) * 0.08) * tileSize);
    canvas.drawLine(
      hand,
      tip,
      Paint()
        ..color = const Color(0xFF6B4226)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      tip,
      float,
      Paint()
        ..color = const Color(0xCCFFFFFF)
        ..strokeWidth = 1,
    );
    canvas.drawCircle(float, 4, Paint()..color = const Color(0xFFE53935));
    canvas.drawCircle(float + const Offset(0, 2), 3, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant WorldPainter oldDelegate) => true;
}
