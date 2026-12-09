import 'package:flutter/material.dart';

import '../audio/audio.dart';
import '../data/game_data.dart';
import '../game/player_state.dart';
import 'credits_screen.dart';
import 'intro_screen.dart';
import 'overworld_screen.dart';

/// Startbildschirm. Ein neues Spiel beginnt mit der Einleitung.
class TitleScreen extends StatelessWidget {
  final GameData data;

  const TitleScreen({super.key, required this.data});

  Future<void> _start(BuildContext context, {required bool startNew}) async {
    Audio.instance.setScene('karte');
    if (startNew) {
      final done = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const IntroScreen()),
      );
      if (done != true || !context.mounted) return;
    }
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => OverworldScreen(data: data, startNew: startNew)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/app/startbildschirm.png',
              fit: BoxFit.cover,
              filterQuality: FilterQuality.none,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 48,
            child: FutureBuilder<bool>(
              future: SaveStore.hasSave(),
              builder: (context, snapshot) {
                final hasSave = snapshot.data ?? false;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasSave) ...[
                      FilledButton(
                        onPressed: () => _start(context, startNew: false),
                        child: const Text('Weiter'),
                      ),
                      const SizedBox(height: 12),
                    ],
                    FilledButton.tonal(
                      onPressed: () => _start(context, startNew: true),
                      child: const Text('Neues Spiel'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CreditsScreen()),
                      ),
                      child: const Text('Quellen & Lizenzen'),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
