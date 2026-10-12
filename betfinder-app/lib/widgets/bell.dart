// Ringing notification bell.
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/core.dart';

// ───────────────────────── ringing bell ─────────────────────────
class Bell extends StatefulWidget {
  final VoidCallback on;
  const Bell({super.key, required this.on});
  @override
  State<Bell> createState() => _BellS();
}

class _BellS extends State<Bell> with SingleTickerProviderStateMixin {
  late final AnimationController k = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 650));
  Timer? _openTimer;

  @override
  void dispose() {
    _openTimer?.cancel();
    k.dispose();
    super.dispose();
  }

  void ring() {
    _openTimer?.cancel();
    k.forward(from: 0);
    _openTimer = Timer(const Duration(milliseconds: 600), () {
      _openTimer = null;
      if (mounted) widget.on();
    });
  }

  Widget wave(double ph) => IgnorePointer(
        child: Opacity(
          opacity: (k.isAnimating && ph > 0 && ph < 1) ? .55 * (1 - ph) : 0,
          child: Container(
              width: 44 + 40 * ph,
              height: 44 + 40 * ph,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: C.mint, width: 2))),
        ),
      );

  @override
  Widget build(BuildContext context) => Hov(
        r: 99,
        scale: 1.07,
        press: true,
        onTap: ring,
        b: (_) => AnimatedBuilder(
          animation: k,
          builder: (_, __) {
            final t = k.value, dec = math.pow(1 - t, 1.2).toDouble();
            final wob = math.sin(t * 2 * math.pi * 5); // fast ringing swing
            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                    child: OverflowBox(
                        maxWidth: 120,
                        maxHeight: 120,
                        child: wave(((t - .0) / .8).clamp(0.0, 1.0)))),
                Positioned.fill(
                    child: OverflowBox(
                        maxWidth: 120,
                        maxHeight: 120,
                        child: wave(((t - .25) / .75).clamp(0.0, 1.0)))),
                Transform.translate(
                  offset: Offset(
                      2.2 * math.sin(t * 2 * math.pi * 5 + 1.2) * dec,
                      0), // body vibrates
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: C.line)),
                    child: Center(
                      child: Transform.rotate(
                        angle: wob *
                            dec *
                            .52, // bell swings from its top, wide and quick
                        alignment: Alignment.topCenter,
                        child: const Icon(Icons.notifications_none,
                            size: 20, color: C.tx),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
}
