import 'dart:math' as math;

import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4700),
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
      backgroundColor: const Color(0xFF0D1F16),
      body: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = reduceMotion ? 1.0 : _controller.value;
              final punch = reduceMotion ? 0.0 : _interval(t, 0.945, 1.0);
              final shake = reduceMotion ? 0.0 : _shakeAmount(t);
              final scale = reduceMotion ? 1.0 : 1.0 + _easeOut(punch) * 0.08;
              final opacity = reduceMotion ? 1.0 : 1.0 - _easeOut(punch);

              return Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(shake, 0),
                  child: Transform.scale(
                    scale: scale,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 228,
                          height: 228,
                          child: CustomPaint(
                            painter: _BetFinderSplashPainter(progress: t),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Transform.scale(
                          scale: reduceMotion ? 1.0 : _wordmarkScale(t),
                          child: Opacity(
                            opacity: reduceMotion ? 1.0 : _interval(t, 0.60, 0.70),
                            child: const Text(
                              'BetFinder',
                              style: TextStyle(
                                color: Color(0xFFEAFFF0),
                                fontSize: 42,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  double _wordmarkScale(double t) {
    final p = _interval(t, 0.60, 0.72);
    if (p == 0) return 1.42;
    final bounce = math.sin(p * math.pi * 2.2) * (1 - p) * 0.16;
    return 1.0 + (1 - _easeOut(p)) * 0.42 + bounce;
  }

  double _shakeAmount(double t) {
    final p = _interval(t, 0.66, 0.755);
    if (p == 0 || p == 1) return 0;
    return math.sin(p * math.pi * 10) * (1 - p) * 4.0;
  }
}

class _BetFinderSplashPainter extends CustomPainter {
  final double progress;

  const _BetFinderSplashPainter({required this.progress});

  static const _mint = Color(0xFFEAFFF0);
  static const _green = Color(0xFF7ED957);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 228;
    final center = Offset(size.width / 2, size.height / 2);
    final stroke = 8.0 * s;
    final mintStroke = Paint()
      ..color = _mint
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final greenStroke = Paint()
      ..color = _green
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter;

    final roof = Path()
      ..moveTo(center.dx - 58 * s, center.dy - 20 * s)
      ..lineTo(center.dx, center.dy - 78 * s)
      ..lineTo(center.dx + 58 * s, center.dy - 20 * s);
    _drawPath(canvas, roof, greenStroke, _easeInOut(_interval(progress, 0.00, 0.11)));

    final windowP = _pop(_interval(progress, 0.11, 0.18));
    if (windowP > 0) {
      canvas.save();
      canvas.translate(center.dx, center.dy - 30 * s);
      canvas.scale(windowP);
      final windowPaint = Paint()..color = _mint;
      final gap = 3 * s;
      final cell = 12 * s;
      for (final x in [-cell - gap / 2, gap / 2]) {
        for (final y in [-cell - gap / 2, gap / 2]) {
          canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), windowPaint);
        }
      }
      canvas.restore();
    }

    final pin = Path()
      ..moveTo(center.dx, center.dy + 94 * s)
      ..cubicTo(center.dx - 44 * s, center.dy + 52 * s, center.dx - 86 * s, center.dy + 34 * s, center.dx - 82 * s, center.dy - 24 * s)
      ..arcToPoint(
        Offset(center.dx + 82 * s, center.dy - 24 * s),
        radius: Radius.circular(98 * s),
        clockwise: true,
      )
      ..cubicTo(center.dx + 86 * s, center.dy + 34 * s, center.dx + 44 * s, center.dy + 52 * s, center.dx, center.dy + 94 * s);
    final pinP = _easeInOut(_interval(progress, 0.15, 0.39));
    _drawPath(canvas, pin, mintStroke, pinP);

    final pulseP = _interval(progress, 0.39, 0.48);
    if (pulseP > 0 && pulseP < 1) {
      final pulsePaint = Paint()
        ..color = _mint.withValues(alpha: (1 - pulseP) * 0.36)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 * s;
      canvas.drawCircle(Offset(center.dx, center.dy + 94 * s), 7 * s + pulseP * 22 * s, pulsePaint);
    }

    _drawArc(canvas, center, 24 * s, _interval(progress, 0.40, 0.46), mintStroke);
    _drawArc(canvas, center, 44 * s, _interval(progress, 0.44, 0.50), mintStroke);
    _drawArc(canvas, center, 64 * s, _interval(progress, 0.48, 0.54), mintStroke);

    final leaf = Path()
      ..moveTo(center.dx + 58 * s, center.dy - 76 * s)
      ..cubicTo(center.dx + 74 * s, center.dy - 96 * s, center.dx + 92 * s, center.dy - 92 * s, center.dx + 104 * s, center.dy - 78 * s)
      ..cubicTo(center.dx + 88 * s, center.dy - 72 * s, center.dx + 74 * s, center.dy - 68 * s, center.dx + 58 * s, center.dy - 76 * s);
    final leafP = _interval(progress, 0.52, 0.62);
    _drawPath(canvas, leaf, greenStroke, _easeInOut(leafP));
    if (leafP > 0.72) {
      canvas.drawPath(leaf, Paint()..color = _green.withValues(alpha: _interval(leafP, 0.72, 1.0)));
    }
  }

  void _drawArc(Canvas canvas, Offset center, double radius, double p, Paint paint) {
    if (p <= 0) return;
    final arc = Path()..addArc(Rect.fromCircle(center: Offset(center.dx, center.dy + 74), radius: radius), math.pi * 1.18, math.pi * 0.64);
    _drawPath(canvas, arc, paint, _easeOut(p));
  }

  void _drawPath(Canvas canvas, Path path, Paint paint, double progress) {
    if (progress <= 0) return;
    if (progress >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    final partial = Path();
    for (final metric in path.computeMetrics()) {
      partial.addPath(metric.extractPath(0, metric.length * progress), Offset.zero);
    }
    canvas.drawPath(partial, paint);
  }

  @override
  bool shouldRepaint(covariant _BetFinderSplashPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

double _interval(double t, double start, double end) {
  if (t <= start) return 0;
  if (t >= end) return 1;
  return ((t - start) / (end - start)).clamp(0.0, 1.0);
}

double _easeInOut(double t) {
  return t < 0.5 ? 4 * t * t * t : (1 - math.pow(-2 * t + 2, 3) / 2).toDouble();
}

double _easeOut(double t) {
  return 1 - math.pow(1 - t, 3).toDouble();
}

double _pop(double t) {
  if (t <= 0) return 0;
  final overshoot = math.sin(t * math.pi) * 0.18;
  return (_easeOut(t) + overshoot).clamp(0.0, 1.08);
}
