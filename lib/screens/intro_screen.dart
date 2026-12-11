import 'dart:convert';

import 'package:flutter/material.dart';

import '../game/settings.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Einleitung „Das Vermächtnis“: Seiten erscheinen Buchstabe für Buchstabe.
/// Tippen zeigt den ganzen Text, ein zweiter Tipp blättert weiter.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> with TickerProviderStateMixin {
  late final AnimationController _typing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..addListener(() => setState(() {}));
  late final AnimationController _backdrop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..forward();

  String _title = '';
  List<String> _pages = [];
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = jsonDecode(await rootBundle.loadString('assets/texte/intro.json')) as Map<String, dynamic>;
    final pages = [
      for (final p in data['seiten'] as List<dynamic>) (p as Map<String, dynamic>)['text'] as String,
    ];
    if (!mounted) return;
    setState(() {
      _title = data['titel'] as String? ?? '';
      _pages = pages;
    });
    _startPage();
  }

  void _startPage() {
    if (_pages.isEmpty) return;
    _typing.duration = Duration(milliseconds: (35 * _pages[_index].length / GameSettings.textSpeed).round());
    _typing.forward(from: 0);
  }

  void _tap() {
    if (_pages.isEmpty) return;
    if (_typing.isAnimating) {
      _typing.stop();
      _typing.value = 1;
      setState(() {});
      return;
    }
    if (_index >= _pages.length - 1) {
      Navigator.pop(context, true);
      return;
    }
    setState(() => _index++);
    _startPage();
  }

  @override
  void dispose() {
    _typing.dispose();
    _backdrop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _pages.isEmpty ? '' : _pages[_index];
    final count = (text.length * _typing.value).floor().clamp(0, text.length).toInt();
    final shown = text.substring(0, count);

    return GestureDetector(
      onTap: _tap,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            FadeTransition(
              opacity: _backdrop,
              child: Image.asset('assets/app/startbildschirm.png', fit: BoxFit.cover, filterQuality: FilterQuality.none),
            ),
            Container(color: const Color(0xCC000000)),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FadeTransition(
                      opacity: _backdrop,
                      child: Text(
                        _title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.amberAccent, fontSize: 26, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const Spacer(),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      child: Text(
                        shown,
                        key: ValueKey(_index),
                        style: const TextStyle(color: Colors.white, fontSize: 20, height: 1.45),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _pages.length; i++)
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i <= _index ? Colors.amberAccent : Colors.white24,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _index >= _pages.length - 1 && !_typing.isAnimating
                          ? 'Tippen, um zu beginnen'
                          : 'Tippen zum Weiterlesen',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white54),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
