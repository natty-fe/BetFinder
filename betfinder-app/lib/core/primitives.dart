// Shared UI primitives: Rise, Hov, Glass, Btn, chips, pills, grid helpers.
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'dart:ui';
import 'package:flutter/material.dart';
import 'tokens.dart';

// ───────────────────────── primitives ─────────────────────────
class Rise extends StatelessWidget {
  final int d;
  final Widget child;
  const Rise(this.child, {this.d = 0, super.key});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 1100 + d),
        curve: Interval(d / (1100 + d), 1, curve: ease),
        builder: (_, v, ch) => Opacity(opacity: v.clamp(0.0, 1.0), child: Transform.translate(offset: Offset(0, 24 * (1 - v)), child: ch)),
        child: child,
      );
}

class Hov extends StatefulWidget {
  final Widget Function(bool h) b;
  final double lift, dx, scale, rx, ry, r;
  final int ms; // hover animation time in ms (higher = slower)
  final VoidCallback? onTap;
  final bool shine, glow, press;
  const Hov({super.key, required this.b, this.lift = 0, this.dx = 0, this.scale = 1, this.rx = 0, this.ry = 0, this.ms = 600, this.r = 20, this.onTap, this.shine = false, this.glow = true, this.press = false});
  @override
  State<Hov> createState() => _HovS();
}

class _HovS extends State<Hov> {
  bool h = false, p = false;
  @override
  Widget build(BuildContext context) {
    final w = widget;
    final m = Matrix4.identity();
    // No tilting/dancing. Each widget picks ONE fitting reaction via its params:
    // scale (grow), lift (rise), dx (nudge sideways) or none (glow/border only).
    if (p && w.press) {
      m.scale(.95);
    } else if (h) {
      if (w.rx != 0 || w.ry != 0) m.setEntry(3, 2, .001); // perspective only for widgets that tilt
      m.translate(w.dx, -w.lift);
      m.rotateX(w.rx);
      m.rotateY(w.ry);
      m.scale(w.scale);
    }
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => h = true),
      onExit: (_) => setState(() => h = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: w.onTap,
        onTapDown: (_) => setState(() => p = true),
        onTapUp: (_) => setState(() => p = false),
        onTapCancel: () => setState(() => p = false),
        child: AnimatedContainer(
          duration: Duration(milliseconds: p && w.press ? 180 : w.ms),
          curve: Curves.easeInOutCubic,
          transformAlignment: Alignment.center,
          transform: m,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(w.r), boxShadow: h && w.glow ? [const BoxShadow(color: Color(0xBF000000), blurRadius: 50, offset: Offset(0, 30), spreadRadius: -16), BoxShadow(color: a(C.mint, .22), blurRadius: 40)] : const []),
          child: Stack(fit: StackFit.passthrough, children: [
            w.b(h),
            if (w.shine)
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(w.r),
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 1600),
                      curve: Curves.easeInOut,
                      offset: Offset(h ? 1.2 : -1.2, 0),
                      child: const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment(-1, -.4), end: Alignment(1, .4), colors: [Color(0), Color(0), Color(0x1AFFFFFF), Color(0), Color(0)], stops: [0, .35, .5, .65, 1]))),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class Glass extends StatelessWidget {
  final Widget child;
  final double r, blur, op;
  final EdgeInsets pad;
  final Color? bd, base;
  final Gradient? grad;
  const Glass(this.child, {super.key, this.r = 24, this.blur = 26, this.op = .52, this.pad = EdgeInsets.zero, this.bd, this.base, this.grad});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: pad,
            decoration: BoxDecoration(color: a(base ?? C.card, op), gradient: grad, borderRadius: BorderRadius.circular(r), border: Border.all(color: bd ?? white(.08))),
            child: child,
          ),
        ),
      );
}

class Dash extends CustomPainter {
  final Color c;
  final double r;
  final bool line;
  const Dash(this.c, {this.r = 12, this.line = false});
  @override
  void paint(Canvas cv, Size s) {
    final path = Path();
    if (line) {
      path..moveTo(0, 1)..lineTo(s.width, 1);
    } else {
      path.addRRect(RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(r)).deflate(1));
    }
    final p = Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = line ? 2 : 1;
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 9) {
        cv.drawPath(m.extractPath(d, d + 5), p);
      }
    }
  }

  @override
  bool shouldRepaint(Dash o) => false;
}

class GridBg extends CustomPainter {
  final double step;
  const GridBg(this.step);
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = white(.04)..strokeWidth = 1;
    for (double x = 0; x < s.width; x += step) c.drawLine(Offset(x, 0), Offset(x, s.height), p);
    for (double y = 0; y < s.height; y += step) c.drawLine(Offset(0, y), Offset(s.width, y), p);
  }

  @override
  bool shouldRepaint(GridBg o) => false;
}

Widget pill(String t, {Color? bg, Color fg = C.tx, Color? bd, double fs = 12, FontWeight w = w7, EdgeInsets pad = const EdgeInsets.symmetric(horizontal: 12, vertical: 5)}) =>
    Container(padding: pad, decoration: BoxDecoration(color: bg ?? C.raise, borderRadius: BorderRadius.circular(99), border: bd == null ? null : Border.all(color: bd)), child: Text(t, style: mn(fs, w: w, c: fg)));
Widget mintPill(String t) => pill(t, bg: C.mint, fg: C.ink, w: w8);
Widget softPill(String t) => pill(t, bg: a(C.mint, .14), fg: C.mint, w: w8);

Widget pin(String t, [Color? c, double bg = .12, double bd = .5, Widget? lead]) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: c == null ? C.raise : a(c, bg), borderRadius: BorderRadius.circular(99), border: Border.all(color: c == null ? C.line : a(c, bd))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [if (lead != null) ...[lead, gw(8)], Text(t, style: mn(13, w: w7, c: c ?? C.t2))]),
    );

class Btn extends StatelessWidget {
  final String t;
  final bool p, dis, full;
  final double h, fs, r, pad;
  final IconData? ic;
  final VoidCallback? on;
  final Color? fg, bd, bg;
  const Btn(this.t, {super.key, this.p = false, this.dis = false, this.full = false, this.h = 44, this.fs = 14, this.r = 12, this.pad = 20, this.ic, this.on, this.fg, this.bd, this.bg});
  @override
  Widget build(BuildContext context) {
    final btn = Hov(
      r: r, scale: 1.07, press: true, onTap: dis ? null : on,
      b: (hv) {
        final col = p ? C.ink : (fg ?? C.tx);
        final inner = Container(
          height: h,
          padding: EdgeInsets.symmetric(horizontal: pad),
          decoration: BoxDecoration(color: p ? C.mint : (bg ?? C.raise), borderRadius: BorderRadius.circular(r), border: dis ? null : Border.all(color: p ? C.mint : (hv ? (fg == null ? C.mint : bd ?? C.line) : (bd ?? C.line)))),
          child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
            if (ic != null) ...[Icon(ic, size: 18, color: col), gw(8)],
            Flexible(child: Text(t, style: mn(fs, w: p ? w8 : w7, c: col), overflow: TextOverflow.ellipsis)),
          ]),
        );
        return dis ? Opacity(opacity: .6, child: CustomPaint(foregroundPainter: const Dash(C.line, r: 12), child: inner)) : inner;
      },
    );
    return full ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}

Widget chip(String t, bool sel, VoidCallback on) => Hov(
      r: 99, scale: 1.07, press: true, onTap: on,
      b: (h) => Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(color: sel ? C.mint : C.raise, borderRadius: BorderRadius.circular(99), border: Border.all(color: sel || h ? C.mint : C.line)),
        child: cc(Text(t, style: mn(14, w: sel ? w7 : w6, c: sel ? C.ink : C.tx))),
      ),
    );

Widget areaChip(String t, {VoidCallback? onTap}) => Hov(
      r: 99, scale: 1.07, press: true, onTap: onTap,
      b: (h) => Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: a(C.card, .7), borderRadius: BorderRadius.circular(99), border: Border.all(color: h ? C.mint : C.line)),
        child: cc(Text(t, style: mn(14, c: h ? C.mint : C.tx))),
      ),
    );

Widget roundBtn(IconData i, {Color? bg, VoidCallback? on, Color c = C.tx}) => Hov(
      r: 99, scale: 1.07, press: true, onTap: on,
      b: (_) => Container(width: 44, height: 44, decoration: BoxDecoration(shape: BoxShape.circle, color: bg, border: Border.all(color: C.line)), child: Icon(i, size: 20, color: c)),
    );

Widget glassPill(String t, {IconData? lead, IconData? trail, VoidCallback? on}) => Hov(
      r: 99, scale: 1.07, press: true, onTap: on, glow: false,
      b: (_) => Glass(
        Container(height: 44, padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (lead != null) ...[Icon(lead, size: 18, color: C.mint), gw(10)],
          Text(t, style: mn(15, w: w7)),
          if (trail != null) ...[gw(10), Icon(trail, size: 18, color: C.t2)],
        ])),
        r: 99, blur: 18,
      ),
    );

Widget lbl(String t) => Text(t, style: mn(12, w: w7, c: C.t2, ls: .96));
Widget h2(String t) => Text(t, style: fr(26));
Widget iconBox(IconData i, {double s = 40, double r = 12, Color? c, Color? bg}) => Container(width: s, height: s, decoration: BoxDecoration(color: bg ?? a(C.mint, .12), borderRadius: BorderRadius.circular(r)), child: Icon(i, size: s * .5, color: c ?? C.mint));
Widget sectionHead(String t, {VoidCallback? onSeeAll}) => Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [h2(t), GestureDetector(onTap: onSeeAll, child: Text('See all', style: mn(15, w: w7, c: C.mint)))]);

bool narrow(BuildContext c, [double w = 820]) => MediaQuery.of(c).size.width < w;

Widget gridN(BuildContext c, int n, List<Widget> ch, {double g = 20}) {
  final cols = narrow(c, 520) ? 1 : (narrow(c) ? 2 : n);
  return LayoutBuilder(builder: (_, bc) {
    final w = (bc.maxWidth - g * (cols - 1)) / cols;
    return Wrap(spacing: g, runSpacing: g, children: [for (final x in ch) SizedBox(width: w, child: x)]);
  });
}
