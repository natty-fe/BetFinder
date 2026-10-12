// SCREEN: Landing
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/core.dart';
import '../features/properties/domain/entities/property_listing.dart';
import '../widgets/atmosphere.dart';
import '../widgets/property_card.dart';

// ═════════════════════════ SCREEN 0: LANDING ═════════════════════════
class LandingScreen extends StatefulWidget {
  const LandingScreen({
    super.key,
    this.featuredListings,
    this.onOpenListing,
    this.onSearch,
  });

  final List<PropertyListing>? featuredListings;
  final ValueChanged<PropertyListing>? onOpenListing;
  final void Function({
    required bool rent,
    required String location,
    required String propertyType,
    required int? maxBudget,
  })? onSearch;

  @override
  State<LandingScreen> createState() => _LandS();
}

class _LandS extends State<LandingScreen> {
  bool rent = true;
  String type = 'All property types';
  String location = '';
  String maxBudget = '';
  final GlobalKey featKey = GlobalKey(), howKey = GlobalKey();

  void _search({bool? forRent}) {
    final budget = int.tryParse(maxBudget.trim());
    widget.onSearch?.call(
      rent: forRent ?? rent,
      location: location.trim(),
      propertyType: type,
      maxBudget: budget != null && budget > 0 ? budget : null,
    );
    if (widget.onSearch == null) go('home');
  }

  void jump(GlobalKey k) {
    final c = k.currentContext;
    if (c != null) {
      Scrollable.ensureVisible(c,
          duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    }
  }

  Widget logo(double s) => Image.asset('assets/logo/logo_square_128.png',
      width: s,
      height: s,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, __, ___) =>
          Icon(Icons.home_work_rounded, size: s - 8, color: C.mint));

  Widget link(String t, VoidCallback on) => TextButton(
      onPressed: on,
      style: TextButton.styleFrom(
          foregroundColor: C.mint,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
      child: Text(t, style: mn(14.5, w: w7, c: C.body)));

  Widget navBar(bool nw) => Glass(
        Row(children: [
          logo(38),
          gw(10),
          Text('Yenebet', style: fr(22, h: 1.2)),
          const Spacer(),
          if (!nw) ...[
            link('Rent', () => _search(forRent: true)),
            link('Buy', () => _search(forRent: false)),
            link('How it works', () => jump(howKey)),
            link('Open the app', () => go('home')),
            const Spacer()
          ],
          Btn('List a property', h: 42, fs: 14, on: () => go('profile')),
        ]),
        r: 18,
        blur: 18,
        op: .6,
        pad: const EdgeInsets.fromLTRB(14, 9, 12, 9),
      );

  Widget field(
    String label,
    String hint, {
    Widget? child,
    ValueChanged<String>? onChanged,
  }) =>
      SizedBox(
        width: 230,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: mn(12.5, c: C.body)),
          gap(6),
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
                color: white(.09),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: white(.22))),
            child: child ??
                Align(
                    alignment: Alignment.centerLeft,
                    child: TextField(
                        onChanged: onChanged,
                        style: mn(15, w: w4),
                        cursorColor: C.mint,
                        decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: hint,
                            hintStyle: mn(15, w: w4, c: C.t2),
                            isCollapsed: true))),
          ),
        ]),
      );

  Widget typeDrop() => DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: type,
          isExpanded: true,
          dropdownColor: C.raise,
          iconEnabledColor: C.t2,
          style: mn(15, w: w4),
          items: [
            for (final t in [
              'All property types',
              'Apartment',
              'Villa',
              'Studio'
            ])
              DropdownMenuItem(value: t, child: Text(t))
          ],
          onChanged: (v) => setState(() => type = v ?? type),
        ),
      );

  Widget searchCard() => Glass(
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Text('Find your place', style: mn(17, w: w8))),
                chip('Rent', rent, () => setState(() => rent = true)),
                chip('Buy', !rent, () => setState(() => rent = false)),
                Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child:
                        Text('ETHIOPIA', style: mn(11, w: w8, c: C.t2, ls: 2))),
              ]),
          gap(16),
          Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                field('Location', 'e.g. Bole, Addis Ababa',
                    onChanged: (value) => location = value),
                field('Property type', '', child: typeDrop()),
                field('Maximum budget (ETB)', 'e.g. 25000',
                    onChanged: (value) => maxBudget = value),
                Btn('Search properties', p: true, h: 48, fs: 15, on: _search),
              ]),
        ]),
        r: 22,
        blur: 22,
        op: .62,
        pad: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      );

  Widget hero(bool nw) => Padding(
        padding: EdgeInsets.only(top: nw ? 36 : 64, bottom: nw ? 8 : 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('YOUR NEXT CHAPTER STARTS HERE',
              style: mn(12.5, w: w8, c: C.mint, ls: 2)),
          gap(14),
          ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Text('Find a place to call home.',
                  style: fr(nw ? 40 : 66, h: 1.04))),
          gap(18),
          ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Text(
                  'Discover homes to rent or buy across Ethiopia. Find the right place, in the right neighborhood, at the right price.',
                  style: mn(17, w: w4, c: C.body, h: 1.5))),
          gap(26),
          Btn('Explore featured homes',
              ic: Icons.north_east, on: () => jump(featKey)),
          gap(20),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: C.mint,
                    boxShadow: [
                      BoxShadow(color: a(C.mint, .25), spreadRadius: 4)
                    ])),
            gw(12),
            Text('A simpler way to find your next home',
                style: mn(14, w: w4, c: C.body)),
          ]),
          gap(nw ? 28 : 40),
          searchCard(),
        ]),
      );

  Widget featured(BuildContext context) {
    const gA = [Color(0xFF3F86CC), Color(0xFF12365E)],
        gB = [Color(0xFF4A98DD), Color(0xFF173F6C)];
    return Column(
        key: featKey,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('A PLACE FOR EVERY CHAPTER',
              style: mn(12, w: w8, c: C.t2, ls: 1.6)),
          gap(8),
          Text('Homes worth coming home to.', style: fr(38)),
          gap(8),
          Text('A few of the homes you can discover on Yenebet.',
              style: mn(15, w: w4, c: C.t2)),
          gap(24),
          gridN(
              context,
              3,
              widget.featuredListings == null
                  ? [
                      const Prop(
                          'ETB 14,400',
                          '/ month',
                          'Modern 2-bedroom apartment near Bole Medhanialem',
                          'Bole Medhanialem, Addis Ababa',
                          ['2 bd', '2 ba', '60 m²'],
                          'New',
                          gA),
                      const Prop(
                          'ETB 4,940,000',
                          '',
                          '3-bedroom residential building',
                          'CMC, Addis Ababa',
                          ['3 bd', '2 ba', '140 m²'],
                          'For sale',
                          gB),
                      const Prop(
                          'ETB 17,800',
                          '/ month',
                          'Family villa with private garden and parking',
                          'Ayat Zone 6, Addis Ababa',
                          ['3 bd', '3 ba', '75 m²'],
                          'For rent',
                          gB,
                          heart: 1,
                          flip: true),
                    ]
                  : widget.featuredListings!
                      .take(3)
                      .toList()
                      .asMap()
                      .entries
                      .map((entry) {
                      final listing = entry.value;
                      final rentListing =
                          listing.purpose == ListingPurpose.rent;
                      final gradient = entry.key == 0 ? gA : gB;
                      return Prop(
                        'ETB ${NumberFormat.decimalPattern().format(listing.priceEtb)}',
                        rentListing ? '/ month' : '',
                        listing.title,
                        listing.locationLabel,
                        [
                          '${listing.bedrooms} bd',
                          '${listing.bathrooms} ba',
                          '${listing.areaSquareMeters} m²',
                        ],
                        rentListing ? 'For rent' : 'For sale',
                        gradient,
                        onTap: widget.onOpenListing == null
                            ? null
                            : () => widget.onOpenListing!(listing),
                      );
                    }).toList()),
          gap(18),
          Btn('Browse all properties',
              ic: Icons.north_east, on: () => go('home')),
        ]);
  }

  Widget how() {
    const items = [
      (
        Icons.place_outlined,
        'Local search that makes sense',
        'Find homes by area, neighborhood and price.'
      ),
      (
        Icons.verified_outlined,
        'Trust comes first',
        'Clear listing details and meaningful seller verification.'
      ),
      (
        Icons.favorite_border,
        'Keep your favorites close',
        'Save properties and revisit the places you love.'
      ),
      (
        Icons.notifications_none,
        'Never miss a rent day',
        'Reminders that grow louder as time runs out.'
      ),
    ];
    return Glass(
      key: howKey,
      Wrap(spacing: 28, runSpacing: 22, children: [
        for (final it in items)
          SizedBox(
            width: 250,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                      color: a(C.mint, .16),
                      borderRadius: BorderRadius.circular(13)),
                  child: Icon(it.$1, size: 20, color: C.mint)),
              gw(13),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(it.$2, style: mn(15, w: w7)),
                    gap(3),
                    Text(it.$3, style: mn(13.5, w: w4, c: C.t2))
                  ])),
            ]),
          ),
      ]),
      r: 20,
      blur: 18,
      op: .6,
      pad: const EdgeInsets.all(26),
    );
  }

  Widget cta() => Container(
        padding: const EdgeInsets.all(34),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: white(.12)),
            gradient:
                lg([const Color(0xFF0B2038), const Color(0xFF1C5F96)], 120)),
        child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 24,
            runSpacing: 18,
            children: [
              Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Have a property to share?', style: fr(30)),
                    gap(8),
                    Text('Help someone find their next place to call home.',
                        style: mn(15, w: w4, c: white(.78)))
                  ]),
              Btn('List your property',
                  p: true, ic: Icons.north_east, on: () => go('profile')),
            ]),
      );

  Widget footer() => Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 24,
          runSpacing: 12,
          children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              logo(32),
              gw(8),
              Text('Yenebet', style: fr(18, h: 1.2))
            ]),
            Text('Made for finding home in Ethiopia.',
                style: mn(13.5, w: w4, c: C.body)),
            TextButton(
                onPressed: () => go('home'),
                child: Text('Open the app', style: mn(14, w: w7, c: C.mint))),
            Text('© ${DateTime.now().year} Yenebet',
                style: mn(13.5, w: w4, c: C.body)),
          ]);

  @override
  Widget build(BuildContext context) {
    final nw = narrow(context, 760);
    return Scaffold(
      backgroundColor: C.bg,
      body: Stack(children: [
        const Bg(),
        Positioned.fill(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(nw ? 16 : 24, 18, nw ? 16 : 24, 0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      navBar(nw),
                      hero(nw),
                      gap(56),
                      featured(context),
                      gap(48),
                      how(),
                      gap(48),
                      cta(),
                      gap(32),
                      footer(),
                      gap(28),
                    ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
