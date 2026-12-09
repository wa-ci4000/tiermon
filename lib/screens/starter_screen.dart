import 'package:flutter/material.dart';

import '../data/models.dart';
import '../widgets/animal_sprite.dart';

/// Startmenü „Willkommen bei Tiermon“: die Starter-Tiere als große Kacheln.
class StarterScreen extends StatelessWidget {
  final List<Animal> options;

  const StarterScreen({super.key, required this.options});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Willkommen bei Tiermon!')),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'Du startest in Deutschland. Wähle dein erstes Tier:',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final a in options)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: _StarterTile(animal: a, onTap: () => Navigator.pop(context, a)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StarterTile extends StatelessWidget {
  final Animal animal;
  final VoidCallback onTap;

  const _StarterTile({required this.animal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final stars = List.generate(animal.rarity, (_) => '★').join();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCFE8B0),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: AnimalSprite(animal: animal, size: 160),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                animal.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              Text('${animalTypeLabel(animal.type)} · $stars'),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: onTap, child: const Text('Wählen')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
