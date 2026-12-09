import 'dart:math';

import 'package:flutter/material.dart';

/// Glättet die Bewegung zwischen zwei Feldern: Die Figur gleitet in 130 ms vom alten zum neuen Feld.
class SmoothWalker {
  final AnimationController controller;
  Offset _from = Offset.zero;
  Offset _to = Offset.zero;

  SmoothWalker(TickerProvider vsync)
      : controller = AnimationController(vsync: vsync, duration: const Duration(milliseconds: 130));

  bool get busy => controller.isAnimating;

  void step(Offset from, Offset to) {
    _from = from;
    _to = to;
    controller.forward(from: 0);
  }

  /// Gezeichnete Position in Kachelkoordinaten (Mitte des Feldes).
  Offset position(Offset logical) => busy ? Offset.lerp(_from, _to, controller.value)! : logical;

  /// Auf- und Abwippen während des Schritts, in Kacheln.
  double get bob => busy ? sin(controller.value * pi) : 0;

  void dispose() => controller.dispose();
}
