import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../data/game_data.dart';
import '../audio/audio.dart';
import '../widgets/speech.dart';
import '../data/models.dart';
import '../data/texte.dart';
import '../render/transitions.dart';
import '../render/walker.dart';
import '../widgets/toast.dart';
import '../game/city.dart';
import '../game/player_state.dart';
import '../game/rules.dart';
import '../game/world.dart';
import '../widgets/dpad.dart';
import 'battle_screen.dart';
import 'character_screen.dart';
import 'tierdex_screen.dart';
import 'weltkarte_screen.dart';
import 'city_screen.dart';
import '../game/arena.dart';
import '../game/trainer.dart';
import 'settings_screen.dart';
import 'menu_screens.dart';
import 'world_painter.dart';

/// Welche Länder eine Stadtkarte haben. Der Eingang liegt am Startfeld der Stadt im Overworld.
const Map<String, String> cityForCountry = {
  'DE': 'berlin',
  'AT': 'lindenau',
  'CH': 'felsbrueck',
  'NL': 'hafenwiek',
};

class OverworldScreen extends StatefulWidget {
  final GameData data;

  /// startNew: Spielstand ignorieren und mit der Figurenwahl beginnen.
  final bool startNew;

  const OverworldScreen({super.key, required this.data, this.startNew = false});

  @override
  State<OverworldScreen> createState() => _OverworldScreenState();
}

class _OverworldScreenState extends State<OverworldScreen> with TickerProviderStateMixin {
  final _rng = Random();
  late final World _world;
  PlayerState? _player;
  bool _busy = false;
  int _lastRegion = -1;
  String? _zoneLast;
  /// Zeitpunkt des letzten Banners je Ziel, damit es am Rand nicht ständig neu erscheint.
  final Map<String, DateTime> _bannerZuletzt = {};
  String _bannerTitle = '';
  String? _bannerSub;
  int _bannerSerial = 0;
  bool _warNacht = false;
  bool _bannerAktiv = false;
  Timer? _bannerTimer;
  Timer? _nachtTimer;
  Timer? _taktTimer;
  int _lastDoorIdx = 0;
  String _lastDoorLand = 'DE';
  late final AnimationController _fishCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  Offset? _bobber;
  late final SmoothWalker _walker = SmoothWalker(this);
  String _toast = '';
  bool _toastVisible = false;
  Timer? _toastTimer;
  final Map<String, CityMap> _cities = {};

  @override
  void dispose() {
    _fishCtrl.dispose();
    _walker.dispose();
    _toastTimer?.cancel();
    _nachtTimer?.cancel();
    _bannerTimer?.cancel();
    _taktTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _world = World.generate(widget.data.countries, wahrzeichen: widget.data.wahrzeichen);
    _tierhalter = spawnTierhalter(_world);
    _warNacht = istNacht(DateTime.now());
    _taktTimer = Timer.periodic(const Duration(milliseconds: 150), (_) {
      if (mounted && _world.gehegeBereich != null) setState(() {});
    });
    _nachtTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      final n = istNacht(DateTime.now());
      if (n != _warNacht) {
        _warNacht = n;
        if (n) _showBanner('Die Nacht ist angebrochen.');
      }
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Audio.instance.setScene(_musikFuer(_world.startTown.country.code));
      if (mounted && _warNacht) _showBanner('Es ist Nacht.');
    });
    _init();
  }

  Future<void> _init() async {
    for (final entry in cityForCountry.entries) {
      _cities[entry.key] = await CityMap.load(entry.value);
    }
    final saved = widget.startNew ? null : await SaveStore.load(widget.data);
    if (!mounted) return;
    if (saved != null) {
      if (!_world.inBounds(saved.x, saved.y) || !World.isWalkable(_world.tileAt(saved.x, saved.y))) {
        saved.x = _world.startTown.entryX;
        saved.y = _world.startTown.entryY;
      }
      setState(() => _player = saved);
      _lastRegion = _world.regionAt(saved.x, saved.y).index;
      return;
    }
    final choice = await Navigator.of(context).push<CharacterChoice>(
      MaterialPageRoute(builder: (_) => const CharacterScreen(), fullscreenDialog: true),
    );
    if (!mounted) return;
    final player = PlayerState.newGame(
      _world,
      name: choice?.name ?? 'Trainer',
      avatar: choice?.avatar ?? 0,
    );
    setState(() => _player = player);
    _lastRegion = _world.startTown.index;
    await _openIntro(player);
    if (!mounted) return;
    await SaveStore.save(player);
    setState(() {});
  }

  /// Das Gehege zu Beginn: hier wählt man das Starttier. Danach ist es nicht mehr zugänglich.
  Future<void> _openGehege(PlayerState player) async {
    final gehege = await CityMap.load('gehege_start', folder: 'interiors');
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CityScreen(city: gehege, player: player, onStarter: _chooseStarter),
      ),
    );
  }

  /// Starttier aus dem Gehege übernehmen.
  void _chooseStarter(String animalId) {
    final player = _player;
    final species = widget.data.animalById(animalId);
    if (player == null || species == null) return;
    player.party.add(Creature(species: species, level: 5));
    player.caught.add(species.id);
    player.seen.add(species.id);
    SaveStore.save(player);
  }

  /// Kurzes Banner oben: Ländername beim Betreten, Name des Naturgebiets.
  void _showBanner(String title, [String? sub]) {
    _bannerTimer?.cancel();
    setState(() {
      _bannerTitle = title;
      _bannerSub = sub;
      _bannerSerial++;
      _bannerAktiv = true;
    });
    _bannerTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _bannerAktiv = false);
    });
  }

  void _showBannerOnce(String key, String title, [String? sub]) {
    final jetzt = DateTime.now();
    final letzt = _bannerZuletzt[key];
    if (letzt != null && jetzt.difference(letzt) < const Duration(seconds: 25)) return;
    _bannerZuletzt[key] = jetzt;
    _showBanner(title, sub);
  }

  void _showSnack(String text) {
    if (!mounted) return;
    _toastTimer?.cancel();
    setState(() {
      _toast = text;
      _toastVisible = true;
    });
    _toastTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _toastVisible = false);
    });
  }

  /// Ein Schritt. Gibt true zurück, wenn das Halten weiterlaufen darf.
  bool _move(int dx, int dy) {
    final player = _player;
    if (player == null || _busy) return false;
    if (_walker.busy) return true; // Schritt läuft noch: Halten weiterlaufen lassen

    setState(() {
      player.facingX = dx;
      player.facingY = dy;
    });
    final nx = player.x + dx;
    final ny = player.y + dy;
    if (!_world.inBounds(nx, ny)) return false;

    final door = _world.doorAt(nx, ny);
    if (door != null) {
      _lastDoorIdx = _world.indexOf(nx, ny);
      _onDoor(door, _world.regionAt(nx, ny));
      return false;
    }

    final tile = _world.tileAt(nx, ny);
    if (!World.isWalkable(tile)) return false;

    // Ein Tierhalter, der noch nicht besiegt ist, versperrt den Weg und fordert zum Kampf.
    final sperre = _tierhalterAt(nx, ny);
    if (sperre != null) {
      if (!_besiegt(sperre)) {
        if (vonVorne(sperre, player.x, player.y)) {
          _tierhalterAngriff(sperre);
        } else {
          _showSnack('${sperre.name} blockiert den Weg. Tritt von vorne an ihn heran.');
        }
      } else {
        _showSnack('${sperre.name} steht hier. Sprich ihn an, um eine Revanche zu fordern.');
      }
      return false;
    }

    // Grenze: ein Land mit höherer Stufe betritt man erst mit passendem Level.
    final here = _world.regionAt(player.x, player.y);
    final there = _world.regionAt(nx, ny);
    final inNaturgebiet = _world.zones.containsKey(_world.indexOf(nx, ny));
    if (there.index != here.index && there.country.stufe > here.country.stufe && !inNaturgebiet) {
      final need = requiredLead(there.country.stufe);
      if (_teamLevel(player) < need) {
        if (_world.gates.containsKey(_world.indexOf(nx, ny))) {
          _gateTalk(there.country, need);
        } else {
          _showSnack('Die Grenze ist noch gesperrt. Dein stärkstes Tier braucht mindestens Level $need.');
        }
        return false;
      }
    }

    final from = Offset(player.x + 0.5, player.y + 0.5);
    setState(() {
      player.x = nx;
      player.y = ny;
      player.stepFrame = 1 - player.stepFrame;
      if (player.repellentSteps > 0) player.repellentSteps--;
    });
    _walker.step(from, Offset(nx + 0.5, ny + 0.5));

    final region = _world.regionAt(nx, ny);
    player.besucht.add(region.country.code);
    if (region.index != _lastRegion) {
      _lastRegion = region.index;
      _showBannerOnce('land:${region.country.code}', region.country.name);
    }

    if (_tutorialGras && _world.tileAt(nx, ny) == Tile.tall) {
      _tutorialGras = false;
      _grasTutorial();
    }

    final zone = _world.zones[_world.indexOf(nx, ny)];
    if (zone?.name != _zoneLast) {
      _zoneLast = zone?.name;
      if (zone != null) _showBannerOnce('zone:${zone.name}', zone.name, 'Naturgebiet');
    }

    final sign = _world.signs[_world.indexOf(nx, ny)];
    if (sign != null) {
      _showSnack('${sign.name} · ${sign.land}');
    }

    final sichtet = _sichtAngriff(nx, ny);
    if (sichtet != null) {
      _tierhalterAngriff(sichtet);
      return false;
    }

    if (tile == Tile.cave) {
      _enterCave(nx, ny);
      return false;
    }
    if (tile == Tile.tall && player.repellentSteps == 0 && _rng.nextDouble() < tallGrassEncounterChance) {
      _wildEncounter(region.country.code, fishing: false);
      return false;
    }
    return true;
  }

  Future<void> _onActionPressed() async {
    final player = _player;
    if (player == null || _busy) return;
    final fx = player.x + player.facingX;
    final fy = player.y + player.facingY;
    if (_world.inBounds(fx, fy) && (_world.tileAt(fx, fy) == Tile.water || _world.tileAt(fx, fy) == Tile.sea)) {
      await _fish(_world.regionAt(fx, fy).country.code, Offset(fx + 0.5, fy + 0.5));
      return;
    }
    final ft = _tierhalterAt(fx, fy);
    if (ft != null) {
      if (_besiegt(ft)) {
        await _tierhalterRevanche(ft);
      } else if (vonVorne(ft, player.x, player.y)) {
        _tierhalterAngriff(ft);
      } else {
        _showSnack('${ft.name} sieht nur nach vorne. Tritt von vorne an ihn heran.');
      }
      return;
    }

    final town = _world.regionAt(player.x, player.y);
    final city = _cities[town.country.code];
    if (city != null && player.x == town.entryX && player.y == town.entryY) {
      await _openCity(city, player);
      return;
    }
    _showSnack('Hier gibt es nichts zu tun.');
  }

  /// Betritt eine Höhle. Der Ausgang bestimmt, wo man wieder herauskommt: Nord oder Süd.
  bool _tutorialGras = false;
  Offset? _begleiter;
  final Set<DoorKind> _erklaert = {};

  static String _musikFuer(String code) => code.codeUnits.fold(0, (a, b) => a + b) % 2 == 0 ? 'karte_a' : 'karte_b';

  String _erklaerung(DoorKind k) => switch (k) {
        DoorKind.clinic => 'Das ist die Tierarztpraxis. Hier heilst du deine Tiere, wenn sie erschöpft sind.',
        DoorKind.post => 'Die Post. Hier tauschst du Tiere zwischen deinem Team und dem Gehege.',
        DoorKind.shop => 'Der Supermarkt. Netze, Köder und Abwehrspray bekommst du hier.',
        DoorKind.station => 'Der Bahnhof. Von hier reist du schnell zu Ländern, die du schon besucht hast.',
        DoorKind.research => 'Die Forschungsstation. Hier wartet eine Forscherin auf einen Kampf um ihr Abzeichen.',
        DoorKind.gehege => 'Das Tiergehege. Hier wählst du dein erstes Tier. Die Tiere im Auslauf dahinter kannst du fangen.',
        DoorKind.haus => 'Ein Wohnhaus. Hier wohnen Menschen, die dir etwas schenken, erzählen, Attacken beibringen oder dich zum Kampf herausfordern.',
      };

  /// Breitensuche im Land (ohne Engpässe und Naturgebiete).
  ({Map<int, int> dist, Map<int, int> prev}) _suche(int sx, int sy, String land) {
    final start = _world.indexOf(sx, sy);
    final dist = <int, int>{start: 0};
    final prev = <int, int>{};
    final q = <int>[start];
    var h = 0;
    while (h < q.length) {
      final cur = q[h++];
      final x = cur % _world.width;
      final y = cur ~/ _world.width;
      for (final d in const [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
        final nx = x + d[0];
        final ny = y + d[1];
        if (!_world.inBounds(nx, ny)) continue;
        final ni = _world.indexOf(nx, ny);
        if (dist.containsKey(ni)) continue;
        if (!World.isWalkable(_world.tileAt(nx, ny))) continue;
        if (_world.regionAt(nx, ny).country.code != land) continue;
        if (_world.gates.containsKey(ni) || _world.zones.containsKey(ni)) continue;
        dist[ni] = dist[cur]! + 1;
        prev[ni] = cur;
        q.add(ni);
      }
    }
    return (dist: dist, prev: prev);
  }

  /// Nächstgelegene Tür einer Art im Land, die von der Spielerposition aus erreichbar ist.
  int? _naechsteTuer(PlayerState p, DoorKind kind) {
    final land = _world.regionAt(p.x, p.y).country.code;
    final s = _suche(p.x, p.y, land);
    int? best;
    var bestD = 1 << 30;
    _world.doors.forEach((idx, k) {
      if (k != kind) return;
      final x = idx % _world.width;
      final y = idx ~/ _world.width;
      for (final n in const [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
        if (!_world.inBounds(x + n[0], y + n[1])) continue;
        final d = s.dist[_world.indexOf(x + n[0], y + n[1])];
        if (d != null && d < bestD) {
          bestD = d;
          best = idx;
        }
      }
    });
    return best;
  }

  /// Weg zu einer Tür: endet auf dem Feld davor.
  List<(int, int)> _wegZu(PlayerState p, int tuer) {
    final land = _world.regionAt(p.x, p.y).country.code;
    final s = _suche(p.x, p.y, land);
    final start = _world.indexOf(p.x, p.y);
    final tx = tuer % _world.width;
    final ty = tuer ~/ _world.width;
    int? ende;
    var bestD = 1 << 30;
    for (final n in const [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      if (!_world.inBounds(tx + n[0], ty + n[1])) continue;
      final ni = _world.indexOf(tx + n[0], ty + n[1]);
      final d = s.dist[ni];
      if (d != null && d < bestD) {
        bestD = d;
        ende = ni;
      }
    }
    if (ende == null) return [];
    final weg = <(int, int)>[];
    var c = ende;
    while (c != start) {
      weg.add((c % _world.width, c ~/ _world.width));
      c = s.prev[c]!;
    }
    return weg.reversed.toList();
  }

  /// Oma Ilse läuft Schritt für Schritt mit dem Spieler mit.
  Future<void> _laufe(List<(int, int)> weg, PlayerState player) async {
    for (final (nx, ny) in weg) {
      if (!mounted) return;
      final vorher = Offset(player.x + 0.5, player.y + 0.5);
      setState(() {
        _walker.step(vorher, Offset(nx + 0.5, ny + 0.5));
        player.x = nx;
        player.y = ny;
        _begleiter = vorher;
      });
      await Future<void>.delayed(const Duration(milliseconds: 260));
    }
  }

  /// Anfangsszene: Oma Ilse führt den Spieler zu den Gebäuden und zum Gehege.
  Future<void> _introWalk(PlayerState player) async {
    player.zuhauseIdx = _naechsteTuer(player, DoorKind.haus);
    _busy = true;
    if (mounted) setState(() => _begleiter = Offset(player.x + 0.5, player.y + 0.5));
    for (final kind in const [DoorKind.clinic, DoorKind.station, DoorKind.shop, DoorKind.research, DoorKind.post]) {
      final tuer = _naechsteTuer(player, kind);
      if (tuer == null) continue;
      await _laufe(_wegZu(player, tuer), player);
      if (!mounted) return;
      await sprich(context, 'Oma Ilse', _erklaerung(kind));
    }
    if (!mounted) return;
    final gtuer = _naechsteTuer(player, DoorKind.gehege);
    if (gtuer != null) {
      await _laufe(_wegZu(player, gtuer), player);
      if (!mounted) return;
    }
    await sprich(context, 'Oma Ilse', _erklaerung(DoorKind.gehege));
    await _openGehege(player);
    if (!mounted) return;
    await _omaZurueck(player);
    _busy = false;
    _tutorialGras = true;
    if (mounted) setState(() => _begleiter = null);
  }

  /// Nach der Starterwahl geht Oma Ilse zurück in ihr Haus. Dort ist sie ansprechbar.
  Future<void> _omaZurueck(PlayerState player) async {
    final haus = player.zuhauseIdx;
    if (haus == null) return;
    await _laufe(_wegZu(player, haus), player);
    if (!mounted) return;
    setState(() => _begleiter = null);
    await sprich(context, 'Oma Ilse', 'Ich gehe schon mal nach Hause. Besuch mich dort, dann erzähle ich dir mehr!');
  }

  /// Erster Schritt ins hohe Gras: Oma warnt und bietet die Demo an.
  Future<void> _grasTutorial() async {
    final player = _player;
    if (player == null) return;
    setState(() => _begleiter = Offset(player.x + 0.5, player.y + 1.5));
    final ja = await dialogUnten<int>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Oma Ilse'),
        content: TypeText('Pass auf im hohen Gras! Dort leben wilde Tiere. Soll ich dir zeigen, wie man sie fängt?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, 1), child: const Text('Nein danke')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 0), child: const Text('Ja, bitte')),
        ],
      ),
    );
    if (ja == 0) {
      await _demoFang();
    } else {
      await sprich(context, 'Oma Ilse', 'Dann viel Glück! Ich bin im Haus, falls du mich brauchst.');
    }
    if (mounted) setState(() => _begleiter = null);
  }

  /// Demo-Kampf: ein Tier wird mit dem Netz gefangen, es gehört danach nicht zum Team.
  Future<void> _demoFang() async {
    final player = _player;
    if (player == null) return;
    final pool = widget.data.nativeAnimals('DE').where((a) => a.rarity <= 1).toList();
    if (pool.isEmpty) return;
    final tier = pool[_rng.nextInt(pool.length)];
    final wild = Creature(species: tier, level: 2);
    final outcome = await Navigator.of(context).push<BattleOutcome>(
      MaterialPageRoute(
        builder: (_) => BattleScreen(
          player: player,
          data: widget.data,
          wild: wild,
          rng: Random(),
          demo: true,
        ),
      ),
    );
    if (!mounted) return;
    await sprich(
      context,
      'Oma Ilse',
      outcome == BattleOutcome.caught
          ? 'So fängt man Tiere. Das war nur eine Demo, das Tier gehört nicht zu deinem Team.'
          : 'Nicht schlimm. Probier es später noch einmal!',
    );
  }

  /// Tierhalter und das Tier, das gerade auf den Spieler zuläuft.
  List<Tierhalter> _tierhalter = const [];
  String? _alarmId;

  double _nachtAlpha() => istNacht(DateTime.now()) ? 0.42 : 0.0;

  Tierhalter? _tierhalterAt(int x, int y) {
    for (final t in _tierhalter) {
      if (t.x == x && t.y == y) return t;
    }
    return null;
  }

  bool _besiegt(Tierhalter t) => _player?.tierhalterSieg.containsKey(t.id) ?? false;

  /// Ein besiegter Tierhalter fordert erst nach einem Tag wieder zum Kampf.
  bool _revancheBereit(Tierhalter t) {
    final zeit = _player?.tierhalterSieg[t.id];
    if (zeit == null) return true;
    return DateTime.now().millisecondsSinceEpoch - zeit >= const Duration(hours: 24).inMilliseconds;
  }

  Tierhalter? _sichtAngriff(int x, int y) {
    for (final t in _tierhalter) {
      if (!_besiegt(t) && siehtSpieler(t, _world, x, y)) return t;
    }
    return null;
  }

  /// Der Tierhalter sieht den Spieler: Sprechblase, er läuft auf den Spieler zu und fordert zum Kampf.
  Future<void> _tierhalterAngriff(Tierhalter t) async {
    final player = _player;
    if (player == null || _busy) return;
    _busy = true;
    setState(() => _alarmId = t.id);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    for (var schritt = 0; schritt < 30 && (t.x - player.x).abs() + (t.y - player.y).abs() > 1; schritt++) {
      final dx = player.x - t.x;
      final dy = player.y - t.y;
      final bewegeX = dx != 0 && dx.abs() >= dy.abs();
      final nx = t.x + (bewegeX ? dx.sign : 0);
      final ny = t.y + (bewegeX ? 0 : dy.sign);
      if (!mounted) return;
      setState(() {
        t.x = nx;
        t.y = ny;
      });
      await Future<void>.delayed(const Duration(milliseconds: 220));
    }
    if (!mounted) return;
    setState(() => _alarmId = null);
    await _tierhalterGespraech(t, erstmals: true);
    _busy = false;
  }

  /// Ein besiegter Tierhalter, den man anspricht.
  Future<void> _tierhalterRevanche(Tierhalter t) async {
    if (_busy) return;
    _busy = true;
    if (_revancheBereit(t)) {
      await _tierhalterGespraech(t, erstmals: false);
    } else {
      await dialogUnten<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Tierhalter ${t.name}'),
          content: TypeText('Meine Tiere erholen sich noch. Komm morgen wieder!'),
          actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Okay'))],
        ),
      );
    }
    _busy = false;
  }

  Future<void> _tierhalterGespraech(Tierhalter t, {required bool erstmals}) async {
    final kampf = await dialogUnten<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Tierhalter ${t.name}'),
        content: TypeText(
          erstmals
              ? 'Hey, du! Zeig mir, was deine Tiere können!'
              : 'Meine Tiere sind wieder fit. Dieses Mal besiege ich dich!',
        ),
        actions: [
          if (!erstmals) TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Später')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kampf!')),
        ],
      ),
    );
    if (kampf == true) await _tierhalterKampf(t);
  }

  Future<void> _tierhalterKampf(Tierhalter t) async {
    final player = _player;
    final land = widget.data.countryByCode(t.land);
    if (player == null || land == null) return;
    final base = max(2, _teamLevel(player) - 4);
    final team = tierhalterTeam(widget.data, land, base, Random(t.seed));
    if (team.isEmpty) return;
    final outcome = await Navigator.of(context).push<BattleOutcome>(
      MaterialPageRoute(
        builder: (_) => BattleScreen(
          player: player,
          data: widget.data,
          wild: team.first,
          rng: Random(),
          trainerTeam: team,
          trainerName: t.name,
        ),
      ),
    );
    if (!mounted) return;
    if (outcome == BattleOutcome.won) {
      final gewinn = 30 + base * 2;
      player.coins += gewinn;
      player.tierhalterSieg[t.id] = DateTime.now().millisecondsSinceEpoch;
      await SaveStore.save(player);
      setState(() {
        t.x = t.sx;
        t.y = t.sy;
      });
      _showSnack('${t.name} hat verloren. +$gewinn Münzen.');
    } else if (outcome == BattleOutcome.lost) {
      final verlust = player.coins * 3 ~/ 10;
      player.coins -= verlust;
      for (final c in player.party) {
        c.heal();
      }
      final ort = _respawnOrt(player);
      player.x = ort.entryX;
      player.y = ort.entryY;
      _lastRegion = ort.index;
      await SaveStore.save(player);
      _showSnack('${t.name} hat gewonnen. Du verlierst $verlust Münzen.');
    }
  }

  String _uhrzeit() {
    final n = DateTime.now();
    return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
  }

  /// Anfangsszene: Oma Ilse spricht im Haus, dann führt sie zum Gehege.
  Future<void> _openIntro(PlayerState player) async {
    final haus = await CityMap.load('zuhause', folder: 'interiors');
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CityScreen(
          city: haus,
          player: player,
          introSkript: const [
            ('Oma Ilse', 'Da bist du ja, mein Junge! Mein Mann hat dir ein Vermächtnis hinterlassen.'),
            ('Oma Ilse', 'Dein Vater, Professor Anton Weidmann, hat sein Leben den Tieren Europas gewidmet.'),
            ('Oma Ilse', 'Du sollst seine Arbeit fortsetzen. Komm, ich zeige dir das Gehege, dort wählst du dein erstes Tier.'),
          ],
          onIntroDone: () {
            Navigator.of(context).pop();
            _introWalk(player);
          },
        ),
      ),
    );
  }

  /// Haustier-Herausforderung in einem Wohnhaus: wie ein Tierhalterkampf.
  Future<void> _hausDuell(String name) async {
    final player = _player;
    if (player == null) return;
    final t = Tierhalter(
      id: 'haus_$name',
      name: name,
      land: _lastDoorLand,
      seed: name.codeUnits.fold(0, (a, b) => a + b) * 7919,
      x: 0,
      y: 0,
      fx: 0,
      fy: 0,
      sx: 0,
      sy: 0,
    );
    await _tierhalterKampf(t);
  }

  /// Attacken-Lehrer: bringt dem ersten Tier im Team eine Attacke bei, die es sonst nicht lernen kann.
  Future<void> _lehreAttacke() async {
    final player = _player;
    if (player == null || player.party.isEmpty) return;
    final c = player.party.first;
    const preis = 60;
    if (player.coins < preis) {
      _showSnack('Die Lehrerin verlangt $preis Münzen.');
      return;
    }
    final kandidaten = widget.data.attacks.values
        .where((a) => !a.isStatus && !c.species.learnset.any((l) => l.attackId == a.id) && !c.gelernt.contains(a.id))
        .toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    if (kandidaten.isEmpty) {
      _showSnack('${c.displayName} kann nichts mehr lernen.');
      return;
    }
    final neu = kandidaten[c.level % kandidaten.length];
    player.coins -= preis;
    c.gelernt.add(neu.id);
    await SaveStore.save(player);
    if (mounted) setState(() {});
    _showSnack('${c.displayName} hat ${neu.name} gelernt!');
  }

  /// Ort nach einer Niederlage: der zuletzt besuchte Tierarzt, sonst der Startort.
  Town _respawnOrt(PlayerState p) {
    final code = p.heilCode;
    if (code == null) return _world.startTown;
    for (final t in _world.towns) {
      if (t.country.code == code) return t;
    }
    return _world.startTown;
  }

  /// Höhlen-Layouts. Beide Enden eines Höhlensystems nutzen dasselbe Layout.
  static const _hoehlenVarianten = ['hoehle_1', 'hoehle_2', 'hoehle_3', 'hoehle'];

  Future<void> _enterCave(int x, int y) async {
    final player = _player;
    if (player == null || _busy) return;
    _busy = true;
    final idx = _world.indexOf(x, y);
    final gegenstueck = _world.caveLinkPartner[idx] ?? idx;
    final variante = _hoehlenVarianten[min(idx, gegenstueck) % _hoehlenVarianten.length];
    final cave = await CityMap.load(variante, folder: 'interiors');
    if (!mounted) return;
    final startNorth = _world.caveIsB.contains(idx);
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => CityScreen(
          city: cave,
          player: player,
          startNorth: startNorth,
          onWildEncounter: _caveEncounter,
        ),
      ),
    );
    if (!mounted) return;
    _busy = false;
    Audio.instance.setScene(_musikFuer(_world.regionAt(_player?.x ?? 0, _player?.y ?? 0).country.code));
    if (result == 'X' || result == 'Y') {
      final partner = _world.caveLinkPartner[idx] ?? idx;
      final isB = _world.caveIsB.contains(idx);
      // Nordausgang führt zur Seite B, Südausgang zur Seite A.
      final target = result == 'X' ? (isB ? idx : partner) : (isB ? partner : idx);
      final tx = target % _world.width;
      final ty = target ~/ _world.width;
      final dest = _world.regionAt(tx, ty);
      final need = requiredLead(dest.country.stufe);
      if (_teamLevel(player) < need) {
        _showSnack('Der Ausgang führt in ${dest.country.name}. Dort brauchst du mindestens Level $need.');
      } else {
        setState(() {
          player.x = tx;
          player.y = ty;
          _lastRegion = dest.index;
        });
      }
    }
    await SaveStore.save(player);
    setState(() {});
  }

  /// Kampf in der Höhle: nur Höhlentiere.
  Future<void> _caveEncounter() async {
    final player = _player;
    if (player == null) return;
    final healthy = player.party.where((c) => !c.fainted).toList();
    if (healthy.isEmpty) {
      _showSnack('Alle Tiere sind erschöpft! Bring sie zur Tierklinik.');
      return;
    }
    final species = pickWildAnimal(pool: widget.data.hoehlenTiere, rng: _rng);
    if (species == null) return;
    final level = wildLevel(
      stufe: widget.data.countryByCode(_world.regionAt(player.x, player.y).country.code)?.stufe ?? 0,
      leadLevel: healthy.first.level,
      rng: _rng,
    );
    await _startBattle(Creature(species: species, level: level));
  }

  Future<void> _openCity(CityMap city, PlayerState player) async {
    _busy = true;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CityScreen(city: city, player: player)),
    );
    Audio.instance.setScene(_musikFuer(_world.regionAt(_player?.x ?? 0, _player?.y ?? 0).country.code));
    if (!mounted) return;
    _busy = false;
    await SaveStore.save(player);
    setState(() {});
  }

  /// Tür eines Gebäudes: Innenraum (Tierarzt, Post, Supermarkt) oder Bahnhof.
  Future<void> _onDoor(DoorKind kind, Town town) async {
    _lastDoorLand = town.country.code;
    if (kind == DoorKind.gehege) {
      final p = _player;
      if (p != null) await _openGehege(p);
      return;
    }
    if (kind == DoorKind.haus) {
      final code = _player?.zuhauseIdx == _lastDoorIdx ? 'zuhause' : 'haus_${_lastDoorIdx % 4 + 1}';
      await _enterHouse(kind, code);
      return;
    }
    if (kind == DoorKind.station) {
      _openStation(town);
      return;
    }
    await _enterHouse(kind, town.country.code);
  }

  /// Innenraum des Landes öffnen. Die Aktion löst der NPC aus.
  Future<void> _enterHouse(DoorKind kind, String code) async {
    if (kind == DoorKind.clinic) _player?.heilCode = code;
    final player = _player;
    if (player == null || _busy) return;
    _busy = true;
    final id = switch (kind) {
      DoorKind.clinic => 'tierarzt_$code',
      DoorKind.post => 'post_$code',
      DoorKind.research => 'forschung_$code',
      DoorKind.haus => code,
      _ => 'supermarkt',
    };
    final interior = await CityMap.load(id, folder: 'interiors');
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CityScreen(
          city: interior,
          player: player,
          onArena: kind == DoorKind.research ? (name) => _arena(name, code) : null,
          onDuel: kind == DoorKind.haus ? _hausDuell : null,
          onTeach: kind == DoorKind.haus ? _lehreAttacke : null,
          musik: kind == DoorKind.research ? 'forschung' : 'haus',
        ),
      ),
    );
    if (!mounted) return;
    _busy = false;
    Audio.instance.setScene(_musikFuer(_world.regionAt(_player?.x ?? 0, _player?.y ?? 0).country.code));
    await SaveStore.save(player);
    setState(() {});
  }

  /// Forscherin-Kampf. Gewinnt man, erhält man das Forschungsabzeichen des Landes.
  Future<bool> _arena(String trainerName, String code) async {
    final player = _player;
    final land = widget.data.countryByCode(code);
    if (player == null || land == null) return false;
    final team = arenaTeam(widget.data, land);
    if (team.isEmpty) return false;
    final outcome = await Navigator.of(context).push<BattleOutcome>(
      MaterialPageRoute(
        builder: (_) => BattleScreen(
          player: player,
          data: widget.data,
          wild: team.first,
          rng: Random(),
          trainerTeam: team,
          trainerName: trainerName,
        ),
      ),
    );
    if (!mounted) return false;
    if (outcome == BattleOutcome.won) {
      player.badges.add(code);
      await SaveStore.save(player);
      setState(() {});
      return true;
    }
    if (outcome == BattleOutcome.lost) {
      final verlust = player.coins * 3 ~/ 10;
      player.coins -= verlust;
      for (final c in player.party) {
        c.heal();
      }
      await SaveStore.save(player);
      _showSnack('$trainerName hat gewonnen. Du verlierst $verlust Münzen. Deine Tiere wurden versorgt.');
    }
    return false;
  }

  void _showBadges(PlayerState p) {
    dialogUnten<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Forschungsabzeichen ${p.badges.length}/32'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final c in widget.data.countries)
                ListTile(
                  dense: true,
                  leading: Icon(
                    p.badges.contains(c.code) ? Icons.check_circle : Icons.radio_button_unchecked,
                  ),
                  title: Text(c.name),
                ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Schließen'))],
      ),
    );
  }

  /// Engpass-Wächter: schickt Reisende mit zu niedrigem Level zurück.
  void _gateTalk(Country land, int need) {
    dialogUnten<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Grenzwache: ${land.name}'),
        content: TypeText(
          'Halt! Hier kommst du nur mit einem Tier mindestens der Stufe $need weiter.\n\n'
          'Kehr um, trainiere deine Tiere und komm wieder.',
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Verstanden')),
        ],
      ),
    );
  }

  /// Höchstes Level im Team. Maßstab für die Grenzen.
  int _teamLevel(PlayerState p) =>
      p.party.isEmpty ? 1 : p.party.map((c) => c.level).reduce((a, b) => max(a, b));

  /// Bahnhof: Schnellreise zu allen Orten, die man schon zu Fuß erreicht hat.
  void _openStation(Town here) {
    final player = _player;
    if (player == null) return;
    final ziele = widget.data.countries
        .where((c) => c.code != here.country.code && player.besucht.contains(c.code))
        .toList();
    dialogUnten<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Bahnhof – Schnellreise'),
        children: [
          if (ziele.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Du hast noch keine anderen Orte zu Fuß erreicht.'),
            ),
          for (final c in ziele)
            Builder(builder: (_) {
              final need = requiredLead(c.stufe);
              final ok = _teamLevel(player) >= need;
              return SimpleDialogOption(
                onPressed: ok
                    ? () {
                        Navigator.pop(ctx);
                        _travel(c.code);
                      }
                    : null,
                child: Text(ok ? c.name : '${c.name} (gesperrt, Level $need)'),
              );
            }),
        ],
      ),
    );
  }

  /// Zum Ort des Landes reisen (Startpunkt auf dem Stadtplatz).
  void _travel(String code) {
    final player = _player;
    if (player == null) return;
    Town? town;
    for (final t in _world.towns) {
      if (t.country.code == code) {
        town = t;
        break;
      }
    }
    if (town == null) return;
    final dest = town;
    setState(() {
      player.x = dest.entryX;
      player.y = dest.entryY;
      _lastRegion = dest.index;
    });
    SaveStore.save(player);
    _showSnack('Reise nach ${dest.country.name}.');
  }

  /// Angeln am Wasser: die Angel wird ausgeworfen, dann beißt ein Tier an oder nicht.
  Future<void> _fish(String countryCode, Offset target) async {
    if (!(_player?.angel ?? false)) {
      _showSnack('Du brauchst zuerst eine Angel. Die bekommst du als Geschenk in einem Wohnhaus.');
      return;
    }
    final player = _player;
    if (player == null || _busy) return;
    final hasWater = widget.data.nativeAnimals(countryCode).any((a) => a.type == AnimalType.wasser);
    if (!hasWater) {
      _showSnack('Hier gibt es keine heimischen Wassertiere.');
      return;
    }
    _busy = true;
    setState(() => _bobber = target);
    _fishCtrl.repeat(period: const Duration(milliseconds: 1400));
    _showSnack('Du wirfst die Angel aus …');
    await Future<void>.delayed(Duration(milliseconds: 1600 + _rng.nextInt(1400)));
    if (!mounted) return;
    final bite = _rng.nextDouble() < 0.55;
    if (bite) {
      _showSnack('Ein Tier beißt an!');
      await Future<void>.delayed(const Duration(milliseconds: 800));
    }
    if (!mounted) return;
    _fishCtrl.stop();
    setState(() => _bobber = null);
    _busy = false;
    if (!bite) {
      _showSnack('Diesmal hat nichts angebissen.');
      return;
    }
    await _wildEncounter(countryCode, fishing: true);
  }

  /// Begegnung: nur Tiere, die im jeweiligen Land heimisch sind.
  Future<void> _wildEncounter(String countryCode, {required bool fishing}) async {
    final player = _player;
    if (player == null) return;

    // In einem Naturgebiet leben die Tiere beider Länder.
    final zone = _world.zones[_world.indexOf(player.x, player.y)];
    final codes = zone == null ? [countryCode] : [zone.a, zone.b];
    final pool = [for (final c in codes) ...widget.data.nativeAnimals(c)].toSet().where((a) {
      return fishing ? a.type == AnimalType.wasser : a.type != AnimalType.wasser;
    }).toList();

    final species = pickWildAnimal(pool: pool, rng: _rng, nacht: istNacht(DateTime.now()));
    if (species == null) {
      _showSnack(fishing
          ? 'Hier gibt es keine heimischen Wassertiere.'
          : 'Hier gibt es keine heimischen Tiere.');
      return;
    }

    final healthy = player.party.where((c) => !c.fainted).toList();
    if (healthy.isEmpty) {
      _showSnack('Alle Tiere sind erschöpft! Bring sie zur Tierklinik.');
      return;
    }

    final level = wildLevel(
      stufe: widget.data.countryByCode(_world.regionAt(player.x, player.y).country.code)?.stufe ?? 0,
      leadLevel: healthy.first.level,
      rng: _rng,
    );
    await _startBattle(Creature(species: species, level: level));
  }

  Future<void> _startBattle(Creature wild) async {
    final player = _player;
    if (player == null) return;
    _busy = true;
    final outcome = await battleTransition<BattleOutcome>(
      context,
      () => BattleScreen(player: player, data: widget.data, wild: wild, rng: _rng),
    );
    if (!mounted) return;
    _busy = false;
    Audio.instance.setScene(_musikFuer(_world.regionAt(_player?.x ?? 0, _player?.y ?? 0).country.code));

    if (outcome == BattleOutcome.lost) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      final start = _respawnOrt(player);
      final verlust = player.coins * 3 ~/ 10;
      player.coins -= verlust;
      _showSnack('Alle deine Tiere sind kampfunfähig. Du verlierst $verlust Münzen.');
      setState(() {
        for (final c in [...player.party, ...player.box]) {
          c.heal();
        }
        player.x = start.entryX;
        player.y = start.entryY;
      });
      _lastRegion = start.index;
      _showSnack('Alle Tiere wurden in ${start.country.name} versorgt.');
    } else {
      setState(() {});
    }
    await SaveStore.save(player);
  }

  void _showGoal() {
    dialogUnten<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(Texte.hauptzielTitel()),
        content: TypeText(Texte.hauptzielText()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Schließen')),
        ],
      ),
    );
  }

  void _openMenu() {
    final player = _player;
    if (player == null) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.pets),
              title: const Text('Team'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => TeamScreen(player: player)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.menu_book),
              title: const Text('Tierdex'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => TierdexScreen(data: widget.data, player: player)),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: Text('Uhrzeit: ${_uhrzeit()}'),
              subtitle: Text(istNacht(DateTime.now()) ? 'Es ist Nacht' : 'Es ist Tag'),
            ),
            ListTile(
              leading: const Icon(Icons.workspace_premium),
              title: Text('Forschungsabzeichen (${player.badges.length}/32)'),
              onTap: () {
                Navigator.pop(ctx);
                _showBadges(player);
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Einstellungen'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))
                    .then((_) => setState(() {}));
              },
            ),
            ListTile(
              leading: const Icon(Icons.map),
              title: const Text('Weltkarte'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WeltkarteScreen(
                      world: _world,
                      player: player,
                      data: widget.data,
                      teamLevel: _teamLevel(player),
                    ),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.flag),
              title: const Text('Hauptziel'),
              onTap: () {
                Navigator.pop(ctx);
                _showGoal();
              },
            ),
            ListTile(
              leading: const Icon(Icons.save),
              title: const Text('Speichern'),
              onTap: () async {
                Navigator.pop(ctx);
                await SaveStore.save(player);
                _showSnack('Gespeichert.');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    if (player == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final regionName = _world.regionAt(player.x, player.y).country.name;

    return Stack(
      children: [
Scaffold(
      backgroundColor: const Color(0xFF1B3B1F),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: Listenable.merge([_walker.controller, _fishCtrl]),
                builder: (context, _) => CustomPaint(
                  painter: WorldPainter(
                    world: _world,
                    player: player,
                    playerPos: _walker.position(Offset(player.x + 0.5, player.y + 0.5)),
                    bob: _walker.bob,
                    teamLevel: _teamLevel(player),
                    bobber: _bobber,
                    bobT: _fishCtrl.value,
                    trainers: _tierhalter,
                    begleiter: _begleiter,
                    takt: (DateTime.now().millisecondsSinceEpoch % 4000) / 4000,
                    alarmId: _alarmId,
                    nightAlpha: 0,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              right: 72,
              child: _Hud(
                text: '${player.name} · 📍 $regionName\n'
                    '💰 ${player.coins}   🥅 ${player.nets} / ${player.greatNets}   🪱 ${player.bait}'
                    '${player.repellentSteps > 0 ? '   🧴 ${player.repellentSteps}' : ''}',
              ),
            ),
            Positioned(
              top: 84,
              left: 12,
              right: 12,
              child: IgnorePointer(child: ToastBubble(text: _toast, visible: _toastVisible)),
            ),
            if (_bannerAktiv)
              Positioned(
                top: 52,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: _FlyingBanner(key: ValueKey(_bannerSerial), title: _bannerTitle, sub: _bannerSub),
                ),
              ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton.filledTonal(onPressed: _openMenu, icon: const Icon(Icons.menu)),
            ),
            Positioned(left: 12, bottom: 12, child: DPad(onMove: _move)),
            Positioned(
              right: 20,
              bottom: 28,
              child: FilledButton(
                onPressed: _onActionPressed,
                style: FilledButton.styleFrom(minimumSize: const Size(72, 72), shape: const CircleBorder()),
                child: const Text('A', style: TextStyle(fontSize: 22)),
              ),
            ),
          ],
        ),
      ),
    ),
      if (_nachtAlpha() > 0)
        Positioned.fill(
          child: IgnorePointer(
            child: ColoredBox(color: Color.fromRGBO(8, 16, 48, _nachtAlpha())),
          ),
        ),
      ],
    );
  }
}

class _Hud extends StatelessWidget {
  final String text;

  const _Hud({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Banner über die ganze Breite. Nur der Text fliegt: von links ein, kurz mittig, nach rechts aus.
class _FlyingBanner extends StatefulWidget {
  final String title;
  final String? sub;

  const _FlyingBanner({super.key, required this.title, this.sub});

  @override
  State<_FlyingBanner> createState() => _FlyingBannerState();
}

class _FlyingBannerState extends State<_FlyingBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final breite = MediaQuery.of(context).size.width;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xE6263238),
        border: Border(
          top: BorderSide(color: Color(0xFFFFD54F), width: 2),
          bottom: BorderSide(color: Color(0xFFFFD54F), width: 2),
        ),
      ),
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            final t = _c.value;
            final double dx;
            if (t < 0.3) {
              dx = -breite * (1 - Curves.easeOut.transform(t / 0.3));
            } else if (t < 0.7) {
              dx = 0;
            } else {
              dx = breite * Curves.easeIn.transform((t - 0.7) / 0.3);
            }
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              if (widget.sub != null)
                Text(widget.sub!, style: const TextStyle(color: Color(0xFFFFD54F), fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}
