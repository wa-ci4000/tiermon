import 'package:flutter/material.dart';

import '../game/player_state.dart';
import '../widgets/tile_widgets.dart';

class CharacterChoice {
  final String name;
  final int avatar;

  const CharacterChoice(this.name, this.avatar);
}

/// Erster Start: Name und Figur wählen.
class CharacterScreen extends StatefulWidget {
  const CharacterScreen({super.key});

  @override
  State<CharacterScreen> createState() => _CharacterScreenState();
}

class _CharacterScreenState extends State<CharacterScreen> {
  final _controller = TextEditingController();
  int _avatar = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _controller.text.trim();
    return Scaffold(
      appBar: AppBar(title: const Text('Dein Charakter')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Wie heißt du?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _controller,
              maxLength: 12,
              decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Name'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 20),
            const Text('Wähle deine Figur', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < avatarCount; i++)
                  GestureDetector(
                    onTap: () => setState(() => _avatar = i),
                    child: Container(
                      width: 80,
                      height: 80,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.all(
                          width: 3,
                          color: i == _avatar ? Colors.green : Colors.grey,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: FigurePreview(sheet: 'figur${i + 1}', size: 64),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            FilledButton(
              onPressed: name.isEmpty
                  ? null
                  : () => Navigator.pop(context, CharacterChoice(name, _avatar)),
              child: const Text('Weiter'),
            ),
          ],
        ),
      ),
    );
  }
}
