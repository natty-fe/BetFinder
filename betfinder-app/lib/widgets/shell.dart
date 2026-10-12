// Page shell: background, sidebar, scroll area, overlays.
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'package:flutter/material.dart';
import '../core/core.dart';
import 'atmosphere.dart';

// ───────────────────────── page shell ─────────────────────────
class Shell extends StatelessWidget {
  final Widget child;
  final String? active;
  final String userName, userRole, userInitial;
  final bool side, notif, user;
  final double maxW;
  final EdgeInsets pad;
  final List<Widget> over;
  const Shell(
      {super.key,
      required this.child,
      this.active,
      this.userName = 'Nathan',
      this.userRole = 'Renter',
      this.userInitial = 'N',
      this.side = true,
      this.notif = false,
      this.user = false,
      this.maxW = 1100,
      this.pad = const EdgeInsets.all(24),
      this.over = const []});

  @override
  Widget build(BuildContext context) {
    final showSide = side && !narrow(context);
    return Scaffold(
      backgroundColor: C.bg,
      body: Stack(children: [
        Positioned.fill(
            child: DecoratedBox(
                decoration: BoxDecoration(
                    gradient: RadialGradient(
                        center: const Alignment(-.76, -1),
                        radius: .9,
                        colors: [a(C.mint, .16), a(C.mint, 0)],
                        stops: const [0, .6])))),
        Positioned.fill(
            child: DecoratedBox(
                decoration: BoxDecoration(
                    gradient: RadialGradient(
                        center: const Alignment(1, 1),
                        radius: .7,
                        colors: [a(C.mint, .08), a(C.mint, 0)],
                        stops: const [0, .6])))),
        const Bg(),
        Positioned.fill(
          child: SingleChildScrollView(
            padding: pad,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (showSide) ...[sidebar(), gw(24)],
              Expanded(
                  child: Align(
                      alignment: side ? Alignment.topLeft : Alignment.topCenter,
                      child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maxW),
                          child: child))),
            ]),
          ),
        ),
        if (!showSide)
          Positioned(
            left: 14,
            bottom: 14,
            child: GestureDetector(
              onTap: () => go('landing'),
              child: Glass(
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.arrow_back, size: 16, color: C.tx),
                    gw(8),
                    Text('Back to landing', style: mn(14, w: w7))
                  ]),
                  r: 99,
                  blur: 14,
                  op: .8,
                  pad:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 11)),
            ),
          ),
        ...over,
      ]),
    );
  }

  Widget sidebar() {
    final items = [
      ('Home', Icons.home_outlined, 'home'),
      ('Search', Icons.search, 'x'),
      ('Favorites', Icons.favorite_border, 'x'),
      ('Chat', Icons.chat_bubble_outline, 'x'),
      if (notif) ('Notifications', Icons.notifications_none, 'notif'),
      ('Profile', Icons.person_outline, 'profile'),
    ];
    return SizedBox(
      width: 236,
      child: Glass(
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
            child: Row(children: [
              // brand logo, shown exactly as designed (no extra clipping or tinting)
              Image.asset('assets/logo/logo_square_256.png',
                  width: 48,
                  height: 48,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.home_work_rounded,
                      size: 28,
                      color: C.mint)),
              gw(10),
              Text('Yenebet', style: fr(24, h: 1.2)),
            ]),
          ),
          for (final it in items) navItem(it.$1, it.$2, it.$3, it.$3 == active),
          Container(
              height: 1,
              margin: const EdgeInsets.fromLTRB(6, 6, 6, 12),
              color: C.line),
          navItem('Back to landing', Icons.arrow_back, 'landing', false),
          if (user)
            Container(
              margin: const EdgeInsets.only(top: 28),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: C.raise,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: C.line)),
              child: Row(children: [
                Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: C.mint),
                    child: Center(
                        child:
                            Text(userInitial, style: mn(16, w: w8, c: C.ink)))),
                gw(12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(userName, style: mn(14, w: w7)),
                  Text(userRole, style: mn(13, c: C.t2))
                ]),
              ]),
            ),
        ]),
        pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      ),
    );
  }

  Widget navItem(String t, IconData i, String r, bool on) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Hov(
          r: 12,
          dx: 6,
          ms: 380,
          glow: false,
          onTap: r == 'x' ? null : () => go(r),
          b: (h) {
            final col = on ? C.mint : (h ? C.tx : C.t2);
            return Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color:
                    on ? a(C.mint, .14) : (h ? white(.06) : Colors.transparent),
                borderRadius: BorderRadius.circular(12),
                border: on ? Border.all(color: a(C.mint, .3)) : null,
                boxShadow: on
                    ? [BoxShadow(color: a(C.mint, .22), blurRadius: 28)]
                    : null,
              ),
              child: Row(children: [
                AnimatedScale(
                    scale: h ? 1.18 : 1,
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeInOut,
                    child: Icon(i, size: 20, color: col)),
                gw(12),
                Expanded(child: Text(t, style: mn(15, c: col))),
                if (t == 'Notifications')
                  Container(
                      constraints: const BoxConstraints(minWidth: 22),
                      height: 22,
                      decoration: BoxDecoration(
                          color: C.r, borderRadius: BorderRadius.circular(99)),
                      child: cc(Text('2',
                          style: mn(12, w: w8, c: const Color(0xFF2A0A0A))))),
              ]),
            );
          },
        ),
      );
}
