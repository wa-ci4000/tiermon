import 'player_state.dart';

/// Ein Artikel im Supermarkt. Die Wirkung steht in [applyItem].
class ShopItem {
  final String id;
  final String name;
  final String emoji;
  final int price;
  final String description;

  /// Name der Kachel im Kartenpaket, z. B. 'items/fangnetz'.
  String get tile => switch (id) {
        'netz5' => 'items/fangnetz',
        'grossnetz3' => 'items/grossnetz',
        'koeder3' => 'items/koeder',
        _ => 'items/abwehrspray',
      };

  const ShopItem({
    required this.id,
    required this.name,
    required this.emoji,
    required this.price,
    required this.description,
  });
}

const List<ShopItem> shopItems = [
  ShopItem(id: 'netz5', name: 'Fangnetze (5er)', emoji: '🥅', price: 20,
      description: 'Normale Netze zum Fangen.'),
  ShopItem(id: 'grossnetz3', name: 'Großnetze (3er)', emoji: '🥅', price: 60,
      description: 'Bessere Netze mit höherer Fangquote.'),
  ShopItem(id: 'koeder3', name: 'Köder (3er)', emoji: '🪱', price: 30,
      description: 'Erhöht die Fangchance des nächsten Netzes um ein Drittel.'),
  ShopItem(id: 'abwehr', name: 'Abwehrspray', emoji: '🧴', price: 50,
      description: 'Verhindert 100 Schritte lang wilde Begegnungen im hohen Gras.'),
];

/// Kauft einen Artikel. Gibt false zurück, wenn das Geld nicht reicht.
bool buyItem(PlayerState player, ShopItem item) {
  if (player.coins < item.price) return false;
  player.coins -= item.price;
  switch (item.id) {
    case 'netz5':
      player.nets += 5;
    case 'grossnetz3':
      player.greatNets += 3;
    case 'koeder3':
      player.bait += 3;
    case 'abwehr':
      player.repellentSteps += 100;
    default:
      player.coins += item.price;
      return false;
  }
  return true;
}
