import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Quellen und Lizenzen aller verwendeten Tierlaute und Grafiken.
class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  Future<Map<String, dynamic>> _load() async =>
      jsonDecode(await rootBundle.loadString('assets/texte/credits.json')) as Map<String, dynamic>;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Quellen & Lizenzen')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _load(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final data = snapshot.data!;
          final laute = (data['tierlaute'] as List<dynamic>).cast<Map<String, dynamic>>();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(data['hinweis'] as String? ?? ''),
              const SizedBox(height: 8),
              Text(data['kartenpaket'] as String? ?? ''),
              const Divider(height: 32),
              const Text('Tierlaute', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              for (final l in laute)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    '${l['tier']}: „${l['titel']}“\n'
                    'Urheber: ${l['urheber']} · ${l['lizenz']}\n'
                    '${l['lizenzlink']}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
