// Design tokens + tiny helpers (colors, fonts, gradients, spacing).
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class C {
  static const bg = Color(0xFF07111D), card = Color(0xFF0D1B2E), raise = Color(0xFF13263D), line = Color(0xFF203A58);
  static const tx = Color(0xFFEAF3FB), t2 = Color(0xFF9DB5CC), body = Color(0xFFC5D8EA);
  static const mint = Color(0xFF6FB9FF), ink = Color(0xFF04152B), red = Color(0xFFFF8A80);
  static const g = Color(0xFF4ADE80), y = Color(0xFFFACC15), o = Color(0xFFFB923C), r = Color(0xFFF87171);
}

const ease = Cubic(.2, .8, .2, 1);
const w4 = FontWeight.w400, w6 = FontWeight.w600, w7 = FontWeight.w700, w8 = FontWeight.w800;

TextStyle mn(double s, {FontWeight w = w6, Color c = C.tx, double? h, double? ls}) =>
    GoogleFonts.manrope(fontSize: s, fontWeight: w, color: c, height: h, letterSpacing: ls);
TextStyle fr(double s, {Color c = C.tx, double h = 1.1}) =>
    GoogleFonts.fraunces(fontSize: s, fontWeight: w6, color: c, height: h);

LinearGradient lg(List<Color> c, [double deg = 160, List<double>? s]) {
  final a = deg * math.pi / 180, e = Alignment(math.sin(a), -math.cos(a));
  return LinearGradient(begin: Alignment(-e.x, -e.y), end: e, colors: c, stops: s);
}

Widget cc(Widget w) => Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [w]);
Widget gap(double h) => SizedBox(height: h);
Widget gw(double w) => SizedBox(width: w);
Color a(Color c, double o) => c.withOpacity(o);
final white = (double o) => Colors.white.withOpacity(o);
