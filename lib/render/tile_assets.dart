import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

/// Quellrechtecke im Kachel-Atlas (8 Kacheln à 32 × 32 Pixel).
const Map<String, Rect> atlasRects = {
  'gras': Rect.fromLTWH(0, 0, 32, 32),
  'hohes_gras': Rect.fromLTWH(32, 0, 32, 32),
  'weg': Rect.fromLTWH(64, 0, 32, 32),
  'zaun': Rect.fromLTWH(96, 0, 32, 32),
  'wasser': Rect.fromLTWH(128, 0, 32, 32),
  'felsen': Rect.fromLTWH(160, 0, 32, 32),
  'baum': Rect.fromLTWH(192, 0, 32, 32),
  'hoehle': Rect.fromLTWH(224, 0, 32, 32),
};

/// Gebäude-Sprites, die in der Overworld und in den Städten verwendet werden.
const List<String> buildingSpriteNames = [
  'tierarztpraxis',
  'postfiliale',
  'baeckerei',
  'wohnhaus',
  'rathaus',
  'bibliothek',
];

/// Alle Bildressourcen für die Kartenzeichnung. Wird einmal beim Start geladen.
class TileAssets {
  static TileAssets? _instance;

  static TileAssets get instance => _instance!;

  final ui.Image atlas;
  final Map<String, ui.Image> sprites;

  TileAssets._(this.atlas, this.sprites);

  static Future<void> load() async {
    if (_instance != null) return;
    final atlas = await _decode('assets/tiles/terrain-32.png');
    final sprites = <String, ui.Image>{};
    for (final name in buildingSpriteNames) {
      sprites[name] = await _decode('assets/sprites/buildings/$name.png');
    }
    _instance = TileAssets._(atlas, sprites);
  }

  static Future<ui.Image> _decode(String asset) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return frame.image;
  }
}

/// Zeichnet eine benannte Kachel aus dem Atlas in das Zielrechteck.
void drawAtlasTile(Canvas canvas, String name, Rect dst, Paint paint) {
  final a = TileAssets.instance;
  canvas.drawImageRect(a.atlas, atlasRects[name]!, dst, paint);
}
