import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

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
            child: CustomPaint(
              size: Size.square(size),
              painter: _BrandLogoPainter(colors: context.colors),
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
    final content = [
      BrandLogoMark(size: markSize, showShadow: false),
      SizedBox(width: markSize * 0.18),
      Flexible(
        child: Text(
          'BetFinder',
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: context.colors.ink,
                fontWeight: FontWeight.w900,
              ),
        ),
      ),
    ];

    return Row(
      mainAxisAlignment: centered ? MainAxisAlignment.center : MainAxisAlignment.start,
      mainAxisSize: centered ? MainAxisSize.min : MainAxisSize.max,
      children: content,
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
                width: size * 1.32,
                height: size * 1.32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.colors.accent.withValues(alpha: 0.36),
                    width: 2,
                  ),
                ),
              ),
            ),
            Transform.rotate(
              angle: (animation.value - 0.5) * 0.08,
              child: BrandLogoMark(size: size, lift: bounce),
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
    final pinPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [colors.primaryLight, colors.primary],
      ).createShader(rect);

    final pin = Path()
      ..moveTo(size.width * 0.5, size.height * 0.96)
      ..cubicTo(size.width * 0.16, size.height * 0.62, 0, size.height * 0.43, size.width * 0.08, size.height * 0.24)
      ..cubicTo(size.width * 0.18, 0, size.width * 0.82, 0, size.width * 0.92, size.height * 0.24)
      ..cubicTo(size.width, size.height * 0.43, size.width * 0.84, size.height * 0.62, size.width * 0.5, size.height * 0.96)
      ..close();
    canvas.drawPath(pin, pinPaint);

    final innerPaint = Paint()..color = colors.surface;
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.38), size.width * 0.31, innerPaint);

    final roofPaint = Paint()
      ..color = colors.accent
      ..style = PaintingStyle.fill;
    final roof = Path()
      ..moveTo(size.width * 0.27, size.height * 0.4)
      ..lineTo(size.width * 0.5, size.height * 0.22)
      ..lineTo(size.width * 0.73, size.height * 0.4)
      ..lineTo(size.width * 0.66, size.height * 0.4)
      ..lineTo(size.width * 0.66, size.height * 0.58)
      ..lineTo(size.width * 0.34, size.height * 0.58)
      ..lineTo(size.width * 0.34, size.height * 0.4)
      ..close();
    canvas.drawPath(roof, roofPaint);

    final bodyPaint = Paint()..color = colors.primary;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.36, size.height * 0.39, size.width * 0.28, size.height * 0.2),
      Radius.circular(size.width * 0.035),
    );
    canvas.drawRRect(body, bodyPaint);

    final doorPaint = Paint()..color = colors.surface;
    final door = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.47, size.height * 0.47, size.width * 0.07, size.height * 0.12),
      Radius.circular(size.width * 0.02),
    );
    canvas.drawRRect(door, doorPaint);
  }

  @override
  bool shouldRepaint(covariant _BrandLogoPainter oldDelegate) {
    return oldDelegate.colors != colors;
  }
}
