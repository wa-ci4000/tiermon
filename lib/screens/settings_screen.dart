import 'package:flutter/material.dart';

import '../game/settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Einstellungen')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Textgeschwindigkeit', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text(
            'Gilt für Dialoge im Kampf und für die Einleitung.',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 8),
          for (final entry in GameSettings.textSpeeds.entries)
            RadioListTile<double>(
              title: Text(entry.key),
              value: entry.value,
              groupValue: GameSettings.textSpeed,
              onChanged: (v) async {
                if (v == null) return;
                await GameSettings.setTextSpeed(v);
                if (mounted) setState(() {});
              },
            ),
        ],
      ),
    );
  }
}
