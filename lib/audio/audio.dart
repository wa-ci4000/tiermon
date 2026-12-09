import 'package:audioplayers/audioplayers.dart';

/// Tiere mit eigener Aufnahme (assets/laute). Alle anderen spielen den Standard-Treffersound.
const Set<String> _tierlaute = {
  'alpenmurmeltier',
  'alpenschneehuhn',
  'auerhuhn',
  'basstoelpel',
  'biber',
  'bienenfresser',
  'birkhuhn',
  'braunbaer',
  'buckelwal',
  'dachs',
  'eichhoernchen',
  'eisvogel',
  'elch',
  'erdhummel',
  'eurasischer_luchs',
  'gaemse',
  'grauwolf',
  'honigbiene',
  'igel',
  'kegelrobbe',
  'kuckuck',
  'papageitaucher',
  'pottwal',
  'rosaflamingo',
  'rotfuchs',
  'rothirsch',
  'schwertwal',
  'seeadler',
  'seehund',
  'steinadler',
  'teichfrosch',
  'uhu',
  'weisstorch',
  'wiedehopf',
  'wildschwein',
  'wisent',
};

/// Musik pro Szene und kurze Effekte. Fehler beim Abspielen werden ignoriert.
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

  /// Einmaliger Effekt, z. B. 'treffer', 'fangen', 'heilung', 'menue', 'angeln'.
  Future<void> sfx(String name) async {
    try {
      final player = AudioPlayer();
      await player.play(AssetSource('audio/sfx/$name.ogg'));
      player.onPlayerComplete.first.then((_) => player.dispose());
    } catch (_) {}
  }

  /// Tierlaut beim Angriff. Ohne Aufnahme ertönt der Standard-Treffersound.
  Future<void> attack(String animalId) async {
    if (!_tierlaute.contains(animalId)) {
      await sfx('treffer');
      return;
    }
    try {
      final player = AudioPlayer();
      await player.play(AssetSource('laute/$animalId.ogg'), volume: 0.9);
      player.onPlayerComplete.first.then((_) => player.dispose());
    } catch (_) {
      await sfx('treffer');
    }
  }
}
