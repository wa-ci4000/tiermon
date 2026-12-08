import 'package:flutter/material.dart';

import '../render/tile_assets.dart';

/// Zeigt eine Kachel aus dem Kartenpaket als Icon, z. B. für Items im Supermarkt.
class TileIcon extends StatelessWidget {
  final String tile;
  final double size;

  const TileIcon({super.key, required this.tile, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _TileIconPainter(tile),
    );
  }
}

class _TileIconPainter extends CustomPainter {
  final String tile;

  _TileIconPainter(this.tile);

  @override
  void paint(Canvas canvas, Size size) {
    TileAssets.instance.drawTile(
      canvas,
      tile,
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(covariant _TileIconPainter oldDelegate) => oldDelegate.tile != tile;
}

/// Zeigt eine Figur (Laufbogen) in Vorderansicht, z. B. in der Figurenwahl.
class FigurePreview extends StatelessWidget {
  final String sheet;
  final int col;
  final int row;
  final double size;

  const FigurePreview({
    super.key,
    required this.sheet,
    this.col = 0,
    this.row = 0,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _FigurePainter(sheet, col, row),
    );
  }
}

class _FigurePainter extends CustomPainter {
  final String sheet;
  final int col;
  final int row;

  _FigurePainter(this.sheet, this.col, this.row);

  @override
  void paint(Canvas canvas, Size size) {
    TileAssets.instance.drawSheetFrame(
      canvas,
      sheet,
      col,
      row,
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  @override
  bool shouldRepaint(covariant _FigurePainter oldDelegate) =>
      oldDelegate.sheet != sheet || oldDelegate.col != col || oldDelegate.row != row;
}
