import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Jedes Wahrzeichen aus wahrzeichen.json hat eine Bilddatei', () {
    final data = jsonDecode(File('assets/data/wahrzeichen.json').readAsStringSync()) as Map<String, dynamic>;
    for (final entry in data.entries) {
      for (final w in entry.value as List<dynamic>) {
        final datei = (w as Map<String, dynamic>)['datei'] as String;
        expect(File('assets/sprites/$datei').existsSync(), isTrue, reason: '${entry.key}: $datei');
      }
    }
  });

  test('Jedes Land hat mindestens ein Wahrzeichen', () {
    final data = jsonDecode(File('assets/data/wahrzeichen.json').readAsStringSync()) as Map<String, dynamic>;
    final countries = jsonDecode(File('assets/data/countries.json').readAsStringSync()) as List<dynamic>;
    for (final c in countries) {
      final code = (c as Map<String, dynamic>)['code'] as String;
      expect((data[code] as List<dynamic>?) ?? [], isNotEmpty, reason: code);
    }
  });

  test('Jedes Tier hat Front-Bild und Front-Angriff', () {
    final animals = jsonDecode(File('assets/data/animals.json').readAsStringSync()) as List<dynamic>;
    for (final a in animals) {
      final id = (a as Map<String, dynamic>)['id'] as String;
      expect(File('assets/kampf/front/$id.png').existsSync(), isTrue, reason: 'front $id');
      expect(File('assets/kampf/front/${id}_angriff.png').existsSync(), isTrue, reason: 'front_angriff $id');
      expect(File('assets/kampf/back/$id.png').existsSync(), isTrue, reason: 'back $id');
    }
  });
}
