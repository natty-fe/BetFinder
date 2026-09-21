import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  static const _splashBackground = Color(0xFF0D100B);
  static const _splashImage = 'assets/branding/final splash home with text.png';
  static const _magnificationImage = 'assets/branding/magnification.png';

  late final AnimationController _controller;
  bool _didFinishSplash = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finishSplash();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _finishSplash();
        return;
      }
      _controller.forward();
    });
  }

  void _finishSplash() {
    if (!mounted || _didFinishSplash) return;
    _didFinishSplash = true;
    context.go('/auth');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _splashBackground,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.18),
            radius: 1.15,
            colors: [
              Color(0xFF1A2615),
              Color(0xFF0D100B),
              Color(0xFF030503),
            ],
            stops: [0, 0.58, 1],
          ),
        ),
        child: SafeArea(
          child: SizedBox.expand(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;
                final logoWidth = math.min(width * (width < 600 ? 0.68 : 0.46), 390.0);
                final figuresWidth = math.min(width * (width < 600 ? 0.70 : 0.42), 360.0);
                final compact = height < 620;
                final rowLift = width < 600 ? 8.0 : (compact ? -14.0 : -24.0);

                return Center(
                  child: Transform.translate(
                    offset: Offset(0, compact ? 6 : 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          _splashImage,
                          width: logoWidth,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                        Transform.translate(
                          offset: Offset(0, rowLift),
                          child: AnimatedBuilder(
                            animation: _controller,
                            builder: (context, _) {
                              return _MagnificationStage(
                                width: figuresWidth,
                                progress: MediaQuery.disableAnimationsOf(context) ? 1 : _controller.value,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _MagnificationStage extends StatelessWidget {
  final double width;
  final double progress;

  const _MagnificationStage({
    required this.width,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final imageHeight = width * 0.333;
    final glassSize = width * 0.2;
    final scanX = _pausedScanX(width, progress);
    final imageTop = 0.0;
    final glassTop = imageTop + imageHeight * 0.1;
    final glassLeft = width / 2 - glassSize / 2 + scanX;

    return SizedBox(
      width: width,
      height: imageHeight,
      child: Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: imageTop,
            left: 0,
            right: 0,
            child: Image.asset(
              _SplashScreenState._magnificationImage,
              width: width,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
          ),
          Positioned(
            top: glassTop,
            left: glassLeft,
            child: _SearchGlass(
              size: glassSize,
              rowWidth: width,
              rowHeight: imageHeight,
              scanX: scanX,
            ),
          ),
        ],
      ),
    );
  }

  double _pausedScanX(double width, double progress) {
    const stops = [0.45, 0.285, 0.105, -0.08, -0.255, -0.43];
    final p = progress.clamp(0.0, 1.0);
    final scaled = p * (stops.length - 1);
    final index = scaled.floor().clamp(0, stops.length - 1);
    if (index >= stops.length - 1) return width * stops.last;

    final local = scaled - index;
    final nextIndex = index + 1;
    return width * _lerpDouble(stops[index], stops[nextIndex], _easeInOut(local));
  }
}

class _SearchGlass extends StatelessWidget {
  final double size;
  final double rowWidth;
  final double rowHeight;
  final double scanX;

  const _SearchGlass({
    required this.size,
    required this.rowWidth,
    required this.rowHeight,
    required this.scanX,
  });

  @override
  Widget build(BuildContext context) {
    const zoom = 1.46;
    final targetX = rowWidth / 2 + scanX;
    final targetY = rowHeight * 0.45;

    return SizedBox(
      width: size * 1.42,
      height: size * 1.42,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: size * 0.82,
            top: size * 0.82,
            child: Transform.rotate(
              angle: -0.72,
              alignment: Alignment.topCenter,
              child: Container(
                width: size * 0.13,
                height: size * 0.52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xBFF8FFF6),
                      Color(0x8C8EA663),
                      Color(0x6631421B),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: size * 0.14,
                      offset: Offset(size * 0.03, size * 0.06),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.35, -0.45),
                colors: [
                  Colors.white.withValues(alpha: 0.22),
                  Colors.white.withValues(alpha: 0.06),
                  const Color(0xFFB7E7FF).withValues(alpha: 0.03),
                ],
                stops: const [0, 0.46, 1],
              ),
              border: Border.all(
                color: const Color(0xFFE8FFF0).withValues(alpha: 0.72),
                width: math.max(1.5, size * 0.035),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.26),
                  blurRadius: size * 0.2,
                  offset: Offset(size * 0.08, size * 0.11),
                ),
                BoxShadow(
                  color: const Color(0xFFB7FF2A).withValues(alpha: 0.16),
                  blurRadius: size * 0.22,
                ),
              ],
            ),
            child: ClipOval(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 0.7, sigmaY: 0.7),
                child: Stack(
                  children: [
                    Positioned(
                      left: size / 2 - targetX * zoom,
                      top: size / 2 - targetY * zoom,
                      child: Image.asset(
                        _SplashScreenState._magnificationImage,
                        width: rowWidth * zoom,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(-0.35, -0.45),
                          colors: [
                            Colors.white.withValues(alpha: 0.18),
                            Colors.white.withValues(alpha: 0.03),
                            Colors.transparent,
                          ],
                          stops: const [0, 0.42, 1],
                        ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                    Align(
                      alignment: const Alignment(-0.42, -0.46),
                      child: Container(
                        width: size * 0.2,
                        height: size * 0.08,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.38),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

double _easeInOut(double t) {
  return t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3).toDouble() / 2;
}

double _lerpDouble(double start, double end, double t) {
  return ui.lerpDouble(start, end, t.clamp(0.0, 1.0)) ?? end;
}
