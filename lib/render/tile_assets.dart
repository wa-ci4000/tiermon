import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Lädt Atlanten, Kachel-Koordinaten, Figuren-Bögen, Effekt-Streifen und Gebäude-Sprites einmal beim Start.
class TileAssets {
  static TileAssets? _instance;

  static TileAssets get instance => _instance!;

  final Map<String, ui.Image> atlases;
  final Map<String, _Entry> tiles;
  final Map<String, ui.Image> sheets;
  final Map<String, ui.Image> strips;
  final Map<String, ui.Image> sprites;
  final Map<String, ui.Image> wahrzeichen;

  TileAssets._(this.atlases, this.tiles, this.sheets, this.strips, this.sprites, this.wahrzeichen);

  static const _sheetNames = [
    'figur1', 'figur2', 'figur3', 'figur4', 'dr_lena', 'greta', 'mila', 'oma_ilse', 'kurier',
    'passant_1', 'passant_2', 'passant_3', 'passant_4', 'passant_5', 'passant_6', 'passant_7', 'passant_8',
  ];

  /// Wohnhaus-Varianten für die Stadtviertel.
  static const _hausDateien = [
    'wohnhaus_satteldach_rot.png', 'wohnhaus_satteldach_gruen.png', 'wohnhaus_satteldach_grau.png',
    'wohnhaus_walmdach_braun.png', 'wohnhaus_flachdach_gruen.png', 'wohnhaus_eck_rot.png',
    'wohnhaus_eck_braun.png', 'wohnhaus_flachdach_braun.png',
  ];

  static const _stripNames = ['kampfbeginn', 'netzwurf', 'koeder', 'abwehrspray'];
  static const _buildingSprites = ['tierarztpraxis', 'tierarztpraxis_top', 'supermarkt', 'supermarkt_top', 'baeckerei', 'postfiliale', 'postfiliale_top', 'bahnhof_top', 'forschungsstation_top', 'wohnhaus'];

  static Future<void> load() async {
    if (_instance != null) return;
    final raw = jsonDecode(await rootBundle.loadString('assets/karte/kacheln.json'))
        as Map<String, dynamic>;
    final tiles = <String, _Entry>{};
    final atlasFiles = <String>{};
    for (final e in raw.entries) {
      final v = e.value as Map<String, dynamic>;
      final atlas = (v['atlas'] as String).split('/').last.replaceAll('.png', '');
      atlasFiles.add(atlas);
      tiles[e.key] = _Entry(
        atlas,
        Rect.fromLTWH((v['x'] as int).toDouble(), (v['y'] as int).toDouble(),
            (v['w'] as int).toDouble(), (v['h'] as int).toDouble()),
      );
    }
    final atlases = <String, ui.Image>{};
    for (final a in atlasFiles) {
      atlases[a] = await _decode('assets/karte/$a.png');
    }
    final sheets = <String, ui.Image>{};
    for (final s in _sheetNames) {
      sheets[s] = await _decode('assets/figuren/$s.png');
    }
    final strips = <String, ui.Image>{};
    for (final s in _stripNames) {
      strips[s] = await _decode('assets/kampf/effekte/$s.png');
    }
    final sprites = <String, ui.Image>{};
    for (final s in _buildingSprites) {
      sprites[s] = await _decode('assets/sprites/buildings/$s.png');
    }
    for (var v = 0; v < _hausDateien.length; v++) {
      sprites['haus_$v'] = await _decode('assets/sprites/buildings/${_hausDateien[v]}');
    }
    for (final id in const ['igel', 'rotfuchs', 'eichhoernchen', 'uhu', 'dachs']) {
      sprites['tier_$id'] = await _decode('assets/kampf/front/$id.png');
    }
    final wz = jsonDecode(await rootBundle.loadString('assets/data/wahrzeichen.json')) as Map<String, dynamic>;
    final wahrzeichen = <String, ui.Image>{};
    for (final land in wz.values) {
      for (final w in land as List<dynamic>) {
        final datei = (w as Map<String, dynamic>)['datei'] as String;
        wahrzeichen[datei] = await _decode('assets/sprites/$datei');
      }
    }
    _instance = TileAssets._(atlases, tiles, sheets, strips, sprites, wahrzeichen);
  }

  static Future<ui.Image> _decode(String asset) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    return frame.image;
  }

  /// Zeichnet eine benannte Kachel (z. B. 'wiese_1' oder 'items/fangnetz') in das Zielrechteck.
  void drawTile(Canvas canvas, String name, Rect dst, Paint paint) {
    final e = tiles[name];
    if (e == null) {
      // Unbekannter Name: stattdessen Wiese, nie eine Fehlfarbe.
      if (name != 'wiese_1') drawTile(canvas, 'wiese_1', dst, paint);
      return;
    }
    canvas.drawImageRect(atlases[e.atlas]!, e.rect, dst, paint);
  }

  /// Zeichnet ein Feld (col, row) eines Figurenbogens mit 32er-Raster.
  void drawSheetFrame(Canvas canvas, String sheet, int col, int row, Rect dst, Paint paint) {
    final img = sheets[sheet];
    if (img == null) return;
    final src = Rect.fromLTWH(col * 32.0, row * 32.0, 32, 32);
    canvas.drawImageRect(img, src, dst, paint);
  }

  /// Streifen für Effekte: kampfbeginn, netzwurf, koeder, abwehrspray.
  ui.Image strip(String name) => strips[name]!;
}

class _Entry {
  final String atlas;
  final Rect rect;

  const _Entry(this.atlas, this.rect);
}

/// Reihen eines Figurenbogens: vorne, hinten, links, rechts.
int sheetRowFor({required int dx, required int dy}) {
  if (dx < 0) return 2;
  if (dx > 0) return 3;
  if (dy < 0) return 1;
  return 0;
}
