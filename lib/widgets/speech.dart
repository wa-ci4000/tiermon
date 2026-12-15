import 'package:flutter/material.dart';

import '../game/settings.dart';

/// Gesprochener Text, Buchstabe für Buchstabe. Ein Tipp zeigt sofort den ganzen Text.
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
    return GestureDetector(
      onTap: () {
        _c.stop();
        _c.value = 1;
      },
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final n = (widget.text.length * _c.value).floor().clamp(0, widget.text.length).toInt();
          return Text(widget.text.substring(0, n), style: widget.style);
        },
      ),
    );
  }
}

/// Dialog unten im Bild, das Hauptfenster bleibt sichtbar.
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
      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
          .animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
      child: child,
    ),
  );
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

/// Eine Karte mit dem Namen, einem Textblock von höchstens zwei Zeilen und der A-Taste zum Weiterblättern.
class _SpeechCard extends StatelessWidget {
  final String name;
  final String text;
  final bool letzte;
  final VoidCallback onWeiter;

  const _SpeechCard({required this.name, required this.text, required this.letzte, required this.onWeiter});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F1E6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF3C3C3C), width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          TypeText(text, style: const TextStyle(fontSize: 18, height: 1.35)),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: onWeiter,
              child: Text(letzte ? 'A ✓' : 'A ▸'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gesprochener Text oben unter der Kopfzeile, höchstens zwei Zeilen pro Seite.
Future<void> sprich(BuildContext context, String name, String text) async {
  final breite = MediaQuery.of(context).size.width * 0.95 - 36;
  final seiten = _seiten(text, breite);
  for (var i = 0; i < seiten.length; i++) {
    if (!context.mounted) return;
    final letzte = i == seiten.length - 1;
    await dialogUnten<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _SpeechCard(
        name: name,
        text: seiten[i],
        letzte: letzte,
        onWeiter: () => Navigator.pop(ctx),
      ),
    );
  }
}
