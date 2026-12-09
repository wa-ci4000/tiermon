import 'package:flutter/material.dart';

import '../data/models.dart';

/// Zeigt das Tier von vorne aus dem Kampf-Set (kampf/front). Fällt auf das Emoji zurück.
class AnimalSprite extends StatelessWidget {
  final Animal animal;
  final double size;

  const AnimalSprite({super.key, required this.animal, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/kampf/front/${animal.id}.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.none,
      errorBuilder: (context, error, stackTrace) => SizedBox(
        width: size,
        height: size,
        child: Center(child: Text(animal.emoji, style: TextStyle(fontSize: size * 0.6))),
      ),
    );
  }
}
