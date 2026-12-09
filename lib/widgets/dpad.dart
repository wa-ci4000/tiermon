import 'dart:async';

import 'package:flutter/material.dart';

/// Steuerkreuz. Ein Tippen macht einen Schritt, Gedrückt-Halten läuft weiter,
/// bis die Taste losgelassen wird oder onMove false zurückgibt (z. B. bei Wand, Dialog oder Kampf).
class DPad extends StatefulWidget {
  final bool Function(int dx, int dy) onMove;

  const DPad({super.key, required this.onMove});

  @override
  State<DPad> createState() => _DPadState();
}

class _DPadState extends State<DPad> {
  static const _repeat = Duration(milliseconds: 160);
  Timer? _timer;

  void _start(int dx, int dy) {
    _stop();
    if (!widget.onMove(dx, dy)) return;
    _timer = Timer.periodic(_repeat, (_) {
      if (!mounted || !widget.onMove(dx, dy)) _stop();
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  Widget _button(IconData icon, int dx, int dy) => Listener(
        onPointerDown: (_) => _start(dx, dy),
        onPointerUp: (_) => _stop(),
        onPointerCancel: (_) => _stop(),
        child: Material(
          color: Colors.black45,
          shape: const CircleBorder(),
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
