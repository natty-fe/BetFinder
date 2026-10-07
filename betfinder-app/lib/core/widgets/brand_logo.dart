import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

const _brandLogoAsset = 'assets/branding/yene-bet-transparent-logo.png';

class BrandLogoMark extends StatelessWidget {
  final double size;
  final double lift;
  final bool showShadow;

  const BrandLogoMark({
    super.key,
    this.size = 82,
    this.lift = 0,
    this.showShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size + (showShadow ? 18 : 0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (showShadow)
            Positioned(
              bottom: 2,
              child: Transform.scale(
                scaleX: 1.1 - lift.abs() * 0.18,
                scaleY: 1 - lift.abs() * 0.28,
                child: Container(
                  width: size * 0.52,
                  height: size * 0.1,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ),
          Transform.translate(
            offset: Offset(0, -lift * size * 0.18),
            child: Image.asset(
              _brandLogoAsset,
              width: size,
              height: size,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => CustomPaint(
                size: Size.square(size),
                painter: _BrandLogoPainter(colors: context.colors),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BetFinderWordmark extends StatelessWidget {
  final double markSize;
  final bool centered;

  const BetFinderWordmark({
    super.key,
    this.markSize = 54,
    this.centered = false,
  });

  @override
  Widget build(BuildContext context) {
    return BrandLogoMark(
      size: markSize,
      showShadow: false,
    );
  }
}

class AnimatedBetFinderLogo extends StatelessWidget {
  final Animation<double> animation;
  final double size;

  const AnimatedBetFinderLogo({
    super.key,
    required this.animation,
    this.size = 112,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final bounce = math.sin(animation.value * math.pi);
        final pulse = 0.85 + bounce * 0.15;

        return Stack(
          alignment: Alignment.center,
          children: [
            Transform.scale(
              scale: pulse,
              child: Container(
                width: size * 1.2,
                height: size * 1.2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.colors.primary.withValues(alpha: 0.12),
                    width: 4,
                  ),
                ),
              ),
            ),
            // Subtler rotation for the logo since it now includes text
            Transform.rotate(
              angle: (animation.value - 0.5) * 0.04,
              child: BrandLogoMark(size: size, lift: bounce, showShadow: false),
            ),
          ],
        );
      },
    );
  }
}

class _BrandLogoPainter extends CustomPainter {
  final AppColors colors;

  const _BrandLogoPainter({required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shieldPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [colors.primary, colors.primaryLight],
      ).createShader(rect);

    final shield = Path()
      ..moveTo(size.width * 0.5, size.height * 0.08)
      ..lineTo(size.width * 0.82, size.height * 0.22)
      ..lineTo(size.width * 0.76, size.height * 0.53)
      ..cubicTo(size.width * 0.72, size.height * 0.72, size.width * 0.61,
          size.height * 0.86, size.width * 0.5, size.height * 0.96)
      ..cubicTo(size.width * 0.39, size.height * 0.86, size.width * 0.28,
          size.height * 0.72, size.width * 0.24, size.height * 0.53)
      ..lineTo(size.width * 0.18, size.height * 0.22)
      ..close();
    canvas.drawPath(shield, shieldPaint);

    final shinePaint = Paint()..color = colors.success.withValues(alpha: 0.62);
    final shine = Path()
      ..moveTo(size.width * 0.5, size.height * 0.08)
      ..lineTo(size.width * 0.82, size.height * 0.22)
      ..lineTo(size.width * 0.79, size.height * 0.42)
      ..cubicTo(size.width * 0.68, size.height * 0.36, size.width * 0.58,
          size.height * 0.28, size.width * 0.5, size.height * 0.18)
      ..close();
    canvas.drawPath(shine, shinePaint);

    final pinPaint = Paint()..color = colors.bg;
    final pin = Path()
      ..addOval(Rect.fromCircle(
          center: Offset(size.width * 0.5, size.height * 0.47),
          radius: size.width * 0.18))
      ..moveTo(size.width * 0.36, size.height * 0.58)
      ..lineTo(size.width * 0.64, size.height * 0.58)
      ..lineTo(size.width * 0.5, size.height * 0.78)
      ..close();
    canvas.drawPath(pin, pinPaint);

    final keyholePaint = Paint()..color = colors.primary;
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.45),
        size.width * 0.075, keyholePaint);
    final stem = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.465, size.height * 0.52, size.width * 0.07,
          size.height * 0.18),
      Radius.circular(size.width * 0.018),
    );
    canvas.drawRRect(stem, keyholePaint);
  }

  @override
  bool shouldRepaint(covariant _BrandLogoPainter oldDelegate) {
    return oldDelegate.colors != colors;
  }
}
