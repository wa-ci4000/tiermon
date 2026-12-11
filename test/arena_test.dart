import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/data/models.dart';

void main() {
  test('Ein Tier steigt nach ein bis zwei typischen Kämpfen auf', () {
    // Typischer Gegner auf früher Stufe: Stufe 3, Seltenheit 1 (Start-Gebiet).
    final gain = xpGainFor(3, 1);
    expect(gain * 2, greaterThanOrEqualTo(xpForLevel(5)));
  });

  test('Höhere Level brauchen mehr Erfahrung, aber nicht unverhältnismäßig', () {
    expect(xpForLevel(10), greaterThan(xpForLevel(5)));
    // Auf Stufe 10 besiegt man Gegner von etwa Stufe 9 in zwei bis drei Kämpfen.
    expect(xpForLevel(10) / xpGainFor(9, 2), lessThan(3.5));
  });
}
