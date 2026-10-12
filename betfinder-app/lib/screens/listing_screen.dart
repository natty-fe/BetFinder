// SCREEN: Listing details
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/core.dart';
import '../features/properties/domain/entities/property_listing.dart';
import '../widgets/shell.dart';

// ═════════════════════════ SCREEN 2: LISTING ═════════════════════════
class ListingScreen extends StatefulWidget {
  final PropertyListing? listing;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite,
      onShare,
      onMessage,
      onCall,
      onShowPhotos;
  final void Function(DateTime date, String time)? onBookViewing;
  const ListingScreen({
    super.key,
    this.listing,
    this.isFavorite = true,
    this.onToggleFavorite,
    this.onShare,
    this.onMessage,
    this.onCall,
    this.onShowPhotos,
    this.onBookViewing,
  });
  @override
  State<ListingScreen> createState() => _ListS();
}

class _ListS extends State<ListingScreen> {
  int day = 0, slot = 1;
  Widget tile(List<Color> g,
          {String? tag, double? h, Widget? custom, String? imageUrl}) =>
      Hov(
        r: 20,
        lift: 8,
        scale: 1.05,
        rx: .0873,
        ry: -.1047,
        ms: 900,
        shine: true,
        onTap: widget.onShowPhotos,
        b: (hv) => Container(
          height: h,
          decoration: BoxDecoration(
              gradient: custom == null ? lg(g) : null,
              color: custom == null ? null : C.raise,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: hv ? a(C.mint, .7) : C.line)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(children: [
              if (imageUrl != null && imageUrl.isNotEmpty)
                Positioned.fill(
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(),
                  ),
                ),
              Center(
                  child: custom ??
                      AnimatedScale(
                          scale: hv ? 1.15 : 1,
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeInOut,
                          child: Icon(Icons.home_work_outlined,
                              size: 56, color: white(.22)))),
              if (tag != null)
                Positioned(top: 16, left: 16, child: mintPill(tag)),
            ]),
          ),
        ),
      );

  Widget amenity(IconData i, String t) => Hov(
        r: 14,
        scale: 1.04,
        shine: true,
        b: (h) => Glass(
            Row(children: [
              Icon(i, size: 20, color: C.mint),
              gw(10),
              Expanded(child: Text(t, style: mn(14)))
            ]),
            r: 14,
            blur: 14,
            op: .56,
            bd: h ? a(C.mint, .6) : C.line,
            pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
      );

  Widget stat(String n, String l) => Glass(
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(n, style: mn(24, w: w8, c: C.mint)),
        gap(4),
        Text(l, style: mn(14, c: C.t2))
      ]),
      r: 14,
      blur: 14,
      op: .56,
      bd: C.line,
      pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 14));

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;
    final price = listing == null
        ? 'ETB 14,400'
        : 'ETB ${NumberFormat.decimalPattern().format(listing.priceEtb)}';
    final isRent = listing?.purpose != ListingPurpose.sale;
    const viewingTimes = ['10:00', '14:00', '16:00'];
    final viewingDate = DateTime.now().add(Duration(days: day));
    String viewingDayLabel(int index) {
      if (listing == null) {
        return '${['Sat', 'Sun', 'Mon', 'Tue'][index]}\n${10 + index}';
      }
      final date = DateTime.now().add(Duration(days: index));
      return '${DateFormat('EEE').format(date)}\n${date.day}';
    }

    final wide = !narrow(context, 980);
    final left =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Rise(
          d: 100,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, children: [
              softPill(listing == null
                  ? 'For rent'
                  : isRent
                      ? 'For rent'
                      : 'For sale'),
              pill(listing == null ? 'Apartment' : listing.type.name,
                  fg: C.t2, bd: C.line)
            ]),
            gap(14),
            Text(listing?.title ?? 'Modern 2-bedroom apartment', style: fr(40)),
            gap(8),
            Row(children: [
              const Icon(Icons.place_outlined, size: 18, color: C.t2),
              gw(8),
              Text(listing?.locationLabel ?? 'Bole Medhanialem, Addis Ababa',
                  style: mn(15, c: C.t2))
            ]),
          ])),
      gap(28),
      Rise(
          d: 180,
          Row(children: [
            Expanded(child: stat('${listing?.bedrooms ?? 2}', 'Bedrooms')),
            gw(14),
            Expanded(child: stat('${listing?.bathrooms ?? 2}', 'Bathrooms')),
            gw(14),
            Expanded(
                child: stat(
                    '${listing?.areaSquareMeters ?? 60} m²', 'Living area'))
          ])),
      gap(28),
      Rise(
          d: 260,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            h2('About this home'),
            gap(10),
            Text(
                listing?.descriptionEn ??
                    '[Listing description goes here. Describe the layout, natural light, the neighborhood, and what is included in the rent.]',
                style: mn(16, w: w4, c: C.body, h: 1.7))
          ])),
      gap(28),
      Rise(
          d: 340,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            h2("What's included"),
            gap(14),
            gridN(
                context,
                3,
                [
                  amenity(Icons.wifi, 'Wi-Fi ready'),
                  amenity(Icons.local_parking, 'Parking'),
                  amenity(Icons.shield_outlined, 'Security'),
                  amenity(Icons.water_drop_outlined, 'Water tank'),
                  amenity(Icons.bolt, 'Backup power'),
                  amenity(Icons.balcony, 'Balcony')
                ],
                g: 12),
          ])),
      gap(28),
      Rise(
          d: 420,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            h2('Location'),
            gap(14),
            Container(
              height: 240,
              decoration: BoxDecoration(
                  color: C.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: C.line)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: CustomPaint(
                  painter: const GridBg(44),
                  child: Stack(alignment: Alignment.center, children: [
                    Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: a(C.mint, .14),
                            border: Border.all(color: a(C.mint, .4)))),
                    const Icon(Icons.location_on, size: 36, color: C.mint),
                    Positioned(
                        left: 16,
                        bottom: 14,
                        child: pill('Approximate area shown',
                            bg: a(C.bg, .8),
                            fg: C.t2,
                            fs: 13,
                            pad: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6))),
                  ]),
                ),
              ),
            ),
          ])),
    ]);

    final book = Rise(
      d: 200,
      Glass(
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text.rich(TextSpan(children: [
            TextSpan(text: price, style: mn(32, w: w8)),
            if (isRent) TextSpan(text: ' / month', style: mn(15, c: C.t2))
          ])),
          gap(18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: C.raise,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: C.line)),
            child: Row(children: [
              Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: C.mint),
                  child: Center(
                      child: Text(
                          (listing?.sellerName.isNotEmpty == true
                                  ? listing!.sellerName[0]
                                  : 'O')
                              .toUpperCase(),
                          style: mn(16, w: w8, c: C.ink)))),
              gw(12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(
                        listing?.sellerName.isNotEmpty == true
                            ? listing!.sellerName
                            : '[Owner name]',
                        style: mn(15, w: w7)),
                    Text('Listed by owner', style: mn(13, c: C.t2))
                  ])),
              if (listing?.isVerified ?? true)
                pill('Verified', bg: a(C.mint, .14), fg: C.mint),
            ]),
          ),
          gap(18),
          Text('Pick a viewing day', style: mn(14, w: w7, c: C.t2)),
          gap(10),
          Row(children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) gw(8),
              Expanded(
                  child: Hov(
                      r: 14,
                      scale: 1.07,
                      press: true,
                      onTap: () => setState(() => day = i),
                      b: (h) => Container(
                          height: 60,
                          decoration: BoxDecoration(
                              color: day == i ? C.mint : C.raise,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: day == i || h ? C.mint : C.line)),
                          child: cc(Text(viewingDayLabel(i),
                              textAlign: TextAlign.center,
                              style: mn(13,
                                  w: w7,
                                  h: 1.4,
                                  c: day == i ? C.ink : C.tx)))))),
            ]
          ]),
          gap(12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < 3; i++)
              Hov(
                  r: 99,
                  scale: 1.07,
                  press: true,
                  onTap: () => setState(() => slot = i),
                  b: (h) => Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                          color: slot == i ? a(C.mint, .12) : null,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                              color: slot == i || h ? C.mint : C.line)),
                      child: cc(Text(viewingTimes[i],
                          style: mn(13, c: slot == i ? C.mint : C.tx))))),
          ]),
          gap(18),
          Btn('Book a viewing',
              p: true,
              h: 52,
              fs: 16,
              r: 14,
              full: true,
              on: () =>
                  widget.onBookViewing?.call(viewingDate, viewingTimes[slot])),
          gap(18),
          Row(children: [
            Expanded(
                child:
                    Btn('Message', h: 48, fs: 15, r: 14, on: widget.onMessage)),
            gw(10),
            Expanded(
                child: Btn('Call', h: 48, fs: 15, r: 14, on: widget.onCall))
          ]),
          gap(18),
          Center(
              child: Text('Free to book. You can cancel anytime.',
                  style: mn(13, c: C.t2))),
        ]),
        r: 24,
        blur: 20,
        op: .7,
        bd: white(.1),
        pad: const EdgeInsets.all(24),
      ),
    );

    return Shell(
      side: false,
      maxW: 1200,
      pad: const EdgeInsets.fromLTRB(32, 24, 32, 56),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          glassPill('Back to results',
              lead: Icons.arrow_back, on: () => go('home')),
          Row(children: [
            roundBtn(Icons.ios_share, on: widget.onShare),
            gw(10),
            GestureDetector(
                onTap: widget.onToggleFavorite,
                child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                        color: a(const Color(0xFF3A1B19), .85),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: C.line)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(
                          widget.isFavorite
                              ? Icons.favorite
                              : Icons.favorite_border,
                          size: 18,
                          color: C.red),
                      gw(8),
                      Text(widget.isFavorite ? 'Saved' : 'Save',
                          style: mn(14, w: w7, c: C.red))
                    ]))),
          ]),
        ]),
        gap(24),
        Rise(
          SizedBox(
            height: 414,
            child: Row(children: [
              Expanded(
                  flex: 2,
                  child: tile(const [Color(0xFF5AAEE8), Color(0xFF1B4E80)],
                      tag: listing == null
                          ? 'Available'
                          : isRent
                              ? 'For rent'
                              : 'For sale',
                      h: 414,
                      imageUrl: listing?.imageUrl)),
              gw(14),
              Expanded(
                  child: Column(
                      children: [
                tile(const [Color(0xFF4A98DD), Color(0xFF173F6C)],
                    h: 200, imageUrl: listing?.imageUrl),
                gw(14),
                tile(const [Color(0xFF4A98DD), Color(0xFF12365E)],
                    h: 200, imageUrl: listing?.imageUrl)
              ].map((e) => e is SizedBox ? gap(14) : e).toList())),
              gw(14),
              Expanded(
                  child: Column(children: [
                tile(const [Color(0xFF3F86CC), Color(0xFF12365E)],
                    h: 200, imageUrl: listing?.imageUrl),
                gap(14),
                tile(const [],
                    h: 200,
                    custom: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.photo_library_outlined,
                          size: 28, color: C.tx),
                      gap(6),
                      Text('Show all photos', style: mn(15, w: w7))
                    ]),
                    imageUrl: listing?.imageUrl),
              ])),
            ]),
          ),
        ),
        gap(24),
        if (wide)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: left),
            gw(32),
            SizedBox(width: 380, child: book)
          ])
        else
          Column(children: [left, gap(32), book]),
      ]),
    );
  }
}
