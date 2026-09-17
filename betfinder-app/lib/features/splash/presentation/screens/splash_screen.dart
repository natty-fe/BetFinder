import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  static const _splashBackground = Color(0xFF0D100B);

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
      body: SizedBox.expand(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.36),
              radius: 0.92,
              colors: [
                Color(0xFF192415),
                Color(0xFF0D100B),
                Color(0xFF050704),
              ],
              stops: [0, 0.58, 1],
            ),
          ),
          child: Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = reduceMotion ? 1.0 : _controller.value;
                final logoDrop = _dropValue(_interval(t, 0.04, 0.56));
                final textSlide = _slideValue(_interval(t, 0.42, 0.82));
                final impact = _interval(t, 0.48, 0.78);
                final logoScale = reduceMotion ? 1.0 : logoDrop.scale;
                final logoDy = reduceMotion ? 0.0 : logoDrop.dy;
                final blur = reduceMotion ? 0.0 : _lerpDouble(10, 0, logoDrop.opacity);
                final shadowOpacity =
                    reduceMotion ? 1.0 : _shadowOpacity(logoDrop.opacity, logoDrop.phase);
                final shadowScale =
                    reduceMotion ? 0.6 : _shadowScale(logoDrop.opacity, logoDrop.phase);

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
                              border: Border.all(
                                color: const Color(0xFF94B900),
                                width: 2,
                              ),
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
                                            Color(0x7094B900),
                                            Color(0x0094B900),
                                          ],
                                          stops: [0, 0.72],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Opacity(
                                opacity: logoDrop.opacity.clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(0, logoDy),
                                  child: Transform.scale(
                                    scale: logoScale,
                                    child: ImageFiltered(
                                      imageFilter: ui.ImageFilter.blur(
                                        sigmaX: blur,
                                        sigmaY: blur,
                                      ),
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
                              opacity: reduceMotion ? 1.0 : textSlide.opacity,
                              child: Transform.translate(
                                offset: Offset(reduceMotion ? 0 : textSlide.dx, 0),
                                child: RichText(
                                  text: const TextSpan(
                                    style: TextStyle(
                                      fontFamily: 'Segoe UI',
                                      color: Color(0xFFFFFFFF),
                                      fontSize: 54,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0,
                                      height: 1,
                                    ),
                                    children: [
                                      TextSpan(text: 'ቤት'),
                                      TextSpan(
                                        text: 'Finder',
                                        style: TextStyle(color: Color(0xFF12C7F4)),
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
      ),
    );
  }

  double _shadowOpacity(double reveal, double dropPhase) {
    if (dropPhase <= 0) return reveal;
    if (dropPhase <= 0.45) return _lerpDouble(0.2, 0.9, dropPhase / 0.45);
    if (dropPhase <= 0.72) return _lerpDouble(0.9, 1.0, (dropPhase - 0.45) / 0.27);
    return 1;
  }

  double _shadowScale(double reveal, double dropPhase) {
    if (dropPhase <= 0) return _lerpDouble(0.35, 0.55, reveal);
    if (dropPhase <= 0.45) return _lerpDouble(0.35, 0.68, dropPhase / 0.45);
    if (dropPhase <= 0.72) return _lerpDouble(0.68, 0.56, (dropPhase - 0.45) / 0.27);
    return _lerpDouble(0.56, 0.6, (dropPhase - 0.72) / 0.28);
  }

  _LogoFrame _dropValue(double p) {
    if (p <= 0) return const _LogoFrame(dy: -360, scale: 0.96, opacity: 0, phase: 0);
    if (p <= 0.72) {
      final k = _easeOutBack(p / 0.72);
      return _LogoFrame(
        dy: _lerpDouble(-360, 8, k),
        scale: _lerpDouble(0.96, 1.03, k),
        opacity: _easeOutExpo(p),
        phase: p,
      );
    }
    final k = _easeOut((p - 0.72) / 0.28);
    return _LogoFrame(
      dy: _lerpDouble(8, 0, k),
      scale: _lerpDouble(1.03, 1, k),
      opacity: 1,
      phase: p,
    );
  }

  _TextFrame _slideValue(double p) {
    if (p <= 0) return const _TextFrame(dx: -120, opacity: 0);
    final k = _easeOutExpo(p);
    return _TextFrame(
      dx: _lerpDouble(-120, 0, k),
      opacity: k,
    );
  }
}

class _LogoFrame {
  final double dy;
  final double scale;
  final double opacity;
  final double phase;

  const _LogoFrame({
    required this.dy,
    required this.scale,
    required this.opacity,
    required this.phase,
  });
}

class _TextFrame {
  final double dx;
  final double opacity;

  const _TextFrame({
    required this.dx,
    required this.opacity,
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
