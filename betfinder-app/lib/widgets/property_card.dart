// Property card (Prop).
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/core.dart';

// ───────────────────────── property card ─────────────────────────
class Prop extends StatelessWidget {
  final String price, suf, title, loc, tag;
  final List<String> st;
  final List<Color> g;
  final int heart; // 0 none-outline, 1 saved
  final bool noPhoto, acts, flip;
  final VoidCallback? onTap, onFavorite, onMessage, onBook;
  const Prop(this.price, this.suf, this.title, this.loc, this.st, this.tag, this.g, {super.key, this.heart = 0, this.noPhoto = false, this.acts = false, this.flip = false, this.onTap, this.onFavorite, this.onMessage, this.onBook});
  @override
  Widget build(BuildContext context) => Rise(
        Hov(
          r: 20, lift: 8, scale: 1.05, rx: .0873, ry: flip ? .1047 : -.1047, ms: 900, shine: true, onTap: onTap ?? () => go('listing'),
          b: (h) => Glass(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: Container(
                  decoration: BoxDecoration(color: noPhoto ? C.raise : null, gradient: noPhoto ? null : lg(g)),
                  child: Stack(children: [
                    Center(
                      child: noPhoto
                          ? Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.image_not_supported_outlined, color: C.t2, size: 28), gap(8), Text('No photo yet', style: mn(14, c: C.t2))])
                          : AnimatedScale(scale: h ? 1.15 : 1, duration: const Duration(milliseconds: 800), curve: Curves.easeInOut, child: Icon(Icons.home_work_outlined, size: 64, color: white(.22))),
                    ),
                    if (!noPhoto) Positioned(top: 12, left: 12, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: a(C.bg, .72), borderRadius: BorderRadius.circular(99), border: Border.all(color: white(.1))), child: Text(tag, style: mn(12, w: w7)))),
                    Positioned(top: 10, right: 10, child: heartBtn(heart == 1, onFavorite)),
                    if (acts)
                      Positioned(
                        left: 12, right: 12, bottom: 12,
                        child: AnimatedSlide(
                          offset: Offset(0, h ? 0 : .4), duration: const Duration(milliseconds: 650), curve: Curves.easeInOut,
                          child: AnimatedOpacity(
                            opacity: h ? 1 : 0, duration: const Duration(milliseconds: 650),
                            child: Row(children: [
                              Expanded(child: actBtn('Message owner', false, onMessage)),
                              gw(8),
                              Expanded(child: actBtn('Book viewing', true, onBook)),
                            ]),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text.rich(TextSpan(children: [TextSpan(text: price, style: mn(22, w: w8, c: h ? C.mint : C.tx)), if (suf.isNotEmpty) TextSpan(text: ' $suf', style: mn(14, c: C.t2))])),
                  gap(8),
                  Text(title, style: mn(16, w: w7, h: 1.35)),
                  gap(8),
                  Text(loc, style: mn(14, c: C.t2)),
                  gap(12),
                  Container(
                    padding: const EdgeInsets.only(top: 12),
                    decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.line))),
                    child: Row(children: [for (final s in st) Padding(padding: const EdgeInsets.only(right: 16), child: Text(s, style: mn(14, c: C.body)))]),
                  ),
                ]),
              ),
            ]),
            r: 20, blur: 22, op: .56, bd: h ? a(C.mint, .7) : C.line,
          ),
        ),
      );

  Widget heartBtn(bool saved, VoidCallback? onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
        width: 44, height: 44,
        decoration: BoxDecoration(shape: BoxShape.circle, color: saved ? a(const Color(0xFF3A1B19), .85) : a(C.bg, .6), border: Border.all(color: white(.12))),
        child: Icon(saved ? Icons.favorite : Icons.favorite_border, size: 20, color: saved ? C.red : C.tx),
      ));

  Widget actBtn(String t, bool p, VoidCallback? onTap) => GestureDetector(
        onTap: onTap,
        child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(height: 44, decoration: BoxDecoration(color: p ? C.mint : a(C.bg, .72), borderRadius: BorderRadius.circular(12), border: Border.all(color: p ? C.mint : white(.14))), child: cc(Text(t, style: mn(13, w: w7, c: p ? C.ink : C.tx)))),
        ),
      ));
}
