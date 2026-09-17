import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  static const _splashBackground = Color(0xFFEDF7EF);

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: _splashBackground,
      body: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = reduceMotion ? 1.0 : _controller.value;
              final logoReveal = _easeOutExpo(_interval(t, 0.06, 0.48));
              final logoJump = _jumpValue(_interval(t, 0.48, 0.70));
              final stamp = _stampValue(_interval(t, 0.67, 0.78));
              final impact = _interval(t, 0.73, 0.93);
              final logoOpacity = reduceMotion ? 1.0 : logoReveal;
              final logoScale = reduceMotion ? 1.0 : _lerpDouble(0.8, 1.0, logoReveal) * logoJump.scale;
              final logoDy = reduceMotion ? 0.0 : _lerpDouble(10, 0, logoReveal) + logoJump.dy;
              final blur = reduceMotion ? 0.0 : _lerpDouble(18, 0, logoReveal);
              final shadowOpacity = reduceMotion ? 1.0 : _shadowOpacity(logoReveal, logoJump.phase);
              final shadowScale = reduceMotion ? 0.6 : _shadowScale(logoReveal, logoJump.phase);

              return Stack(
                alignment: Alignment.center,
                children: [
                  if (impact > 0 && impact < 1)
                    Opacity(
                      opacity: (0.5 * (1 - impact)).clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: _lerpDouble(0.5, 9.0, _easeOut(impact)),
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF0E3D2E), width: 2),
                          ),
                        ),
                      ),
                    ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 220,
                        height: 220,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              bottom: 2,
                              child: Opacity(
                                opacity: shadowOpacity.clamp(0.0, 1.0),
                                child: Transform.scale(
                                  scaleX: shadowScale,
                                  child: Container(
                                    width: 110,
                                    height: 20,
                                    decoration: const BoxDecoration(
                                      gradient: RadialGradient(
                                        colors: [
                                          Color(0x590E3D2E),
                                          Color(0x000E3D2E),
                                        ],
                                        stops: [0, 0.72],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Opacity(
                              opacity: logoOpacity.clamp(0.0, 1.0),
                              child: Transform.translate(
                                offset: Offset(0, logoDy),
                                child: Transform.scale(
                                  scale: logoScale,
                                  child: ImageFiltered(
                                    imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                                    child: Image.asset(
                                      'assets/branding/splash_logo.png',
                                      width: 220,
                                      height: 220,
                                      fit: BoxFit.contain,
                                      filterQuality: FilterQuality.high,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 70,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Opacity(
                            opacity: stamp.opacity,
                            child: Transform.scale(
                              scale: stamp.scale,
                              child: RichText(
                                text: const TextSpan(
                                  style: TextStyle(
                                    fontFamily: 'Segoe UI',
                                    color: Color(0xFF0E3D2E),
                                    fontSize: 54,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0,
                                    height: 1,
                                  ),
                                  children: [
                                    TextSpan(text: 'Bet'),
                                    TextSpan(
                                      text: 'Finder',
                                      style: TextStyle(color: Color(0xFF5CB32B)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  double _shadowOpacity(double reveal, double jumpPhase) {
    if (jumpPhase <= 0) return reveal;
    if (jumpPhase <= 0.35) return _lerpDouble(1.0, 0.4, jumpPhase / 0.35);
    if (jumpPhase <= 0.60) return _lerpDouble(0.4, 1.0, (jumpPhase - 0.35) / 0.25);
    if (jumpPhase <= 0.80) return _lerpDouble(1.0, 0.85, (jumpPhase - 0.60) / 0.20);
    return _lerpDouble(0.85, 1.0, (jumpPhase - 0.80) / 0.20);
  }

  double _shadowScale(double reveal, double jumpPhase) {
    if (jumpPhase <= 0) return _lerpDouble(0.4, 0.6, reveal);
    if (jumpPhase <= 0.35) return _lerpDouble(0.6, 0.35, jumpPhase / 0.35);
    if (jumpPhase <= 0.60) return _lerpDouble(0.35, 0.65, (jumpPhase - 0.35) / 0.25);
    if (jumpPhase <= 0.80) return _lerpDouble(0.65, 0.55, (jumpPhase - 0.60) / 0.20);
    return _lerpDouble(0.55, 0.6, (jumpPhase - 0.80) / 0.20);
  }

  _JumpFrame _jumpValue(double p) {
    if (p <= 0) return const _JumpFrame(dy: 0, scale: 1, phase: 0);
    if (p <= 0.35) {
      final k = _easeOutBack(p / 0.35);
      return _JumpFrame(dy: _lerpDouble(0, -26, k), scale: _lerpDouble(1, 1.03, k), phase: p);
    }
    if (p <= 0.60) {
      final k = _easeOut((p - 0.35) / 0.25);
      return _JumpFrame(dy: _lerpDouble(-26, 0, k), scale: _lerpDouble(1.03, 0.98, k), phase: p);
    }
    if (p <= 0.80) {
      final k = _easeOut((p - 0.60) / 0.20);
      return _JumpFrame(dy: _lerpDouble(0, -6, k), scale: _lerpDouble(0.98, 1.01, k), phase: p);
    }
    final k = _easeOut((p - 0.80) / 0.20);
    return _JumpFrame(dy: _lerpDouble(-6, 0, k), scale: _lerpDouble(1.01, 1, k), phase: p);
  }

  _StampFrame _stampValue(double p) {
    if (p <= 0) return const _StampFrame(opacity: 0, scale: 2.2);
    if (p <= 0.60) {
      final k = _easeOut(p / 0.60);
      return _StampFrame(opacity: k, scale: _lerpDouble(2.2, 0.92, k));
    }
    if (p <= 0.78) {
      final k = _easeOut((p - 0.60) / 0.18);
      return _StampFrame(opacity: 1, scale: _lerpDouble(0.92, 1.04, k));
    }
    final k = _easeOut((p - 0.78) / 0.22);
    return _StampFrame(opacity: 1, scale: _lerpDouble(1.04, 1.0, k));
  }
}

class _JumpFrame {
  final double dy;
  final double scale;
  final double phase;

  const _JumpFrame({
    required this.dy,
    required this.scale,
    required this.phase,
  });
}

class _StampFrame {
  final double opacity;
  final double scale;

  const _StampFrame({
    required this.opacity,
    required this.scale,
  });
}

double _interval(double t, double start, double end) {
  if (t <= start) return 0;
  if (t >= end) return 1;
  return ((t - start) / (end - start)).clamp(0.0, 1.0);
}

double _easeOut(double t) {
  return 1 - math.pow(1 - t, 3).toDouble();
}

double _easeOutExpo(double t) {
  if (t >= 1) return 1;
  return 1 - math.pow(2, -10 * t).toDouble();
}

double _easeOutBack(double t) {
  const c1 = 1.70158;
  const c3 = c1 + 1;
  return 1 + c3 * math.pow(t - 1, 3).toDouble() + c1 * math.pow(t - 1, 2).toDouble();
}

double _lerpDouble(double start, double end, double t) {
  return ui.lerpDouble(start, end, t.clamp(0.0, 1.0)) ?? end;
}
