import 'package:flutter/material.dart';

import 'strip_painter.dart';
import 'tile_assets.dart';

const int _wipeFrames = 14;
const int _wipeCoverFrame = 13;

/// Vollflächige Abdeckung aus dem Übergangsstreifen (Frame 13 ist deckend).
class WipeFrame extends StatelessWidget {
  final int frame;

  const WipeFrame({super.key, required this.frame});

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: CustomPaint(
        painter: StripPainter(TileAssets.instance.strip('kampfbeginn'), 128, 128, frame),
      ),
    );
  }
}

/// Spielt den Wipe ab, wechselt hinter der Abdeckung in den Kampf und blendet die Abdeckung wieder aus.
Future<T?> battleTransition<T>(BuildContext context, Widget Function() buildTarget) async {
  final navigator = Navigator.of(context);
  final overlay = Overlay.of(context);
  final controller = AnimationController(
    vsync: navigator,
    duration: const Duration(milliseconds: _wipeFrames * 55),
  );
  final entry = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: AnimatedBuilder(
        animation: controller,
        builder: (_, __) => WipeFrame(
          frame: (controller.value * _wipeFrames).floor().clamp(0, _wipeCoverFrame).toInt(),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  await controller.forward();
  entry.remove();
  controller.dispose();
  if (!context.mounted) return null;

  return navigator.push<T>(
    PageRouteBuilder<T>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 450),
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => buildTarget(),
      transitionsBuilder: (_, animation, __, child) => Stack(
        fit: StackFit.expand,
        children: [
          FadeTransition(opacity: animation, child: child),
          IgnorePointer(
            child: FadeTransition(
              opacity: ReverseAnimation(animation),
              child: const WipeFrame(frame: _wipeCoverFrame),
            ),
          ),
        ],
      ),
    ),
  );
}
