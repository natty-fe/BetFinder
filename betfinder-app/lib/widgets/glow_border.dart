// Animated glow border for the featured carousel.
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/core.dart';

// ───────────────────────── glow border (hero) ─────────────────────────
class GlowBorder extends StatefulWidget {
  final Widget child;
  final double r;
  final bool boost; // hovered: border gets thicker and glows
  const GlowBorder({super.key, required this.child, this.r = 28, this.boost = false});
  @override
  State<GlowBorder> createState() => _GlowS();
}

class _GlowS extends State<GlowBorder> with SingleTickerProviderStateMixin {
  late final AnimationController k = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
  @override
  void dispose() {
    k.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: widget.boost ? 1 : 0),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeInOut,
        builder: (_, b, __) => AnimatedBuilder(animation: k, builder: (_, ch) => CustomPaint(foregroundPainter: _GP(k.value * 2 * math.pi, widget.r, b), child: ch), child: widget.child),
      );
}

class _GP extends CustomPainter {
  final double ang, r, boost;
  _GP(this.ang, this.r, [this.boost = 0]);
  @override
  void paint(Canvas c, Size s) {
    final rect = Offset.zero & s;
    final sh = SweepGradient(transform: GradientRotation(ang), colors: [const Color(0x00000000), const Color(0x00000000), a(C.mint, .25), C.mint, const Color(0x00000000)], stops: const [0, .62, .78, .9, 1]).createShader(rect);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(r)).deflate(2);
    if (boost > 0) c.drawRRect(rr, Paint()..shader = sh..style = PaintingStyle.stroke..strokeWidth = 6 * boost..maskFilter = MaskFilter.blur(BlurStyle.normal, 10 * boost));
    c.drawRRect(rr, Paint()..shader = sh..style = PaintingStyle.stroke..strokeWidth = 2 + 1.5 * boost);
  }

  @override
  bool shouldRepaint(_GP o) => o.ang != ang || o.boost != boost;
}
