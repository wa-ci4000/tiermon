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

/// Eine Sprechblase mit einem Namen und einem Text.
Future<void> sprich(BuildContext context, String name, String text) {
  return dialogUnten<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(name),
      content: TypeText(text),
      actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Weiter'))],
    ),
  );
}
