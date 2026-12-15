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
  /// Töne und Tierlaute spielen mit, ohne die Hintergrundmusik zu unterbrechen.
  static final _effektKontext = AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build();
  String? _scene;

  /// Szenen: 'karte', 'stadt', 'innenraum', 'kampf'.
  String? _vorher;

  String _datei(String scene) {
    if (scene == 'kampf') return 'kampf_atlas.mp3';
    if (scene == 'karte_a') return 'karte_a.mp3';
    if (scene == 'karte_b') return 'karte_b.mp3';
    if (scene == 'titel') return 'title.mp3';
    if (scene == 'haus') return 'haus.mp3';
    if (scene == 'hoehle') return 'hoehle.mp3';
    if (scene == 'forschung') return 'forschung.mp3';
    return '$scene.ogg';
  }

  /// Zurück zur Musik vor dem Kampf.
  Future<void> zurueck() => setScene(_vorher ?? 'karte_a');

  Future<void> setScene(String scene) async {
    if (_scene == scene) return;
    if (scene == 'kampf') _vorher = _scene;
    _scene = scene;
    try {
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.play(AssetSource('audio/loops/${_datei(scene)}'), volume: 0.5);
    } catch (_) {}
  }

  /// Einmaliger Effekt, z. B. 'treffer', 'fangen', 'heilung', 'menue', 'angeln'.
  Future<void> sfx(String name) async {
    try {
      final player = AudioPlayer();
      await player.setAudioContext(_effektKontext);
      await player.play(AssetSource('audio/sfx/${name.contains('.') ? name : '$name.ogg'}'));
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
      await player.setAudioContext(_effektKontext);
      await player.play(AssetSource('laute/$animalId.ogg'), volume: 0.9);
      player.onPlayerComplete.first.then((_) => player.dispose());
    } catch (_) {
      await sfx('treffer');
    }
  }
}
