// Animated sky-photo background (Bg) and its city-lights painter (Sky).
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/core.dart';

// ───────────────────────── atmosphere ─────────────────────────
class Bg extends StatefulWidget {
  const Bg({super.key});
  @override
  State<Bg> createState() => _BgS();
}

class _BgS extends State<Bg> with SingleTickerProviderStateMixin {
  late final AnimationController k = AnimationController(vsync: this, duration: const Duration(seconds: 1000))..repeat();
  @override
  void dispose() {
    k.dispose();
    super.dispose();
  }

  static const pd = [[.06, 13, -2], [.15, 17, -9], [.24, 12, -5], [.33, 19, -11], [.42, 14, -1], [.51, 16, -7], [.60, 12, -4], [.69, 18, -10], [.78, 15, -3], [.87, 13, -8], [.94, 17, -6], [.48, 20, -13]];

  @override
  Widget build(BuildContext context) => Positioned.fill(
        child: IgnorePointer(
          child: ClipRect(
            child: LayoutBuilder(builder: (_, bc) {
              final w = bc.maxWidth, h = bc.maxHeight;
              return AnimatedBuilder(
                animation: k,
                builder: (_, __) {
                  final t = k.value * 600; // slower ambient motion
                  double sw(double per) => (1 - math.cos(2 * math.pi * t / per)) / 2;
                  final u = sw(100);
                  Widget blob(double sz, double l, double tp, Color c, double per, double dx, double dy, double sc) {
                    final q = sw(per);
                    return Positioned(
                      left: l + dx * q,
                      top: tp + dy * q,
                      child: Transform.scale(
                        scale: 1 + (sc - 1) * q,
                        child: Container(width: sz, height: sz, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [c, a(c, 0)], stops: const [.3, 1]))),
                      ),
                    );
                  }

                  return Stack(children: [
                    Positioned.fill(
                      child: Transform.translate(
                        offset: Offset(-.03 * w * u, -.02 * h * u),
                        child: Transform.scale(scale: 1.08 + .12 * u, child: Image.asset('assets/bg.jpg', fit: BoxFit.cover, alignment: const Alignment(.25, .5), errorBuilder: (_, __, ___) => const SizedBox())),
                      ),
                    ),
                    Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [a(const Color(0xFF050E1A), .62), a(const Color(0xFF050E1A), .86)])))),
                    blob(520, -120, 40, a(C.mint, .22 * .7), 18, 160, 100, 1.3),
                    blob(560, w - 560 + 160, 320, a(const Color(0xFFFFC478), .16 * .7), 22, -180, -80, .9),
                    blob(420, w * .4, h - 420 + 120, a(const Color(0xFF6FB9FF), .12 * .7), 26, -90, 120, 1),
                    for (final p in pd)
                      Builder(builder: (_) {
                        final f = ((t - (p[2] as num)) / (p[1] as num)) % 1.0;
                        final o = f < .15 ? .9 * f / .15 : .9 * (1 - f) / .85;
                        return Positioned(
                          left: w * (p[0] as double),
                          top: h + 16 - 1100 * f,
                          child: Opacity(opacity: o.clamp(0.0, 1.0), child: Container(width: 4, height: 4, decoration: BoxDecoration(shape: BoxShape.circle, color: C.mint, boxShadow: [BoxShadow(color: C.mint, blurRadius: 12)]))),
                        );
                      }),
                  ]);
                },
              );
            }),
          ),
        ),
      );
}

class Sky extends CustomPainter {
  final double t;
  Sky(this.t);
  static const back = [[-20, 141, 90, 99], [76, 154, 111, 86], [188, 92, 122, 148], [311, 86, 93, 154], [404, 96, 128, 144], [535, 149, 72, 91], [613, 152, 96, 88], [712, 90, 75, 150], [793, 88, 73, 152], [867, 132, 130, 108], [1007, 86, 110, 154], [1117, 86, 106, 154], [1229, 132, 73, 108], [1302, 143, 105, 97], [1411, 142, 96, 98]];
  static const front = [[112, 146, 133, 94], [566, 152, 142, 88], [740, 158, 116, 82], [940, 150, 124, 90], [1110, 156, 126, 84], [1290, 148, 110, 92]];
  static const roofs = [[-10, 144, 97, 35], [285, 176, 132, 43], [441, 175, 94, 34], [1030, 172, 90, 36], [1236, 176, 80, 32]];
  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.scale(s.width / 1440, s.height / 240);
    final b = Paint()..color = const Color(0xFF0B1D16), f = Paint()..color = const Color(0xFF0A1626);
    for (final r in back) c.drawRect(Rect.fromLTWH(r[0] * 1.0, r[1] * 1.0, r[2] * 1.0, r[3] * 1.0), b);
    final wins = <Offset>[];
    for (final r in front) {
      c.drawRect(Rect.fromLTWH(r[0] * 1.0, r[1] * 1.0, r[2] * 1.0, r[3] * 1.0), f);
      for (double x = r[0] + 14.0; x < r[0] + r[2] - 14; x += 37.5) {
        wins..add(Offset(x, r[1] + 10.0))..add(Offset(x, r[1] + 44.0));
      }
    }
    for (final r in roofs) {
      final p = Path()..moveTo(r[0] * 1.0, r[1] * 1.0)..lineTo(r[0] + r[2] / 2, r[1] - r[3] * 1.0)..lineTo(r[0] + r[2] * 1.0, r[1] * 1.0)..lineTo(r[0] + r[2] * 1.0, 240)..lineTo(r[0] * 1.0, 240)..close();
      c.drawPath(p, f);
      wins.add(Offset(r[0] + r[2] / 2 - 4.5, r[1] + 10.0));
    }
    for (var i = 0; i < wins.length; i++) {
      final dur = 3.7 + ((i * 13) % 25) / 10, dl = ((i * 37) % 60) / 10;
      final o = .12 + .83 * (1 - math.cos(2 * math.pi * (t + dl) / dur)) / 2;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(wins[i].dx, wins[i].dy, 9, 12), const Radius.circular(1.5)), Paint()..color = a(const Color(0xFFFFD27A), o));
    }
    c.restore();
  }

  @override
  bool shouldRepaint(Sky o) => o.t != t;
}
