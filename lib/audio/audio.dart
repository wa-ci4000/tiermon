import 'package:audioplayers/audioplayers.dart';

/// Musik pro Szene und kurze Effekte. Fehler beim Abspielen werden ignoriert,
/// damit das Spiel ohne Ton weiterläuft.
class Audio {
  static final Audio instance = Audio._();

  Audio._();

  final AudioPlayer _music = AudioPlayer();
  String? _scene;

  /// Szenen: 'karte', 'stadt', 'innenraum', 'kampf'.
  Future<void> setScene(String scene) async {
    if (_scene == scene) return;
    _scene = scene;
    try {
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.play(AssetSource('audio/loops/$scene.ogg'), volume: 0.5);
    } catch (_) {}
  }

  /// Einmaliger Effekt, z. B. 'schritt', 'treffer', 'fangen', 'heilung', 'menue'.
  Future<void> sfx(String name) async {
    try {
      final player = AudioPlayer();
      await player.play(AssetSource('audio/sfx/$name.ogg'));
      player.onPlayerComplete.first.then((_) => player.dispose());
    } catch (_) {}
  }
}
