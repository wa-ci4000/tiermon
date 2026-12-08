import 'package:flutter_test/flutter_test.dart';
import 'package:tiermon/game/player_state.dart';
import 'package:tiermon/screens/lexikon_screen.dart';

PlayerState _player({Set<String> caught = const {}, Set<String> seen = const {}}) => PlayerState(
      name: 'Test',
      avatar: 0,
      x: 0,
      y: 0,
      party: [],
      box: [],
      coins: 0,
      nets: 0,
      greatNets: 0,
      caught: {...caught},
      seen: {...seen},
    );

void main() {
  test('Lexikon-Status: gefangen, begegnet, unbekannt', () {
    final p = _player(caught: {'elch'}, seen: {'elch', 'wolf'});
    expect(dexStatus(p, 'elch'), DexStatus.caught);
    expect(dexStatus(p, 'wolf'), DexStatus.seen);
    expect(dexStatus(p, 'krake'), DexStatus.unknown);
  });

  test('Ein gefangenes Tier gilt auch dann als gefangen, wenn es nicht in seen steht', () {
    final p = _player(caught: {'elch'});
    expect(dexStatus(p, 'elch'), DexStatus.caught);
  });
}
