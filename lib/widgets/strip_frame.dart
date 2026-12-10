import 'package:flutter/material.dart';

/// Zeigt genau einen Frame aus einem horizontalen Sprite-Streifen.
class StripFrame extends StatelessWidget {
  final String asset;
  final int frameW;
  final int frameH;
  final int frames;
  final int frame;
  final double scale;

  const StripFrame({
    super.key,
    required this.asset,
    required this.frameW,
    required this.frameH,
    required this.frames,
    required this.frame,
    this.scale = 1,
  });

  @override
  Widget build(BuildContext context) {
    final w = frameW * scale;
    final h = frameH * scale;
    return SizedBox(
      width: w,
      height: h,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: 0,
          maxWidth: double.infinity,
          minHeight: 0,
          maxHeight: double.infinity,
          child: Transform.translate(
            offset: Offset(-frame * w, 0),
            child: Image.asset(
              asset,
              width: frames * w,
              height: h,
              filterQuality: FilterQuality.none,
              errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
