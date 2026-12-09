import 'package:flutter/material.dart';

/// Kurze Meldung oben im Bildschirm, damit sie nicht über dem Steuerkreuz liegt.
class ToastBubble extends StatelessWidget {
  final String text;
  final bool visible;

  const ToastBubble({super.key, required this.text, required this.visible});

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 200),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(12)),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
        ),
      ),
    );
  }
}
