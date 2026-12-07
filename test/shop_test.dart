import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/data/models.dart';
import 'package:tiermon/game/player_state.dart';
import 'package:tiermon/game/shop.dart';

PlayerState _player({int coins = 50}) => PlayerState(
      name: 'Test',
      avatar: 0,
      x: 0,
      y: 0,
      party: const [],
      box: [],
      coins: coins,
      nets: 0,
      greatNets: 0,
      caught: {},
    );

void main() {
  test('Kauf zieht Münzen ab und gibt Ware', () {
    final p = _player(coins: 50);
    final netz = shopItems.firstWhere((i) => i.id == 'netz5');
    expect(buyItem(p, netz), isTrue);
    expect(p.coins, 50 - netz.price);
    expect(p.nets, 5);
  });

  test('Kauf ohne genug Münzen scheitert und ändert nichts', () {
    final p = _player(coins: 5);
    final gross = shopItems.firstWhere((i) => i.id == 'grossnetz3');
    expect(buyItem(p, gross), isFalse);
    expect(p.coins, 5);
    expect(p.greatNets, 0);
  });

  test('Abwehrspray gibt 100 Schritte Schutz, Köder gibt Vorrat', () {
    final p = _player(coins: 100);
    expect(buyItem(p, shopItems.firstWhere((i) => i.id == 'abwehr')), isTrue);
    expect(p.repellentSteps, 100);
    expect(buyItem(p, shopItems.firstWhere((i) => i.id == 'koeder3')), isTrue);
    expect(p.bait, 3);
  });

  test('Spielstand speichert Name, Figur und Vorräte', () {
    final p = _player()
      ..bait = 2
      ..repellentSteps = 40;
    p.toJson();
    expect(p.toJson()['name'], 'Test');
    expect(p.toJson()['bait'], 2);
    expect(p.toJson()['repellentSteps'], 40);
  });
}
