import 'dart:math';

import 'package:flutter/material.dart';

/// Die Art der Trefferanimation auf dem Ziel.
enum FxStil { kratzen, biss, stich, schall, spritzer, wirbel, wolke, treffer }

/// Welche Animation zu welcher Attacke passt.
FxStil fxFuer(String attackId) {
  switch (attackId) {
    case 'kratzen':
      return FxStil.kratzen;
    case 'biss':
    case 'nagen':
    case 'giftbiss':
    case 'schnabelhieb':
      return FxStil.biss;
    case 'stich':
      return FxStil.stich;
    case 'schrei':
    case 'warnruf':
      return FxStil.schall;
    case 'spucken':
    case 'flossenschlag':
      return FxStil.spritzer;
    case 'fluegelschlag':
    case 'sturzflug':
    case 'schwanzschlag':
    case 'fluchtsprung':
    case 'schwarmangriff':
      return FxStil.wirbel;
    case 'zischen':
    case 'tintenwolke':
      return FxStil.wolke;
    default:
      return FxStil.treffer;
  }
}

/// Zeichnet die Trefferanimation. t läuft von 0 bis 1.
class AttackFxPainter extends CustomPainter {
  final FxStil stil;
  final double t;
  final Color farbe;

  const AttackFxPainter({required this.stil, required this.t, this.farbe = Colors.white});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final tt = t.clamp(0.0, 1.0);
    final fade = (1 - tt).clamp(0.0, 1.0);
    final wachs = Curves.easeOut.transform(tt);
    final skala = size.shortestSide / 220;
    final linie = Paint()
      ..color = farbe.withOpacity(fade)
      ..strokeWidth = 7 * skala
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final fuellung = Paint()..color = farbe.withOpacity(fade);

    switch (stil) {
      case FxStil.kratzen:
        // Drei Krallenspuren, die über das Ziel ziehen.
        for (var k = -1; k <= 1; k++) {
          final versatz = Offset(k * r * 0.28, k * r * 0.10);
          final start = c + Offset(-r * 0.65, -r * 0.65) + versatz;
          canvas.drawLine(start, start + Offset(r * 1.3 * wachs, r * 1.3 * wachs), linie);
        }
        break;
      case FxStil.biss:
        // Zwei Kiefer klappen zusammen, mit Zähnen.
        final offen = r * (0.75 - 0.55 * wachs);
        final breite = r * 0.85;
        for (final richtung in [-1, 1]) {
          final pfad = Path();
          final y0 = c.dy + richtung * offen;
          pfad.moveTo(c.dx - breite, y0);
          for (var k = 0; k < 4; k++) {
            final x = c.dx - breite + (k + 0.5) * (2 * breite / 4);
            pfad.lineTo(x, y0 - richtung * r * 0.35);
            pfad.lineTo(c.dx - breite + (k + 1) * (2 * breite / 4), y0);
          }
          canvas.drawPath(pfad, fuellung);
        }
        break;
      case FxStil.stich:
        // Drei spitze Stiche von außen nach innen.
        for (var k = 0; k < 3; k++) {
          final winkel = -pi / 4 + k * 0.35;
          final spitze = c + Offset(cos(winkel), sin(winkel)) * r * (0.9 - 0.4 * wachs);
          canvas.drawLine(spitze, c + Offset(cos(winkel), sin(winkel)) * r * 0.25, linie);
        }
        break;
      case FxStil.schall:
        // Schallwellen, die sich ausbreiten.
        for (var k = 1; k <= 3; k++) {
          final radius = r * (0.25 + 0.25 * k) * (0.4 + wachs);
          canvas.drawArc(Rect.fromCircle(center: c, radius: radius), -pi / 3, 2 * pi / 3, false, linie);
        }
        break;
      case FxStil.spritzer:
        // Wassertropfen, die auseinanderfliegen.
        for (var k = 0; k < 6; k++) {
          final winkel = k * pi / 3;
          final pos = c + Offset(cos(winkel), sin(winkel)) * r * (0.2 + 0.7 * wachs);
          canvas.drawCircle(pos, 7 * skala, fuellung);
        }
        break;
      case FxStil.wirbel:
        // Bogen, der um das Ziel herumfegt.
        final start = -pi / 2 + wachs * 2 * pi;
        canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.75), start, pi * 0.9, false, linie);
        canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.5), start + pi, pi * 0.6, false, linie);
        break;
      case FxStil.wolke:
        // Eine Wolke, die sich ausbreitet und verblasst.
        for (var k = 0; k < 4; k++) {
          final winkel = k * pi / 2 + 0.4;
          final pos = c + Offset(cos(winkel), sin(winkel)) * r * 0.35 * wachs;
          canvas.drawCircle(pos, r * (0.25 + 0.2 * wachs), Paint()..color = farbe.withOpacity(0.5 * fade));
        }
        break;
      case FxStil.treffer:
        // Sternförmiger Treffer.
        for (var k = 0; k < 8; k++) {
          final winkel = k * pi / 4;
          canvas.drawLine(
            c + Offset(cos(winkel), sin(winkel)) * r * 0.2,
            c + Offset(cos(winkel), sin(winkel)) * r * (0.2 + 0.7 * wachs),
            linie,
          );
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant AttackFxPainter old) => old.t != t || old.stil != stil || old.farbe != farbe;
}
