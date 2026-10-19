// Water ripple effect used on the critical alert card.
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/core.dart';

// ───────────────────────── water wave (dwell hover) ─────────────────────────
class WaterWave extends StatefulWidget {
  final bool hovering;
  final Widget child;
  const WaterWave({super.key, required this.hovering, required this.child});
  @override
  State<WaterWave> createState() => _WaterS();
}

class _WaterS extends State<WaterWave> with TickerProviderStateMixin {
  late final AnimationController flow = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  late final AnimationController amp = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  Timer? dwell;

  @override
  void initState() {
    super.initState();
    amp.addStatusListener((s) {
      if (s == AnimationStatus.dismissed) flow.stop();
    });
  }

  @override
  void didUpdateWidget(WaterWave o) {
    super.didUpdateWidget(o);
    if (widget.hovering == o.hovering) return;
    dwell?.cancel();
    if (widget.hovering) {
      // only starts once the mouse has stayed for a moment
      dwell = Timer(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        flow.repeat();
        amp.forward();
      });
    } else {
      amp.reverse();
    }
  }

  @override
  void dispose() {
    dwell?.cancel();
    flow.dispose();
    amp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge([flow, amp]),
        builder: (_, __) {
          if (amp.value == 0) return widget.child;
          const n = 20;
          final t = flow.value * 2 * math.pi, e = Curves.easeInOut.transform(amp.value);
          // the panel is drawn in thin horizontal strips; each strip is shifted sideways by a travelling sine -> water ripple
          return Stack(fit: StackFit.passthrough, children: [
            for (var i = 0; i < n; i++)
              ClipRect(
                clipper: _Strip(i, n),
                child: Transform.translate(offset: Offset(math.sin(t - i * .5) * 5 * e + math.sin(t * 2 + i * .9) * 1.6 * e, math.sin(t + i * .4) * .8 * e), child: widget.child),
              ),
          ]);
        },
      );
}

class _Strip extends CustomClipper<Rect> {
  final int i, n;
  const _Strip(this.i, this.n);
  @override
  Rect getClip(Size s) {
    final h = s.height / n;
    return Rect.fromLTRB(-60, i == 0 ? -80 : i * h, s.width + 60, i == n - 1 ? s.height + 80 : (i + 1) * h + .6);
  }

  @override
  bool shouldReclip(_Strip o) => false;
}
