import 'package:flutter/material.dart';

/// Steuerkreuz für Laufen. Ruft onMove mit der Richtung (dx, dy) auf.
class DPad extends StatelessWidget {
  final void Function(int dx, int dy) onMove;

  const DPad({super.key, required this.onMove});

  Widget _button(IconData icon, int dx, int dy) => Material(
        color: Colors.black45,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => onMove(dx, dy),
          child: SizedBox(width: 52, height: 52, child: Icon(icon, color: Colors.white)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 156,
      height: 156,
      child: Stack(
        children: [
          Positioned(top: 0, left: 52, child: _button(Icons.keyboard_arrow_up, 0, -1)),
          Positioned(bottom: 0, left: 52, child: _button(Icons.keyboard_arrow_down, 0, 1)),
          Positioned(left: 0, top: 52, child: _button(Icons.keyboard_arrow_left, -1, 0)),
          Positioned(right: 0, top: 52, child: _button(Icons.keyboard_arrow_right, 1, 0)),
        ],
      ),
    );
  }
}
