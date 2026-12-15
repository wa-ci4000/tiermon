import 'dart:math';

import 'package:flutter/material.dart';

import '../audio/audio.dart';
import '../data/game_data.dart';
import '../game/player_state.dart';
import 'credits_screen.dart';
import 'intro_screen.dart';
import 'overworld_screen.dart';

/// Startbildschirm. Kindgerecht animiert: hüpfende Tiere, pulsierende Schaltflächen.
class TitleScreen extends StatefulWidget {
  final GameData data;

  const TitleScreen({super.key, required this.data});

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  static const _tiere = ['🦔', '🦊', '🐿️', '🦉'];

  @override
  void initState() {
    super.initState();
    Audio.instance.setScene('titel');
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _start(BuildContext context, {required bool startNew}) async {
    Audio.instance.setScene('titel');
    if (startNew) {
      final done = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const IntroScreen()),
      );
      if (done != true || !context.mounted) return;
    }
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => OverworldScreen(data: widget.data, startNew: startNew)),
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
          // Hüpfende Tiere über dem Titel
          Positioned(
            left: 0,
            right: 0,
            top: 120,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _tiere.length; i++)
                      Transform.translate(
                        offset: Offset(0, -18 * sin(pi * (_c.value + i * 0.25))),
                        child: Text(_tiere[i], style: const TextStyle(fontSize: 42)),
                      ),
                  ],
                );
              },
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
                return AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final pulse = 1 + 0.04 * sin(pi * _c.value);
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (hasSave) ...[
                          Transform.scale(
                            scale: pulse,
                            child: FilledButton(
                              onPressed: () => _start(context, startNew: false),
                              child: const Text('Weiter'),
                            ),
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
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
