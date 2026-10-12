// Featured homes carousel + kFeatured sample data.
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/core.dart';
import '../features/properties/domain/entities/property_listing.dart';
import 'glow_border.dart';

// ───────────────────────── featured carousel ─────────────────────────
// One featured home at a time (left), the next one peeks in beside it (right).
// Every few seconds the next home slides into place. Add or remove homes in kFeatured (5 to 10 works well).
// Photos: assets/house.jpg, house2.jpg, house3.jpg ... (a missing photo just shows the gradient).
class Feat {
  final String price, unit, title, loc, img;
  final IconData icon;
  final List<Color> g;
  final PropertyListing? listing;
  const Feat(this.price, this.unit, this.title, this.loc, this.icon, this.img, this.g, {this.listing});

  factory Feat.fromListing(PropertyListing listing, int index) {
    final rent = listing.purpose == ListingPurpose.rent;
    return Feat(
      'ETB ${NumberFormat.decimalPattern().format(listing.priceEtb)}',
      rent ? '/ month' : '',
      listing.title,
      '${listing.locationLabel} · ${listing.bedrooms} bd · ${listing.bathrooms} ba · ${listing.areaSquareMeters} m²',
      listing.type == PropertyType.villa || listing.type == PropertyType.house
          ? Icons.home_outlined
          : Icons.apartment,
      listing.imageUrl,
      const [
        [Color(0xFF5AAEE8), Color(0xFF18392C), Color(0xFF0A1626)],
        [Color(0xFF4A98DD), Color(0xFF173F6C), Color(0xFF0A1626)],
        [Color(0xFF3F86CC), Color(0xFF12365E), Color(0xFF0A1626)],
        [Color(0xFF3FAE86), Color(0xFF18392C), Color(0xFF0A1626)],
        [Color(0xFF5AAEE8), Color(0xFF173F6C), Color(0xFF07111D)],
        [Color(0xFF4A98DD), Color(0xFF1B4E80), Color(0xFF0A1626)],
      ][index % 6],
      listing: listing,
    );
  }
}

const kFeatured = <Feat>[
  Feat('ETB 14,400', '/ month', 'Modern 2-bedroom apartment', 'Bole Medhanialem, Addis Ababa · 2 bd · 2 ba · 60 m²', Icons.apartment, 'assets/house.jpg', [Color(0xFF5AAEE8), Color(0xFF18392C), Color(0xFF0A1626)]),
  Feat('ETB 17,800', '/ month', 'Family villa with private garden', 'Ayat Zone 6, Addis Ababa · 3 bd · 3 ba · 75 m²', Icons.home_outlined, 'assets/house2.jpg', [Color(0xFF4A98DD), Color(0xFF173F6C), Color(0xFF0A1626)]),
  Feat('ETB 9,500', '/ month', 'Cozy studio near Sarbet roundabout', 'Sarbet, Addis Ababa · 1 bd · 1 ba · 32 m²', Icons.apartment, 'assets/house3.jpg', [Color(0xFF3F86CC), Color(0xFF12365E), Color(0xFF0A1626)]),
  Feat('ETB 21,000', '/ month', 'Classic villa with courtyard', 'CMC, Addis Ababa · 4 bd · 3 ba · 180 m²', Icons.home_outlined, 'assets/house4.jpg', [Color(0xFF3FAE86), Color(0xFF18392C), Color(0xFF0A1626)]),
  Feat('ETB 12,300', '/ month', 'Garden apartment with balcony', 'Ayat Zone 2, Addis Ababa · 2 bd · 1 ba · 68 m²', Icons.apartment, 'assets/house5.jpg', [Color(0xFF5AAEE8), Color(0xFF173F6C), Color(0xFF07111D)]),
  Feat('ETB 4,940,000', '', '3-bedroom residential building', 'CMC, Addis Ababa · 3 bd · 2 ba · 140 m²', Icons.apartment, 'assets/house6.jpg', [Color(0xFF4A98DD), Color(0xFF1B4E80), Color(0xFF0A1626)]),
];

class FeaturedCarousel extends StatefulWidget {
  final List<PropertyListing>? listings;
  final ValueChanged<PropertyListing>? onOpenListing, onBookViewing;
  const FeaturedCarousel({super.key, this.listings, this.onOpenListing, this.onBookViewing});
  @override
  State<FeaturedCarousel> createState() => _FeatS();
}

class _FeatS extends State<FeaturedCarousel> {
  static const slideMax = 720.0, gapPx = 16.0, every = Duration(milliseconds: 5500), moveMs = Duration(milliseconds: 900);
  static const moveCurve = Cubic(.25, .6, .25, 1);
  List<Feat> get featured => widget.listings == null
      ? kFeatured
      : widget.listings!.asMap().entries.map((entry) => Feat.fromListing(entry.value, entry.key)).toList();
  int get n => featured.length;
  late int page = n * 1000; // endless loop: start far from 0 so we can go both ways
  double frac = 0;
  PageController? ctl;
  Timer? timer;
  bool hover = false;

  int get cur => page % n;

  @override
  void initState() {
    super.initState();
    restart();
  }

  @override
  void dispose() {
    timer?.cancel();
    ctl?.dispose();
    super.dispose();
  }

  void restart() {
    timer?.cancel();
    timer = Timer.periodic(every, (_) {
      if (!hover && mounted) move(1);
    });
  }

  void move(int by) {
    final c = ctl;
    if (c == null || !c.hasClients || n < 2) return;
    c.animateToPage(page + by, duration: moveMs, curve: moveCurve);
  }

  PageController controllerFor(double f) {
    if (ctl == null || (frac - f).abs() > .001) {
      final old = ctl;
      frac = f;
      ctl = PageController(viewportFraction: f, initialPage: page);
      if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    return ctl!;
  }

  double pos(PageController c) => (c.hasClients && c.position.haveDimensions ? c.page : null) ?? page.toDouble();

  Widget slide(Feat f, PageController c, int index, double rightPad) {
    return Padding(
      padding: EdgeInsets.only(right: rightPad),
      child: GestureDetector(
        // tapping the peeking home brings it to the front
        onTap: () {
          if (index != page) {
            c.animateToPage(index, duration: moveMs, curve: moveCurve);
            restart();
          } else if (f.listing != null) {
            widget.onOpenListing?.call(f.listing!);
          }
        },
        child: Hov(
          r: 28, glow: false, ms: 900,
          b: (hv) => GlowBorder(
            boost: hv,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(children: [
                Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: lg(f.g, 135, [0, .45, 1])))),
                if (f.img.startsWith('http'))
                  Positioned.fill(child: Image.network(f.img, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()))
                else if (f.img.isNotEmpty)
                  Positioned.fill(child: Image.asset(f.img, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox())),
                Positioned.fill(child: Center(child: Icon(f.icon, size: 120, color: white(.16)))),
                Positioned(top: 14, left: 14, child: mintPill('Featured')),
                // frosted-glass info strip pinned to the bottom: most of the photo stays visible
                Positioned(
                  left: 14, right: 14, bottom: 14,
                  child: Glass(
                    Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.end, spacing: 14, runSpacing: 10, children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text.rich(TextSpan(children: [TextSpan(text: f.price, style: mn(21, w: w8)), if (f.unit.isNotEmpty) TextSpan(text: ' ${f.unit}', style: mn(13, c: C.t2))])),
                        gap(3),
                        Text(f.title, style: mn(15, w: w7)),
                        gap(2),
                        Text(f.loc, style: mn(12, c: C.t2)),
                      ]),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        Btn('Book a viewing', h: 38, fs: 13, pad: 16, on: () {
                          if (f.listing != null) widget.onBookViewing?.call(f.listing!);
                          else go('listing');
                        }),
                        Btn('View details', p: true, h: 38, fs: 13, pad: 18, on: () {
                          if (f.listing != null) widget.onOpenListing?.call(f.listing!);
                          else go('listing');
                        }),
                      ]),
                    ]),
                    r: 16, blur: 8, op: .24, bd: white(.2), pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
                // dim the homes that are not in front
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: c,
                      builder: (_, __) => ColoredBox(color: C.bg.withOpacity(.5 * (pos(c) - index).abs().clamp(0.0, 1.0))),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget dot(int i) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            final by = (i - cur + n) % n;
            if (by != 0) move(by);
            restart();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 500), curve: ease,
              width: i == cur ? 30 : 10, height: 10,
              decoration: BoxDecoration(color: i == cur ? C.mint : white(.28), borderRadius: BorderRadius.circular(99)),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (n == 0) return const SizedBox.shrink();
    return MouseRegion(
      onEnter: (_) => hover = true,
      onExit: (_) => hover = false,
      child: LayoutBuilder(builder: (context, bc) {
        final w = bc.maxWidth;
        final slideW = math.min(slideMax, w);
        final f = math.min(1.0, (slideW + gapPx) / w);
        final rightPad = f >= 1 ? 0.0 : gapPx;
        final c = controllerFor(f);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: 340,
            child: PageView.builder(
              controller: c,
              padEnds: false,
              onPageChanged: (p) => setState(() => page = p),
              itemBuilder: (_, i) => slide(featured[i % n], c, i, rightPad),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: slideW),
            child: Row(children: [
              for (var i = 0; i < n; i++) dot(i),
              const Spacer(),
              roundBtn(Icons.chevron_left, on: () { move(-1); restart(); }),
              gw(8),
              roundBtn(Icons.chevron_right, on: () { move(1); restart(); }),
            ]),
          ),
        ]);
      }),
    );
  }
}
