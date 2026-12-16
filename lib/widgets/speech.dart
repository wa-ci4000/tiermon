import 'dart:async';

import 'package:flutter/material.dart';

import '../game/settings.dart';

/// Gesprochener Text, Buchstabe für Buchstabe.
class TypeText extends StatefulWidget {
  final String text;
  final TextStyle? style;

  const TypeText(this.text, {super.key, this.style});

  @override
  State<TypeText> createState() => _TypeTextState();
}

class _TypeTextState extends State<TypeText> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.text.length * 35 / GameSettings.textSpeed).round().clamp(300, 8000).toInt()),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final n = (widget.text.length * _c.value).floor().clamp(0, widget.text.length).toInt();
        return Text(widget.text.substring(0, n), style: widget.style);
      },
    );
  }
}

/// Teilt einen Text in Seiten mit höchstens zwei Zeilen.
List<String> _seiten(String text, double breite) {
  const style = TextStyle(fontSize: 18, height: 1.35);
  bool passt(String t) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 2,
    )..layout(maxWidth: breite);
    return !tp.didExceedMaxLines;
  }

  final seiten = <String>[];
  var aktuell = '';
  for (final w in text.split(' ')) {
    final kandidat = aktuell.isEmpty ? w : '$aktuell $w';
    if (passt(kandidat)) {
      aktuell = kandidat;
    } else {
      if (aktuell.isNotEmpty) seiten.add(aktuell);
      aktuell = w;
    }
  }
  if (aktuell.isNotEmpty) seiten.add(aktuell);
  return seiten;
}

/// Steuerung des Dialogs durch die Knöpfe des Bildschirms: A, Hoch, Runter.
class Dialogo {
  static _DialogoZustand? _zustand;

  static bool get aktiv => _zustand != null;
  static void a() => _zustand?._a();
  static void auf() => _zustand?._navigiere(-1);
  static void ab() => _zustand?._navigiere(1);
}

class _Anzeige extends StatefulWidget {
  final String? name;
  final String text;
  final List<String>? optionen;
  final bool letzte;
  final void Function(int? wert) fertig;
  final bool rechts;

  const _Anzeige({required this.name, required this.text, required this.optionen, required this.letzte, required this.fertig, this.rechts = false});

  @override
  State<_Anzeige> createState() => _DialogoZustand();
}

class _DialogoZustand extends State<_Anzeige> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.text.length * 35 / GameSettings.textSpeed).round().clamp(300, 8000).toInt()),
  )..forward();
  int _auswahl = 0;

  @override
  void initState() {
    super.initState();
    Dialogo._zustand = this;
    _c.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    if (Dialogo._zustand == this) Dialogo._zustand = null;
    _c.dispose();
    super.dispose();
  }

  /// A-Taste: erst den Text vollständig zeigen, dann weiter bzw. bestätigen.
  void _a() {
    if (_c.value < 1) {
      _c.value = 1;
      return;
    }
    final opt = widget.optionen;
    widget.fertig(opt == null ? null : _auswahl);
  }

  void _navigiere(int d) {
    final opt = widget.optionen;
    if (opt == null || _c.value < 1) return;
    setState(() => _auswahl = (_auswahl + d).clamp(0, opt.length - 1).toInt());
  }

  @override
  Widget build(BuildContext context) {
    final opt = widget.optionen;
    final fertig = _c.value >= 1;
    final zeichen = (widget.text.length * _c.value).floor().clamp(0, widget.text.length).toInt();
    final oben = MediaQuery.of(context).padding.top + kToolbarHeight;
    final breite = MediaQuery.of(context).size.width;
    return Positioned(
      top: oben,
      left: widget.rechts ? null : 0,
      right: widget.rechts ? 8 : 0,
      width: widget.rechts ? breite * 0.5 - 8 : null,
      child: Align(
        alignment: widget.rechts ? Alignment.topRight : Alignment.topCenter,
        child: FractionallySizedBox(
          widthFactor: widget.rechts ? 1.0 : 0.95,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F1E6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF3C3C3C), width: 2),
            ),
            child: Material(
              color: Colors.transparent,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.name != null)
                    Text(widget.name!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  if (widget.name != null) const SizedBox(height: 6),
                  Text(widget.text.substring(0, zeichen), style: const TextStyle(fontSize: 18, height: 1.35)),
                  if (fertig && opt != null) ...[
                    const SizedBox(height: 8),
                    for (var i = 0; i < opt.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: i == _auswahl ? const Color(0xFF3C6E3C) : const Color(0xFFE2DED0),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${i == _auswahl ? '▶ ' : ''}${opt[i]}',
                            style: TextStyle(
                              fontSize: 17,
                              color: i == _auswahl ? Colors.white : Colors.black87,
                              fontWeight: i == _auswahl ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    const Text('Hoch / Runter wählen · A bestätigen', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  ],
                  if (fertig && opt == null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(widget.letzte ? 'A ✓' : 'A ▸', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Zeigt eine Karte oben im Bild. Liefert die gewählte Option oder null.
Future<int?> _zeigeKarte(BuildContext context, {String? name, required String text, List<String>? optionen, bool letzte = true, bool rechts = false}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return Future.value(null);
  final fertig = Completer<int?>();
  late OverlayEntry eintrag;
  eintrag = OverlayEntry(
    builder: (ctx) => _Anzeige(
      name: name,
      text: text,
      optionen: optionen,
      letzte: letzte,
      rechts: rechts,
      fertig: (wert) {
        if (!fertig.isCompleted) fertig.complete(wert);
      },
    ),
  );
  overlay.insert(eintrag);
  return fertig.future.whenComplete(() => eintrag.remove());
}

/// Gesprochener Text oben unter der Kopfzeile, höchstens zwei Zeilen pro Seite, weiter mit A.
Future<void> sprich(BuildContext context, String name, String text) async {
  final breite = MediaQuery.of(context).size.width * 0.95 - 36;
  final seiten = _seiten(text, breite);
  for (var i = 0; i < seiten.length; i++) {
    if (!context.mounted) return;
    await _zeigeKarte(context, name: name, text: seiten[i], letzte: i == seiten.length - 1);
  }
}

/// Auswahl oben im Bild: Hoch/Runter wählen, A bestätigen. Liefert den Index oder null.
Future<int?> frage(BuildContext context, String text, List<String> optionen, {String? name, bool rechts = false}) async {
  if (!context.mounted) return null;
  final breite = (rechts ? MediaQuery.of(context).size.width * 0.5 : MediaQuery.of(context).size.width * 0.95) - 36;
  final seiten = _seiten(text, breite);
  for (var i = 0; i < seiten.length - 1; i++) {
    await _zeigeKarte(context, name: name, text: seiten[i], letzte: false, rechts: rechts);
  }
  return _zeigeKarte(context, name: name, text: seiten.isEmpty ? '' : seiten.last, optionen: optionen, rechts: rechts);
}

/// Dialog unten im Bild für reine Informationen (Listen).
Future<T?> dialogUnten<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Dialog',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (ctx, a1, a2) => Padding(
      padding: EdgeInsets.only(top: MediaQuery.of(ctx).padding.top + kToolbarHeight),
      child: Align(
        alignment: Alignment.topCenter,
        child: FractionallySizedBox(
          widthFactor: 0.95,
          child: Material(color: Colors.transparent, child: builder(ctx)),
        ),
      ),
    ),
    transitionBuilder: (ctx, anim, _, child) => SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero)
          .animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
      child: child,
    ),
  );
}
