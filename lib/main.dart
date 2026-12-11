import 'package:flutter/material.dart';

import 'data/game_data.dart';
import 'data/texte.dart';
import 'game/settings.dart';
import 'render/tile_assets.dart';
import 'screens/title_screen.dart';
import 'screens/overworld_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TileAssets.load();
  await Texte.load();
  await GameSettings.load();
  runApp(const TiermonApp());
}

class TiermonApp extends StatelessWidget {
  const TiermonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tiermon',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2E7D32), useMaterial3: true),
      home: const _Bootstrap(),
    );
  }
}

class _Bootstrap extends StatefulWidget {
  const _Bootstrap();

  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  late final Future<GameData> _data = GameData.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<GameData>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(body: Center(child: Text('Fehler beim Laden: ${snapshot.error}')));
        }
        if (!snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return TitleScreen(data: snapshot.data!);
      },
    );
  }
}
