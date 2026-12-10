import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/game/rules.dart';

void main() {
  test('Mindest-Level steigt mit der Länderstufe', () {
    for (var s = 0; s < 4; s++) {
      expect(requiredLead(s + 1), greaterThan(requiredLead(s)));
    }
  });

  test('Wilde Tiere sind nie stärker als das führende Tier', () {
    final rng = Random(3);
    for (var stufe = 0; stufe <= 4; stufe++) {
      for (var lead = 2; lead <= 40; lead++) {
        for (var i = 0; i < 50; i++) {
          final level = wildLevel(stufe: stufe, leadLevel: lead, rng: rng);
          expect(level, anyOf(lessThan(lead), equals(2)), reason: 'Stufe $stufe, Führung $lead');
        }
      }
    }
  });
}
