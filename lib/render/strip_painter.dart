import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Zeichnet ein Feld eines horizontalen Streifens (Frames nebeneinander) in die volle Fläche.
class StripPainter extends CustomPainter {
  final ui.Image image;
  final int frameW;
  final int frameH;
  final int frame;

  StripPainter(this.image, this.frameW, this.frameH, this.frame);

  @override
  void paint(Canvas canvas, Size size) {
    final src = Rect.fromLTWH(frame * frameW.toDouble(), 0, frameW.toDouble(), frameH.toDouble());
    canvas.drawImageRect(image, src, Offset.zero & size, Paint()..filterQuality = FilterQuality.none);
  }

  @override
  bool shouldRepaint(covariant StripPainter oldDelegate) =>
      oldDelegate.frame != frame || oldDelegate.image != image;
}
