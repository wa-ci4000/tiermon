import 'dart:math';

import 'package:flutter/material.dart';

/// Angelszene: Schwimmer wippt, dann beißt ein Tier an oder nicht. Gibt true bei Biss zurück.
class FishingView extends StatefulWidget {
  final Random rng;

  const FishingView({super.key, required this.rng});

  @override
  State<FishingView> createState() => _FishingViewState();
}

class _FishingViewState extends State<FishingView> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  late final bool _bites = widget.rng.nextDouble() < 0.7;
  late final double _biteAt = 0.45 + widget.rng.nextDouble() * 0.25;
  bool _biting = false;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() {
      if (_bites && !_biting && _ctrl.value >= _biteAt) setState(() => _biting = true);
    });
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        Future.delayed(const Duration(milliseconds: 700), () {
          if (mounted) Navigator.pop(context, _bites);
        });
      }
    });
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = _ctrl.value;
    final wobble = sin(t * pi * 2 * 2) * 6 + (_biting ? sin(t * pi * 2 * 12) * 14 : 0);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2B6CB0), Color(0xFF4FA3E0)],
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _biting ? 'Ein Tier beißt an!' : 'Du wirfst die Angel aus …',
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 40),
              Transform.translate(
                offset: Offset(0, wobble),
                child: Column(
                  children: [
                    Container(width: 18, height: 26, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
                    Container(width: 18, height: 18, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: 200,
                height: 6,
                decoration: BoxDecoration(color: Colors.white38, borderRadius: BorderRadius.circular(4)),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: t.clamp(0.0, 1.0),
                  child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4))),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
