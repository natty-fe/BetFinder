// Yenebet - Midnight Forest dark theme. One file: Home, Listing, Profile, Notifications.
// ignore_for_file: curly_braces_in_flow_control_structures, deprecated_member_use, prefer_const_constructors, prefer_const_literals_to_create_immutables, prefer_function_declarations_over_variables, use_full_hex_values_for_flutter_colors

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:betfinder/features/properties/domain/entities/property_listing.dart';

// ───────────────────────── tokens ─────────────────────────
class C {
  static const bg = Color(0xFF06110D),
      card = Color(0xFF0C1B15),
      raise = Color(0xFF12271F),
      line = Color(0xFF1D3A2E);
  static const tx = Color(0xFFEAF5EE),
      t2 = Color(0xFF9DB8A9),
      body = Color(0xFFC6DBCE);
  static const mint = Color(0xFF2FD9B0),
      ink = Color(0xFF04201A),
      red = Color(0xFFFF8A80);
  static const g = Color(0xFF4ADE80),
      y = Color(0xFFFACC15),
      o = Color(0xFFFB923C),
      r = Color(0xFFF87171);
}

const ease = Cubic(.2, .8, .2, 1);
const w4 = FontWeight.w400,
    w6 = FontWeight.w600,
    w7 = FontWeight.w700,
    w8 = FontWeight.w800;
final route = ValueNotifier<String>('home');
void go(String r) => route.value = r;

TextStyle mn(double s,
        {FontWeight w = w6, Color c = C.tx, double? h, double? ls}) =>
    GoogleFonts.manrope(
        fontSize: s, fontWeight: w, color: c, height: h, letterSpacing: ls);
TextStyle fr(double s, {Color c = C.tx, double h = 1.1}) =>
    GoogleFonts.fraunces(fontSize: s, fontWeight: w6, color: c, height: h);

LinearGradient lg(List<Color> c, [double deg = 160, List<double>? s]) {
  final a = deg * math.pi / 180, e = Alignment(math.sin(a), -math.cos(a));
  return LinearGradient(
      begin: Alignment(-e.x, -e.y), end: e, colors: c, stops: s);
}

Widget cc(Widget w) => Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [w]);
Widget gap(double h) => SizedBox(height: h);
Widget gw(double w) => SizedBox(width: w);
Color a(Color c, double o) => c.withOpacity(o);
final white = (double o) => Colors.white.withOpacity(o);

class YenebetPreviewScreen extends StatefulWidget {
  const YenebetPreviewScreen({super.key});

  @override
  State<YenebetPreviewScreen> createState() => _YenebetPreviewScreenState();
}

class _YenebetPreviewScreenState extends State<YenebetPreviewScreen> {
  @override
  void initState() {
    super.initState();
    route.value = 'home';
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: C.bg,
          useMaterial3: true,
        ),
        child: ValueListenableBuilder<String>(
          valueListenable: route,
          builder: (_, r, __) => switch (r) {
            'listing' => const ListingScreen(),
            'profile' => const ProfileScreen(),
            'notif' => const NotifScreen(),
            _ => const HomeScreen(),
          },
        ),
      );
}

class YenebetHomeContent extends StatelessWidget {
  final List<PropertyListing> listings;
  final bool isLoading;
  final Set<String> favoriteIds;
  final String userName;
  final String location;
  final int selectedPurpose;
  final int selectedPropertyType;
  final ValueChanged<int> onPurposeChanged;
  final ValueChanged<int> onPropertyTypeChanged;
  final VoidCallback onNotifications;
  final VoidCallback onSearch;
  final VoidCallback onBecomeSeller;
  final ValueChanged<PropertyListing> onOpenListing;
  final ValueChanged<PropertyListing> onFavoriteToggle;

  const YenebetHomeContent({
    super.key,
    required this.listings,
    required this.isLoading,
    required this.favoriteIds,
    required this.userName,
    required this.location,
    required this.selectedPurpose,
    required this.selectedPropertyType,
    required this.onPurposeChanged,
    required this.onPropertyTypeChanged,
    required this.onNotifications,
    required this.onSearch,
    required this.onBecomeSeller,
    required this.onOpenListing,
    required this.onFavoriteToggle,
  });

  @override
  Widget build(BuildContext context) {
    final narrowLayout = narrow(context, 620);
    final sections = <Widget>[];
    if (listings.isNotEmpty) {
      sections.add(_YenebetFeaturedProperty(
        listing: listings.first,
        isFavorite: favoriteIds.contains(listings.first.id),
        onTap: () => onOpenListing(listings.first),
        onFavorite: () => onFavoriteToggle(listings.first),
      ));
      sections.add(gap(24));
      sections.add(sectionHead('Nearby properties'));
      sections.add(gap(16));
      sections.add(gridN(
        context,
        3,
        [
          for (final listing in listings.take(3))
            _YenebetPropertyCard(
              listing: listing,
              isFavorite: favoriteIds.contains(listing.id),
              onTap: () => onOpenListing(listing),
              onFavorite: () => onFavoriteToggle(listing),
            ),
        ],
        g: 16,
      ));
      if (listings.length > 3) {
        sections
          ..add(gap(26))
          ..add(sectionHead('Recently added'))
          ..add(gap(16))
          ..add(gridN(
            context,
            3,
            [
              for (final listing in listings.skip(3).take(6))
                _YenebetPropertyCard(
                  listing: listing,
                  isFavorite: favoriteIds.contains(listing.id),
                  onTap: () => onOpenListing(listing),
                  onFavorite: () => onFavoriteToggle(listing),
                ),
            ],
            g: 16,
          ));
      }
    } else {
      sections.add(
        Glass(
          Column(
            children: [
              if (isLoading)
                const CircularProgressIndicator(color: C.mint)
              else
                const Icon(Icons.home_work_outlined, color: C.mint, size: 38),
              gap(12),
              Text(
                isLoading
                    ? 'Finding homes for you…'
                    : 'No properties match these filters yet.',
                style: mn(16, c: C.body),
                textAlign: TextAlign.center,
              ),
              if (!isLoading) ...[
                gap(14),
                Btn('Search all properties', p: true, on: onSearch),
              ],
            ],
          ),
          r: 22,
          blur: 18,
          op: .56,
          pad: const EdgeInsets.all(28),
        ),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        narrowLayout ? 18 : 28,
        22,
        narrowLayout ? 18 : 28,
        38,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: glassPill(
                      location,
                      lead: Icons.place_outlined,
                      trail: Icons.expand_more,
                    ),
                  ),
                  gw(12),
                  Bell(on: onNotifications),
                ],
              ),
              gap(24),
              Text(
                  userName.isEmpty ? 'Welcome home' : 'Welcome back, $userName',
                  style: mn(14, c: C.t2)),
              gap(6),
              Text.rich(
                TextSpan(
                  style: fr(narrowLayout ? 32 : 40),
                  children: [
                    const TextSpan(text: 'Find a home that feels '),
                    TextSpan(
                      text: 'like yours',
                      style: fr(narrowLayout ? 32 : 40, c: C.mint),
                    ),
                  ],
                ),
              ),
              gap(24),
              Hov(
                r: 18,
                onTap: onSearch,
                b: (_) => Glass(
                  Container(
                    constraints: const BoxConstraints(minHeight: 58),
                    padding: const EdgeInsets.fromLTRB(18, 0, 8, 0),
                    child: Row(
                      children: [
                        const Icon(Icons.search, color: C.t2),
                        gw(12),
                        Expanded(
                          child: Text(
                            'Search by area, price or property type',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: mn(14, w: w4, c: C.t2),
                          ),
                        ),
                        Btn('Filters', ic: Icons.tune, fs: 13, on: onSearch),
                      ],
                    ),
                  ),
                  r: 18,
                  blur: 18,
                  op: .7,
                ),
              ),
              gap(18),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  chip('Rent', selectedPurpose == 0, () => onPurposeChanged(0)),
                  chip('Sale', selectedPurpose == 1, () => onPurposeChanged(1)),
                  Container(width: 1, height: 24, color: C.line),
                  for (var i = 0; i < 4; i++)
                    chip(
                      ['All types', 'Apartment', 'Villa', 'Studio'][i],
                      selectedPropertyType == i,
                      () => onPropertyTypeChanged(i),
                    ),
                ],
              ),
              gap(22),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Browse by area', style: mn(14, c: C.t2)),
                  for (final area in [
                    'Bole',
                    'Sarbet',
                    'Ayat',
                    'CMC',
                    'Piassa',
                    'Kazanchis',
                  ])
                    Hov(
                      onTap: onSearch,
                      b: (_) => pill(
                        area,
                        fg: C.body,
                        bd: C.line,
                        bg: C.card,
                      ),
                    ),
                ],
              ),
              gap(24),
              ...sections,
              gap(26),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
                decoration: BoxDecoration(
                  color: C.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: C.line),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 14,
                  children: [
                    SizedBox(
                      width: narrowLayout ? double.infinity : 650,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Own a property?', style: mn(16, w: w8)),
                          gap(4),
                          Text(
                            'Enable seller mode and list it in minutes. You keep your renter features.',
                            style: mn(14, c: C.t2),
                          ),
                        ],
                      ),
                    ),
                    Btn(
                      'Become a seller',
                      p: true,
                      fs: 15,
                      pad: 22,
                      on: onBecomeSeller,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _YenebetFeaturedProperty extends StatelessWidget {
  final PropertyListing listing;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  const _YenebetFeaturedProperty({
    required this.listing,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
  });

  @override
  Widget build(BuildContext context) => Hov(
        r: 24,
        lift: 5,
        onTap: onTap,
        b: (hovering) => Glass(
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 680;
                final image = _YenebetListingImage(
                  listing: listing,
                  height: stacked ? 220 : 320,
                );
                final details = Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          softPill(listing.purpose == ListingPurpose.rent
                              ? 'For rent'
                              : 'For sale'),
                          pill(_yenebetPropertyType(listing.type),
                              fg: C.t2, bd: C.line),
                        ],
                      ),
                      gap(14),
                      Text(listing.title, style: fr(25)),
                      gap(8),
                      Text(listing.locationLabel, style: mn(14, c: C.t2)),
                      gap(14),
                      Text(
                        'ETB ${NumberFormat.decimalPattern().format(listing.priceEtb)}${listing.purpose == ListingPurpose.rent ? ' / month' : ''}',
                        style: mn(22, w: w8, c: C.mint),
                      ),
                      gap(12),
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 12,
                              children: [
                                Text('${listing.bedrooms} bd',
                                    style: mn(13, c: C.t2)),
                                Text('${listing.bathrooms} ba',
                                    style: mn(13, c: C.t2)),
                                Text('${listing.areaSquareMeters} m²',
                                    style: mn(13, c: C.t2)),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: isFavorite
                                ? 'Remove from favorites'
                                : 'Save to favorites',
                            onPressed: onFavorite,
                            icon: Icon(
                              isFavorite
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: isFavorite ? C.r : C.tx,
                            ),
                          ),
                        ],
                      ),
                      gap(8),
                      Btn('View details', p: true, on: onTap),
                    ],
                  ),
                );
                return Container(
                  decoration: BoxDecoration(
                    gradient: lg([C.card, C.raise], 140),
                    border:
                        Border.all(color: hovering ? a(C.mint, .65) : C.line),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: stacked
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [image, details],
                        )
                      : Row(
                          children: [
                            Expanded(flex: 6, child: image),
                            Expanded(flex: 5, child: details),
                          ],
                        ),
                );
              },
            ),
          ),
          r: 22,
          blur: 18,
          op: .56,
          bd: hovering ? a(C.mint, .6) : C.line,
        ),
      );
}

class _YenebetPropertyCard extends StatelessWidget {
  final PropertyListing listing;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  const _YenebetPropertyCard({
    required this.listing,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
  });

  @override
  Widget build(BuildContext context) => Hov(
        r: 20,
        lift: 6,
        onTap: onTap,
        b: (hovering) => Glass(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  _YenebetListingImage(listing: listing, height: 190),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: IconButton.filledTonal(
                      tooltip: isFavorite
                          ? 'Remove from favorites'
                          : 'Save to favorites',
                      onPressed: onFavorite,
                      icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite ? C.r : C.tx,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: softPill(listing.purpose == ListingPurpose.rent
                        ? 'For rent'
                        : 'For sale'),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ETB ${NumberFormat.decimalPattern().format(listing.priceEtb)}${listing.purpose == ListingPurpose.rent ? ' / month' : ''}',
                      style: mn(17, w: w8, c: C.mint),
                    ),
                    gap(8),
                    Text(
                      listing.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: mn(16, w: w7),
                    ),
                    gap(6),
                    Text(
                      listing.locationLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: mn(13, c: C.t2),
                    ),
                    gap(12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      children: [
                        Text('${listing.bedrooms} bd', style: mn(12, c: C.t2)),
                        Text('${listing.bathrooms} ba', style: mn(12, c: C.t2)),
                        Text('${listing.areaSquareMeters} m²',
                            style: mn(12, c: C.t2)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          r: 18,
          blur: 18,
          op: .56,
          bd: hovering ? a(C.mint, .6) : C.line,
        ),
      );
}

class _YenebetListingImage extends StatelessWidget {
  final PropertyListing listing;
  final double height;

  const _YenebetListingImage({required this.listing, required this.height});

  @override
  Widget build(BuildContext context) {
    final imageUrl = listing.imageUrl.trim();
    return SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: lg(const [Color(0xFF2F8F6B), Color(0xFF0F2A20)]),
        ),
        child: imageUrl.isEmpty
            ? const Center(
                child: Icon(Icons.home_work_outlined,
                    size: 58, color: Color(0x66FFFFFF)),
              )
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(Icons.home_work_outlined,
                      size: 58, color: Color(0x66FFFFFF)),
                ),
              ),
      ),
    );
  }
}

class YenebetPropertyDetailContent extends StatefulWidget {
  final PropertyListing listing;
  final String description;
  final bool isTranslating;
  final bool showAmharic;
  final VoidCallback onBack;
  final VoidCallback onFavorite;
  final VoidCallback onTranslate;
  final VoidCallback onBook;
  final VoidCallback onMessage;
  final VoidCallback? onOwner;

  const YenebetPropertyDetailContent({
    super.key,
    required this.listing,
    required this.description,
    required this.isTranslating,
    required this.showAmharic,
    required this.onBack,
    required this.onFavorite,
    required this.onTranslate,
    required this.onBook,
    required this.onMessage,
    required this.onOwner,
  });

  @override
  State<YenebetPropertyDetailContent> createState() =>
      _YenebetPropertyDetailContentState();
}

class _YenebetPropertyDetailContentState
    extends State<YenebetPropertyDetailContent> {
  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;
    final price = NumberFormat.decimalPattern().format(listing.priceEtb);
    final wide = !narrow(context, 980);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            softPill(listing.purpose == ListingPurpose.rent
                ? 'For rent'
                : 'For sale'),
            pill(_yenebetPropertyType(listing.type), fg: C.t2, bd: C.line),
            if (listing.isVerified)
              pill('Verified', bg: a(C.mint, .14), fg: C.mint),
          ],
        ),
        gap(16),
        Text(listing.title, style: fr(wide ? 40 : 30)),
        gap(8),
        Row(
          children: [
            const Icon(Icons.place_outlined, size: 18, color: C.t2),
            gw(8),
            Expanded(
              child: Text(listing.locationLabel, style: mn(15, c: C.t2)),
            ),
          ],
        ),
        gap(22),
        gridN(
          context,
          3,
          [
            _detailStat('${listing.bedrooms}', 'Bedrooms'),
            _detailStat('${listing.bathrooms}', 'Bathrooms'),
            _detailStat('${listing.areaSquareMeters} m²', 'Living area'),
          ],
          g: 12,
        ),
        gap(26),
        h2('About this home'),
        gap(10),
        Text(widget.description, style: mn(15, w: w4, c: C.body, h: 1.7)),
        gap(10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: widget.isTranslating ? null : widget.onTranslate,
            icon: widget.isTranslating
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: C.mint,
                    ),
                  )
                : const Icon(Icons.translate, color: C.mint),
            label: Text(
              widget.showAmharic ? 'English' : 'አማርኛ',
              style: mn(13, c: C.mint),
            ),
          ),
        ),
        gap(16),
        h2('Location'),
        gap(12),
        Container(
          height: 190,
          decoration: BoxDecoration(
            color: C.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: C.line),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: CustomPaint(
              painter: const GridBg(44),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on, color: C.mint, size: 34),
                    gap(8),
                    Text('${listing.city}, ${listing.region}',
                        style: mn(15, w: w7)),
                    gap(4),
                    Text('Approximate area shown', style: mn(12, c: C.t2)),
                  ],
                ),
              ),
            ),
          ),
        ),
        gap(18),
        Hov(
          r: 18,
          onTap: widget.onOwner,
          b: (_) => Glass(
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: C.raise,
                  child: Icon(Icons.person_outline, color: C.mint),
                ),
                gw(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          listing.sellerName.isEmpty
                              ? 'Property owner'
                              : listing.sellerName,
                          style: mn(15, w: w7)),
                      gap(3),
                      Text('View owner profile', style: mn(13, c: C.t2)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: C.t2),
              ],
            ),
            r: 18,
            blur: 16,
            op: .56,
            pad: const EdgeInsets.all(16),
          ),
        ),
      ],
    );

    final actions = Glass(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: 'ETB $price', style: mn(28, w: w8)),
                if (listing.purpose == ListingPurpose.rent)
                  TextSpan(text: ' / month', style: mn(14, c: C.t2)),
              ],
            ),
          ),
          gap(18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: C.raise,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: C.line),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: C.mint,
                  child: Text(
                    listing.sellerName.isEmpty
                        ? 'O'
                        : listing.sellerName[0].toUpperCase(),
                    style: mn(16, w: w8, c: C.ink),
                  ),
                ),
                gw(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.sellerName.isEmpty
                            ? 'Property owner'
                            : listing.sellerName,
                        style: mn(14, w: w7),
                      ),
                      Text('Listed by owner', style: mn(12, c: C.t2)),
                    ],
                  ),
                ),
                if (listing.isVerified)
                  pill('Verified', bg: a(C.mint, .14), fg: C.mint),
              ],
            ),
          ),
          gap(18),
          Btn(
            'Book a viewing',
            p: true,
            h: 52,
            fs: 15,
            r: 14,
            full: true,
            on: widget.onBook,
          ),
          gap(10),
          Btn(
            'Message owner',
            h: 48,
            fs: 14,
            r: 14,
            full: true,
            on: widget.onMessage,
          ),
          gap(10),
          Btn(
            'Save this home',
            h: 48,
            fs: 14,
            r: 14,
            full: true,
            ic: Icons.favorite_border,
            on: widget.onFavorite,
          ),
        ],
      ),
      r: 24,
      blur: 20,
      op: .56,
      bd: C.line,
      pad: const EdgeInsets.all(22),
    );

    return Scaffold(
      backgroundColor: C.bg,
      body: Stack(
        children: [
          const Positioned.fill(child: Bg()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: widget.onBack,
                        icon: const Icon(Icons.arrow_back),
                      ),
                      const Spacer(),
                      IconButton.filledTonal(
                        tooltip: 'Save this home',
                        onPressed: widget.onFavorite,
                        icon: const Icon(Icons.favorite_border),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1100),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(26),
                              child: _YenebetListingImage(
                                listing: listing,
                                height: wide ? 360 : 230,
                              ),
                            ),
                            gap(24),
                            if (wide)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 7, child: details),
                                  gw(24),
                                  SizedBox(width: 330, child: actions),
                                ],
                              )
                            else ...[
                              details,
                              gap(22),
                              actions,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailStat(String value, String label) => Glass(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: mn(22, w: w8, c: C.mint)),
            gap(4),
            Text(label, style: mn(13, c: C.t2)),
          ],
        ),
        r: 14,
        blur: 14,
        op: .56,
        bd: C.line,
        pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      );
}

String _yenebetPropertyType(PropertyType type) => switch (type) {
      PropertyType.apartment => 'Apartment',
      PropertyType.villa => 'Villa',
      PropertyType.house => 'House',
      PropertyType.condominium => 'Condominium',
      PropertyType.sharedHouse => 'Shared house',
      PropertyType.commercial => 'Commercial',
      PropertyType.office => 'Office',
      PropertyType.land => 'Land',
    };

// ───────────────────────── atmosphere ─────────────────────────
class Bg extends StatefulWidget {
  const Bg({super.key});
  @override
  State<Bg> createState() => _BgS();
}

class _BgS extends State<Bg> with SingleTickerProviderStateMixin {
  late final AnimationController k =
      AnimationController(vsync: this, duration: const Duration(seconds: 1000))
        ..repeat();
  @override
  void dispose() {
    k.dispose();
    super.dispose();
  }

  static const pd = [
    [.06, 13, -2],
    [.15, 17, -9],
    [.24, 12, -5],
    [.33, 19, -11],
    [.42, 14, -1],
    [.51, 16, -7],
    [.60, 12, -4],
    [.69, 18, -10],
    [.78, 15, -3],
    [.87, 13, -8],
    [.94, 17, -6],
    [.48, 20, -13]
  ];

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
                  double sw(double per) =>
                      (1 - math.cos(2 * math.pi * t / per)) / 2;
                  final u = sw(100);
                  Widget blob(double sz, double l, double tp, Color c,
                      double per, double dx, double dy, double sc) {
                    final q = sw(per);
                    return Positioned(
                      left: l + dx * q,
                      top: tp + dy * q,
                      child: Transform.scale(
                        scale: 1 + (sc - 1) * q,
                        child: Container(
                            width: sz,
                            height: sz,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                    colors: [c, a(c, 0)],
                                    stops: const [.3, 1]))),
                      ),
                    );
                  }

                  return Stack(children: [
                    Positioned.fill(
                      child: Transform.translate(
                        offset: Offset(-.03 * w * u, -.02 * h * u),
                        child: Transform.scale(
                            scale: 1.08 + .12 * u,
                            child: Image.asset('assets/yenebet-preview/bg.jpg',
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const SizedBox())),
                      ),
                    ),
                    Positioned.fill(
                        child: DecoratedBox(
                            decoration: BoxDecoration(
                                gradient: RadialGradient(
                                    center: const Alignment(0, -.3),
                                    radius: 1.15,
                                    colors: [
                          const Color(0x00020604),
                          a(const Color(0xFF020604), .6)
                        ],
                                    stops: const [
                          .45,
                          1
                        ])))),
                    blob(520, -120, 40, a(C.mint, .22 * .7), 18, 160, 100, 1.3),
                    blob(
                        560,
                        w - 560 + 160,
                        320,
                        a(const Color(0xFFFFC478), .16 * .7),
                        22,
                        -180,
                        -80,
                        .9),
                    blob(420, w * .4, h - 420 + 120,
                        a(const Color(0xFF5ADC96), .12 * .7), 26, -90, 120, 1),
                    Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 240,
                        child: CustomPaint(painter: Sky(t))),
                    for (final p in pd)
                      Builder(builder: (_) {
                        final f = ((t - p[2]) / p[1]) % 1.0;
                        final o = f < .15 ? .9 * f / .15 : .9 * (1 - f) / .85;
                        return Positioned(
                          left: w * (p[0] as double),
                          top: h + 16 - 1100 * f,
                          child: Opacity(
                              opacity: o.clamp(0.0, 1.0),
                              child: Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: C.mint,
                                      boxShadow: [
                                        BoxShadow(color: C.mint, blurRadius: 12)
                                      ]))),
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
  static const back = [
    [-20, 141, 90, 99],
    [76, 154, 111, 86],
    [188, 92, 122, 148],
    [311, 86, 93, 154],
    [404, 96, 128, 144],
    [535, 149, 72, 91],
    [613, 152, 96, 88],
    [712, 90, 75, 150],
    [793, 88, 73, 152],
    [867, 132, 130, 108],
    [1007, 86, 110, 154],
    [1117, 86, 106, 154],
    [1229, 132, 73, 108],
    [1302, 143, 105, 97],
    [1411, 142, 96, 98]
  ];
  static const front = [
    [112, 146, 133, 94],
    [566, 152, 142, 88],
    [740, 158, 116, 82],
    [940, 150, 124, 90],
    [1110, 156, 126, 84],
    [1290, 148, 110, 92]
  ];
  static const roofs = [
    [-10, 144, 97, 35],
    [285, 176, 132, 43],
    [441, 175, 94, 34],
    [1030, 172, 90, 36],
    [1236, 176, 80, 32]
  ];
  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.scale(s.width / 1440, s.height / 240);
    final b = Paint()..color = const Color(0xFF0B1D16),
        f = Paint()..color = const Color(0xFF08130E);
    for (final r in back)
      c.drawRect(
          Rect.fromLTWH(r[0] * 1.0, r[1] * 1.0, r[2] * 1.0, r[3] * 1.0), b);
    final wins = <Offset>[];
    for (final r in front) {
      c.drawRect(
          Rect.fromLTWH(r[0] * 1.0, r[1] * 1.0, r[2] * 1.0, r[3] * 1.0), f);
      for (double x = r[0] + 14.0; x < r[0] + r[2] - 14; x += 37.5) {
        wins
          ..add(Offset(x, r[1] + 10.0))
          ..add(Offset(x, r[1] + 44.0));
      }
    }
    for (final r in roofs) {
      final p = Path()
        ..moveTo(r[0] * 1.0, r[1] * 1.0)
        ..lineTo(r[0] + r[2] / 2, r[1] - r[3] * 1.0)
        ..lineTo(r[0] + r[2] * 1.0, r[1] * 1.0)
        ..lineTo(r[0] + r[2] * 1.0, 240)
        ..lineTo(r[0] * 1.0, 240)
        ..close();
      c.drawPath(p, f);
      wins.add(Offset(r[0] + r[2] / 2 - 4.5, r[1] + 10.0));
    }
    for (var i = 0; i < wins.length; i++) {
      final dur = 3.7 + ((i * 13) % 25) / 10, dl = ((i * 37) % 60) / 10;
      final o = .12 + .83 * (1 - math.cos(2 * math.pi * (t + dl) / dur)) / 2;
      c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(wins[i].dx, wins[i].dy, 9, 12),
              const Radius.circular(1.5)),
          Paint()..color = a(const Color(0xFFFFD27A), o));
    }
    c.restore();
  }

  @override
  bool shouldRepaint(Sky o) => o.t != t;
}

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
        builder: (_, v, ch) => Opacity(
            opacity: v.clamp(0.0, 1.0),
            child: Transform.translate(
                offset: Offset(0, 24 * (1 - v)), child: ch)),
        child: child,
      );
}

class Hov extends StatefulWidget {
  final Widget Function(bool h) b;
  final double lift, dx, scale, rx, ry, r;
  final int ms; // hover animation time in ms (higher = slower)
  final VoidCallback? onTap;
  final bool shine, glow, press;
  const Hov(
      {super.key,
      required this.b,
      this.lift = 0,
      this.dx = 0,
      this.scale = 1,
      this.rx = 0,
      this.ry = 0,
      this.ms = 600,
      this.r = 20,
      this.onTap,
      this.shine = false,
      this.glow = true,
      this.press = false});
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
      if (w.rx != 0 || w.ry != 0)
        m.setEntry(3, 2, .001); // perspective only for widgets that tilt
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
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(w.r),
              boxShadow: h && w.glow
                  ? [
                      const BoxShadow(
                          color: Color(0xBF000000),
                          blurRadius: 50,
                          offset: Offset(0, 30),
                          spreadRadius: -16),
                      BoxShadow(color: a(C.mint, .22), blurRadius: 40)
                    ]
                  : const []),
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
                      child: const DecoratedBox(
                          decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  begin: Alignment(-1, -.4),
                                  end: Alignment(1, .4),
                                  colors: [
                            Color(0),
                            Color(0),
                            Color(0x1AFFFFFF),
                            Color(0),
                            Color(0)
                          ],
                                  stops: [
                            0,
                            .35,
                            .5,
                            .65,
                            1
                          ]))),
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
  const Glass(this.child,
      {super.key,
      this.r = 24,
      this.blur = 26,
      this.op = .52,
      this.pad = EdgeInsets.zero,
      this.bd,
      this.base,
      this.grad});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: pad,
            decoration: BoxDecoration(
                color: a(base ?? C.card, op),
                gradient: grad,
                borderRadius: BorderRadius.circular(r),
                border: Border.all(color: bd ?? white(.08))),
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
      path
        ..moveTo(0, 1)
        ..lineTo(s.width, 1);
    } else {
      path.addRRect(RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(r))
          .deflate(1));
    }
    final p = Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = line ? 2 : 1;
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
    final p = Paint()
      ..color = white(.04)
      ..strokeWidth = 1;
    for (double x = 0; x < s.width; x += step)
      c.drawLine(Offset(x, 0), Offset(x, s.height), p);
    for (double y = 0; y < s.height; y += step)
      c.drawLine(Offset(0, y), Offset(s.width, y), p);
  }

  @override
  bool shouldRepaint(GridBg o) => false;
}

Widget pill(String t,
        {Color? bg,
        Color fg = C.tx,
        Color? bd,
        double fs = 12,
        FontWeight w = w7,
        EdgeInsets pad =
            const EdgeInsets.symmetric(horizontal: 12, vertical: 5)}) =>
    Container(
        padding: pad,
        decoration: BoxDecoration(
            color: bg ?? C.raise,
            borderRadius: BorderRadius.circular(99),
            border: bd == null ? null : Border.all(color: bd)),
        child: Text(t, style: mn(fs, w: w, c: fg)));
Widget mintPill(String t) => pill(t, bg: C.mint, fg: C.ink, w: w8);
Widget softPill(String t) => pill(t, bg: a(C.mint, .14), fg: C.mint, w: w8);

Widget pin(String t,
        [Color? c, double bg = .12, double bd = .5, Widget? lead]) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
          color: c == null ? C.raise : a(c, bg),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: c == null ? C.line : a(c, bd))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (lead != null) ...[lead, gw(8)],
        Text(t, style: mn(13, w: w7, c: c ?? C.t2))
      ]),
    );

class Btn extends StatelessWidget {
  final String t;
  final bool p, dis, full;
  final double h, fs, r, pad;
  final IconData? ic;
  final VoidCallback? on;
  final Color? fg, bd, bg;
  const Btn(this.t,
      {super.key,
      this.p = false,
      this.dis = false,
      this.full = false,
      this.h = 44,
      this.fs = 14,
      this.r = 12,
      this.pad = 20,
      this.ic,
      this.on,
      this.fg,
      this.bd,
      this.bg});
  @override
  Widget build(BuildContext context) {
    final btn = Hov(
      r: r,
      scale: 1.07,
      press: true,
      onTap: dis ? null : on,
      b: (hv) {
        final col = p ? C.ink : (fg ?? C.tx);
        final inner = Container(
          height: h,
          padding: EdgeInsets.symmetric(horizontal: pad),
          decoration: BoxDecoration(
              color: p ? C.mint : (bg ?? C.raise),
              borderRadius: BorderRadius.circular(r),
              border: dis
                  ? null
                  : Border.all(
                      color: p
                          ? C.mint
                          : (hv
                              ? (fg == null ? C.mint : bd ?? C.line)
                              : (bd ?? C.line)))),
          child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (ic != null) ...[Icon(ic, size: 18, color: col), gw(8)],
                Flexible(
                    child: Text(t,
                        style: mn(fs, w: p ? w8 : w7, c: col),
                        overflow: TextOverflow.ellipsis)),
              ]),
        );
        return dis
            ? Opacity(
                opacity: .6,
                child: CustomPaint(
                    foregroundPainter: const Dash(C.line, r: 12), child: inner))
            : inner;
      },
    );
    return full ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}

Widget chip(String t, bool sel, VoidCallback on) => Hov(
      r: 99,
      scale: 1.07,
      press: true,
      onTap: on,
      b: (h) => Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
            color: sel ? C.mint : C.raise,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: sel || h ? C.mint : C.line)),
        child:
            cc(Text(t, style: mn(14, w: sel ? w7 : w6, c: sel ? C.ink : C.tx))),
      ),
    );

Widget areaChip(String t) => Hov(
      r: 99,
      scale: 1.07,
      press: true,
      b: (h) => Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
            color: a(C.card, .7),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: h ? C.mint : C.line)),
        child: cc(Text(t, style: mn(14, c: h ? C.mint : C.tx))),
      ),
    );

Widget roundBtn(IconData i, {Color? bg, VoidCallback? on, Color c = C.tx}) =>
    Hov(
      r: 99,
      scale: 1.07,
      press: true,
      onTap: on,
      b: (_) => Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bg,
              border: Border.all(color: C.line)),
          child: Icon(i, size: 20, color: c)),
    );

Widget glassPill(String t,
        {IconData? lead, IconData? trail, VoidCallback? on}) =>
    Hov(
      r: 99,
      scale: 1.07,
      press: true,
      onTap: on,
      glow: false,
      b: (_) => Glass(
        Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (lead != null) ...[
                Icon(lead, size: 18, color: C.mint),
                gw(10)
              ],
              Text(t, style: mn(15, w: w7)),
              if (trail != null) ...[
                gw(10),
                Icon(trail, size: 18, color: C.t2)
              ],
            ])),
        r: 99,
        blur: 18,
      ),
    );

Widget lbl(String t) => Text(t, style: mn(12, w: w7, c: C.t2, ls: .96));
Widget h2(String t) => Text(t, style: fr(26));
Widget iconBox(IconData i,
        {double s = 40, double r = 12, Color? c, Color? bg}) =>
    Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
            color: bg ?? a(C.mint, .12),
            borderRadius: BorderRadius.circular(r)),
        child: Icon(i, size: s * .5, color: c ?? C.mint));
Widget sectionHead(String t) => Row(
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [h2(t), Text('See all', style: mn(15, w: w7, c: C.mint))]);

bool narrow(BuildContext c, [double w = 820]) =>
    MediaQuery.of(c).size.width < w;

Widget gridN(BuildContext c, int n, List<Widget> ch, {double g = 20}) {
  final cols = narrow(c, 520) ? 1 : (narrow(c) ? 2 : n);
  return LayoutBuilder(builder: (_, bc) {
    final w = (bc.maxWidth - g * (cols - 1)) / cols;
    return Wrap(
        spacing: g,
        runSpacing: g,
        children: [for (final x in ch) SizedBox(width: w, child: x)]);
  });
}

// ───────────────────────── page shell ─────────────────────────
class Shell extends StatelessWidget {
  final Widget child;
  final String? active;
  final bool side, notif, user;
  final double maxW;
  final EdgeInsets pad;
  final List<Widget> over;
  const Shell(
      {super.key,
      required this.child,
      this.active,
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
              Image.asset('assets/yenebet-preview/logo_square_256.png',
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
                        child: Text('N', style: mn(16, w: w8, c: C.ink)))),
                gw(12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Nathan', style: mn(14, w: w7)),
                  Text('Renter', style: mn(13, c: C.t2))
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

// ───────────────────────── water wave (dwell hover) ─────────────────────────
class WaterWave extends StatefulWidget {
  final bool hovering;
  final Widget child;
  const WaterWave({super.key, required this.hovering, required this.child});
  @override
  State<WaterWave> createState() => _WaterS();
}

class _WaterS extends State<WaterWave> with TickerProviderStateMixin {
  late final AnimationController flow =
      AnimationController(vsync: this, duration: const Duration(seconds: 4));
  late final AnimationController amp = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));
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
          final t = flow.value * 2 * math.pi,
              e = Curves.easeInOut.transform(amp.value);
          // the panel is drawn in thin horizontal strips; each strip is shifted sideways by a travelling sine -> water ripple
          return Stack(fit: StackFit.passthrough, children: [
            for (var i = 0; i < n; i++)
              ClipRect(
                clipper: _Strip(i, n),
                child: Transform.translate(
                    offset: Offset(
                        math.sin(t - i * .5) * 5 * e +
                            math.sin(t * 2 + i * .9) * 1.6 * e,
                        math.sin(t + i * .4) * .8 * e),
                    child: widget.child),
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
    return Rect.fromLTRB(-60, i == 0 ? -80 : i * h, s.width + 60,
        i == n - 1 ? s.height + 80 : (i + 1) * h + .6);
  }

  @override
  bool shouldReclip(_Strip o) => false;
}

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
  @override
  void dispose() {
    k.dispose();
    super.dispose();
  }

  void ring() {
    k.forward(from: 0);
    Future.delayed(const Duration(milliseconds: 600),
        () => widget.on()); // short ring, then open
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

// ───────────────────────── property card ─────────────────────────
class Prop extends StatelessWidget {
  final String price, suf, title, loc, tag;
  final List<String> st;
  final List<Color> g;
  final int heart; // 0 none-outline, 1 saved
  final bool noPhoto, acts, flip;
  const Prop(
      this.price, this.suf, this.title, this.loc, this.st, this.tag, this.g,
      {super.key,
      this.heart = 0,
      this.noPhoto = false,
      this.acts = false,
      this.flip = false});
  @override
  Widget build(BuildContext context) => Rise(
        Hov(
          r: 20,
          lift: 8,
          scale: 1.05,
          rx: .0873,
          ry: flip ? .1047 : -.1047,
          ms: 900,
          shine: true,
          onTap: () => go('listing'),
          b: (h) => Glass(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: Container(
                  decoration: BoxDecoration(
                      color: noPhoto ? C.raise : null,
                      gradient: noPhoto ? null : lg(g)),
                  child: Stack(children: [
                    Center(
                      child: noPhoto
                          ? Column(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.image_not_supported_outlined,
                                  color: C.t2, size: 28),
                              gap(8),
                              Text('No photo yet', style: mn(14, c: C.t2))
                            ])
                          : AnimatedScale(
                              scale: h ? 1.15 : 1,
                              duration: const Duration(milliseconds: 800),
                              curve: Curves.easeInOut,
                              child: Icon(Icons.home_work_outlined,
                                  size: 64, color: white(.22))),
                    ),
                    if (!noPhoto)
                      Positioned(
                          top: 12,
                          left: 12,
                          child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                  color: a(C.bg, .72),
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(color: white(.1))),
                              child: Text(tag, style: mn(12, w: w7)))),
                    Positioned(top: 10, right: 10, child: heartBtn(heart == 1)),
                    if (acts)
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: AnimatedSlide(
                          offset: Offset(0, h ? 0 : .4),
                          duration: const Duration(milliseconds: 650),
                          curve: Curves.easeInOut,
                          child: AnimatedOpacity(
                            opacity: h ? 1 : 0,
                            duration: const Duration(milliseconds: 650),
                            child: Row(children: [
                              Expanded(child: actBtn('Message owner', false)),
                              gw(8),
                              Expanded(child: actBtn('Book viewing', true)),
                            ]),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(TextSpan(children: [
                        TextSpan(
                            text: price,
                            style: mn(22, w: w8, c: h ? C.mint : C.tx)),
                        if (suf.isNotEmpty)
                          TextSpan(text: ' $suf', style: mn(14, c: C.t2))
                      ])),
                      gap(8),
                      Text(title, style: mn(16, w: w7, h: 1.35)),
                      gap(8),
                      Text(loc, style: mn(14, c: C.t2)),
                      gap(12),
                      Container(
                        padding: const EdgeInsets.only(top: 12),
                        decoration: const BoxDecoration(
                            border: Border(top: BorderSide(color: C.line))),
                        child: Row(children: [
                          for (final s in st)
                            Padding(
                                padding: const EdgeInsets.only(right: 16),
                                child: Text(s, style: mn(14, c: C.body)))
                        ]),
                      ),
                    ]),
              ),
            ]),
            r: 20,
            blur: 22,
            op: .56,
            bd: h ? a(C.mint, .7) : C.line,
          ),
        ),
      );

  Widget heartBtn(bool saved) => Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: saved ? a(const Color(0xFF3A1B19), .85) : a(C.bg, .6),
            border: Border.all(color: white(.12))),
        child: Icon(saved ? Icons.favorite : Icons.favorite_border,
            size: 20, color: saved ? C.red : C.tx),
      );

  Widget actBtn(String t, bool p) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
              height: 44,
              decoration: BoxDecoration(
                  color: p ? C.mint : a(C.bg, .72),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p ? C.mint : white(.14))),
              child: cc(Text(t, style: mn(13, w: w7, c: p ? C.ink : C.tx)))),
        ),
      );
}

// ───────────────────────── glow border (hero) ─────────────────────────
class GlowBorder extends StatefulWidget {
  final Widget child;
  final double r;
  final bool boost; // hovered: border gets thicker and glows
  const GlowBorder(
      {super.key, required this.child, this.r = 28, this.boost = false});
  @override
  State<GlowBorder> createState() => _GlowS();
}

class _GlowS extends State<GlowBorder> with SingleTickerProviderStateMixin {
  late final AnimationController k =
      AnimationController(vsync: this, duration: const Duration(seconds: 12))
        ..repeat();
  @override
  void dispose() {
    k.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: widget.boost ? 1 : 0),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeInOut,
        builder: (_, b, __) => AnimatedBuilder(
            animation: k,
            builder: (_, ch) => CustomPaint(
                foregroundPainter: _GP(k.value * 2 * math.pi, widget.r, b),
                child: ch),
            child: widget.child),
      );
}

class _GP extends CustomPainter {
  final double ang, r, boost;
  _GP(this.ang, this.r, [this.boost = 0]);
  @override
  void paint(Canvas c, Size s) {
    final rect = Offset.zero & s;
    final sh = SweepGradient(transform: GradientRotation(ang), colors: [
      const Color(0x00000000),
      const Color(0x00000000),
      a(C.mint, .25),
      C.mint,
      const Color(0x00000000)
    ], stops: const [
      0,
      .62,
      .78,
      .9,
      1
    ]).createShader(rect);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(r)).deflate(2);
    if (boost > 0)
      c.drawRRect(
          rr,
          Paint()
            ..shader = sh
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6 * boost
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10 * boost));
    c.drawRRect(
        rr,
        Paint()
          ..shader = sh
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 + 1.5 * boost);
  }

  @override
  bool shouldRepaint(_GP o) => o.ang != ang || o.boost != boost;
}

// ═════════════════════════ SCREEN 1: HOME ═════════════════════════
// ───────────────────────── featured carousel ─────────────────────────
// One featured home at a time (left), the next one peeks in beside it (right).
// Every few seconds the next home slides into place. Add or remove homes in kFeatured (5 to 10 works well).
// Photos: assets/house.jpg, house2.jpg, house3.jpg ... (a missing photo just shows the gradient).
class Feat {
  final String price, unit, title, loc, img;
  final IconData icon;
  final List<Color> g;
  const Feat(
      this.price, this.unit, this.title, this.loc, this.icon, this.img, this.g);
}

const kFeatured = <Feat>[
  Feat(
      'ETB 14,400',
      '/ month',
      'Modern 2-bedroom apartment',
      'Bole Medhanialem, Addis Ababa · 2 bd · 2 ba · 60 m²',
      Icons.apartment,
      'assets/house.jpg',
      [Color(0xFF2F8F6B), Color(0xFF18392C), Color(0xFF08150F)]),
  Feat(
      'ETB 17,800',
      '/ month',
      'Family villa with private garden',
      'Ayat Zone 6, Addis Ababa · 3 bd · 3 ba · 75 m²',
      Icons.home_outlined,
      'assets/house2.jpg',
      [Color(0xFF27775A), Color(0xFF133126), Color(0xFF08150F)]),
  Feat(
      'ETB 9,500',
      '/ month',
      'Cozy studio near Sarbet roundabout',
      'Sarbet, Addis Ababa · 1 bd · 1 ba · 32 m²',
      Icons.apartment,
      'assets/house3.jpg',
      [Color(0xFF1F6A50), Color(0xFF0E261D), Color(0xFF08150F)]),
  Feat(
      'ETB 21,000',
      '/ month',
      'Classic villa with courtyard',
      'CMC, Addis Ababa · 4 bd · 3 ba · 180 m²',
      Icons.home_outlined,
      'assets/house4.jpg',
      [Color(0xFF3FAE86), Color(0xFF18392C), Color(0xFF08150F)]),
  Feat(
      'ETB 12,300',
      '/ month',
      'Garden apartment with balcony',
      'Ayat Zone 2, Addis Ababa · 2 bd · 1 ba · 68 m²',
      Icons.apartment,
      'assets/house5.jpg',
      [Color(0xFF2F8F6B), Color(0xFF133126), Color(0xFF06110D)]),
  Feat(
      'ETB 4,940,000',
      '',
      '3-bedroom residential building',
      'CMC, Addis Ababa · 3 bd · 2 ba · 140 m²',
      Icons.apartment,
      'assets/house6.jpg',
      [Color(0xFF27775A), Color(0xFF0F2A20), Color(0xFF08150F)]),
];

class FeaturedCarousel extends StatefulWidget {
  const FeaturedCarousel({super.key});
  @override
  State<FeaturedCarousel> createState() => _FeatS();
}

class _FeatS extends State<FeaturedCarousel> {
  static const slideMax = 720.0,
      gapPx = 16.0,
      every = Duration(milliseconds: 5500),
      moveMs = Duration(milliseconds: 900);
  static const moveCurve = Cubic(.25, .6, .25, 1);
  final n = kFeatured.length;
  late int page =
      n * 1000; // endless loop: start far from 0 so we can go both ways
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
      if (old != null)
        WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    return ctl!;
  }

  double pos(PageController c) =>
      (c.hasClients && c.position.haveDimensions ? c.page : null) ??
      page.toDouble();

  Widget slide(Feat f, PageController c, int index, double rightPad) {
    return Padding(
      padding: EdgeInsets.only(right: rightPad),
      child: GestureDetector(
        // tapping the peeking home brings it to the front
        onTap: () {
          if (index != page) {
            c.animateToPage(index, duration: moveMs, curve: moveCurve);
            restart();
          }
        },
        child: Hov(
          r: 28,
          glow: false,
          ms: 900,
          b: (hv) => GlowBorder(
            boost: hv,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(children: [
                Positioned.fill(
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            gradient: lg(f.g, 135, [0, .45, 1])))),
                Positioned.fill(
                    child: Image.asset(f.img,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox())),
                Positioned.fill(
                    child: Center(
                        child: Icon(f.icon, size: 120, color: white(.16)))),
                Positioned(top: 14, left: 14, child: mintPill('Featured')),
                // frosted-glass info strip pinned to the bottom: most of the photo stays visible
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 14,
                  child: Glass(
                    Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: 14,
                        runSpacing: 10,
                        children: [
                          Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text.rich(TextSpan(children: [
                                  TextSpan(text: f.price, style: mn(21, w: w8)),
                                  if (f.unit.isNotEmpty)
                                    TextSpan(
                                        text: ' ${f.unit}',
                                        style: mn(13, c: C.t2))
                                ])),
                                gap(3),
                                Text(f.title, style: mn(15, w: w7)),
                                gap(2),
                                Text(f.loc, style: mn(12, c: C.t2)),
                              ]),
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            Btn('Book a viewing',
                                h: 38,
                                fs: 13,
                                pad: 16,
                                on: () => go('listing')),
                            Btn('View details',
                                p: true,
                                h: 38,
                                fs: 13,
                                pad: 18,
                                on: () => go('listing')),
                          ]),
                        ]),
                    r: 16,
                    blur: 8,
                    op: .24,
                    bd: white(.2),
                    pad: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                  ),
                ),
                // dim the homes that are not in front
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: c,
                      builder: (_, __) => ColoredBox(
                          color: C.bg.withOpacity(
                              .5 * (pos(c) - index).abs().clamp(0.0, 1.0))),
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
              duration: const Duration(milliseconds: 500),
              curve: ease,
              width: i == cur ? 30 : 10,
              height: 10,
              decoration: BoxDecoration(
                  color: i == cur ? C.mint : white(.28),
                  borderRadius: BorderRadius.circular(99)),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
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
              itemBuilder: (_, i) => slide(kFeatured[i % n], c, i, rightPad),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: slideW),
            child: Row(children: [
              for (var i = 0; i < n; i++) dot(i),
              const Spacer(),
              roundBtn(Icons.chevron_left, on: () {
                move(-1);
                restart();
              }),
              gw(8),
              roundBtn(Icons.chevron_right, on: () {
                move(1);
                restart();
              }),
            ]),
          ),
        ]);
      }),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeS();
}

class _HomeS extends State<HomeScreen> {
  bool rent = true;
  int type = 0;
  @override
  Widget build(BuildContext context) {
    const gA = [Color(0xFF1F6A50), Color(0xFF0E261D)],
        gB = [Color(0xFF27775A), Color(0xFF133126)],
        gC = [Color(0xFF2F8F6B), Color(0xFF0F2A20)];
    return Shell(
      active: 'home',
      user: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          glassPill('Bole, Addis Ababa',
              lead: Icons.place_outlined, trail: Icons.expand_more),
          Bell(on: () => go('notif')),
        ]),
        gap(24),
        Text('Welcome back, Nathan', style: mn(14, c: C.t2)),
        gap(6),
        Text.rich(TextSpan(style: fr(40), children: [
          const TextSpan(text: 'Find a home that feels '),
          TextSpan(text: 'like yours', style: fr(40, c: C.mint))
        ])),
        gap(24),
        Glass(
          Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
            child: Row(children: [
              const Icon(Icons.search, size: 22, color: C.t2),
              gw(12),
              Expanded(
                  child: Text('Search by area, price or property type',
                      style: mn(15, w: w4, c: C.t2))),
              const Btn('Filters', ic: Icons.tune, fs: 14)
            ]),
          ),
          r: 18,
          blur: 18,
          op: .7,
        ),
        gap(24),
        Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              chip('Rent', rent, () => setState(() => rent = true)),
              chip('Sale', !rent, () => setState(() => rent = false)),
              Container(
                  width: 1,
                  height: 24,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  color: C.line),
              for (var i = 0; i < 4; i++)
                chip(['All types', 'Apartment', 'Villa', 'Studio'][i],
                    type == i, () => setState(() => type = i)),
            ]),
        gap(24),
        Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text('Browse by area', style: mn(14, c: C.t2))),
              for (final t in [
                'Bole',
                'Sarbet',
                'Ayat',
                'CMC',
                'Piassa',
                'Kazanchis'
              ])
                areaChip(t),
            ]),
        gap(24),
        const FeaturedCarousel(),
        gap(24),
        sectionHead('Nearby properties'),
        gap(24),
        gridN(context, 3, [
          const Prop(
              'ETB 14,400',
              '/ month',
              'Modern 2-bedroom apartment near Bole Medhanialem',
              'Bole Medhanialem, Addis Ababa',
              ['2 bd', '2 ba', '60 m²'],
              'New',
              gA),
          const Prop(
              'ETB 17,800',
              '/ month',
              'Family villa with private garden and parking',
              'Ayat Zone 6, Addis Ababa',
              ['3 bd', '3 ba', '75 m²'],
              'For rent',
              gB,
              heart: 1),
          const Prop(
              'ETB 9,500',
              '/ month',
              'Cozy studio close to Sarbet roundabout',
              'Sarbet, Addis Ababa',
              ['1 bd', '1 ba', '32 m²'],
              '',
              gB,
              noPhoto: true,
              flip: true),
        ]),
        gap(24),
        sectionHead('Recently added'),
        gap(24),
        gridN(context, 3, [
          const Prop('ETB 4,940,000', '', '3-bedroom residential building',
              'CMC, Addis Ababa', ['3 bd', '2 ba', '140 m²'], 'For sale', gB,
              acts: true),
          const Prop('ETB 12,300', '/ month', 'Garden apartment with balcony',
              'Ayat Zone 2, Addis Ababa', ['2 bd', '1 ba', '68 m²'], 'New', gA,
              acts: true),
          const Prop('ETB 21,000', '/ month', 'Classic villa with courtyard',
              'CMC, Addis Ababa', ['4 bd', '3 ba', '180 m²'], 'Reserved', gC,
              acts: true, flip: true),
        ]),
        gap(24),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          decoration: BoxDecoration(
              color: C.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: C.line)),
          child: Row(children: [
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('Own a property?', style: mn(16, w: w8)),
                  gap(4),
                  Text(
                      'Enable seller mode and list it in minutes. You keep your renter features.',
                      style: mn(14, c: C.t2))
                ])),
            gw(16),
            const Btn('Become a seller', p: true, fs: 15, pad: 22),
          ]),
        ),
        gap(24),
      ]),
    );
  }
}

// ═════════════════════════ SCREEN 2: LISTING ═════════════════════════
class ListingScreen extends StatefulWidget {
  const ListingScreen({super.key});
  @override
  State<ListingScreen> createState() => _ListS();
}

class _ListS extends State<ListingScreen> {
  int day = 0, slot = 1;
  Widget tile(List<Color> g, {String? tag, double? h, Widget? custom}) => Hov(
        r: 20,
        lift: 8,
        scale: 1.05,
        rx: .0873,
        ry: -.1047,
        ms: 900,
        shine: true,
        onTap: () {},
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
    final wide = !narrow(context, 980);
    final left =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Rise(
          d: 100,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, children: [
              softPill('For rent'),
              pill('Apartment', fg: C.t2, bd: C.line)
            ]),
            gap(14),
            Text('Modern 2-bedroom apartment', style: fr(40)),
            gap(8),
            Row(children: [
              const Icon(Icons.place_outlined, size: 18, color: C.t2),
              gw(8),
              Text('Bole Medhanialem, Addis Ababa', style: mn(15, c: C.t2))
            ]),
          ])),
      gap(28),
      Rise(
          d: 180,
          Row(children: [
            Expanded(child: stat('2', 'Bedrooms')),
            gw(14),
            Expanded(child: stat('2', 'Bathrooms')),
            gw(14),
            Expanded(child: stat('60 m²', 'Living area'))
          ])),
      gap(28),
      Rise(
          d: 260,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            h2('About this home'),
            gap(10),
            Text(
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
            TextSpan(text: 'ETB 14,400', style: mn(32, w: w8)),
            TextSpan(text: ' / month', style: mn(15, c: C.t2))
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
                  child:
                      Center(child: Text('O', style: mn(16, w: w8, c: C.ink)))),
              gw(12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('[Owner name]', style: mn(15, w: w7)),
                    Text('Listed by owner', style: mn(13, c: C.t2))
                  ])),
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
                          child: cc(Text(
                              '${['Sat', 'Sun', 'Mon', 'Tue'][i]}\n${10 + i}',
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
                      child: cc(Text(['10:00', '14:00', '16:00'][i],
                          style: mn(13, c: slot == i ? C.mint : C.tx))))),
          ]),
          gap(18),
          const Btn('Book a viewing',
              p: true, h: 52, fs: 16, r: 14, full: true),
          gap(18),
          Row(children: [
            const Expanded(child: Btn('Message', h: 48, fs: 15, r: 14)),
            gw(10),
            const Expanded(child: Btn('Call', h: 48, fs: 15, r: 14))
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
            roundBtn(Icons.ios_share),
            gw(10),
            Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                    color: a(const Color(0xFF3A1B19), .85),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: C.line)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.favorite, size: 18, color: C.red),
                  gw(8),
                  Text('Saved', style: mn(14, w: w7, c: C.red))
                ])),
          ]),
        ]),
        gap(24),
        Rise(
          SizedBox(
            height: 414,
            child: Row(children: [
              Expanded(
                  flex: 2,
                  child: tile(const [Color(0xFF2F8F6B), Color(0xFF0F2A20)],
                      tag: 'Available', h: 414)),
              gw(14),
              Expanded(
                  child: Column(
                      children: [
                tile(const [Color(0xFF27775A), Color(0xFF133126)], h: 200),
                gw(14),
                tile(const [Color(0xFF27775A), Color(0xFF0E261D)], h: 200)
              ].map((e) => e is SizedBox ? gap(14) : e).toList())),
              gw(14),
              Expanded(
                  child: Column(children: [
                tile(const [Color(0xFF1F6A50), Color(0xFF0E261D)], h: 200),
                gap(14),
                tile(const [],
                    h: 200,
                    custom: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.photo_library_outlined,
                          size: 28, color: C.tx),
                      gap(6),
                      Text('Show all photos', style: mn(15, w: w7))
                    ])),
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

// ═════════════════════════ SCREEN 3: PROFILE ═════════════════════════
class RingP extends CustomPainter {
  final double p;
  RingP(this.p);
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero), r = s.width / 2;
    c.drawCircle(ctr, r, Paint()..color = C.line);
    c.drawArc(Rect.fromCircle(center: ctr, radius: r), -math.pi / 2,
        2 * math.pi * p, true, Paint()..color = C.mint);
    c.drawCircle(ctr, 40, Paint()..color = C.card);
  }

  @override
  bool shouldRepaint(RingP o) => o.p != p;
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfS();
}

class _ProfS extends State<ProfileScreen> {
  bool edit = false, sw = false;

  Widget bt(Widget child, {Gradient? grad, bool hov = true}) => Hov(
      r: 24,
      lift: 3,
      b: (h) => Glass(child,
          r: 24,
          blur: 22,
          op: .56,
          grad: grad,
          bd: h ? a(C.mint, .6) : C.line,
          pad: const EdgeInsets.all(22)));

  Widget row(IconData i, String b, String v, {bool chev = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
            color: C.raise,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: C.line)),
        child: Row(children: [
          iconBox(i),
          gw(14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(b, style: mn(12, w: w7, c: C.t2, ls: .72)),
                Text(v, style: mn(16, w: w7))
              ])),
          if (chev) const Icon(Icons.chevron_right, color: C.t2),
        ]),
      );

  Widget brow(BuildContext c, List<(int, Widget)> cs) {
    if (narrow(c))
      return Column(children: [
        for (final x in cs)
          Padding(padding: const EdgeInsets.only(bottom: 16), child: x.$2)
      ]);
    return IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < cs.length; i++) ...[
        if (i > 0) gw(16),
        Expanded(flex: cs[i].$1, child: cs[i].$2)
      ]
    ]));
  }

  Widget step(String t) => pill(t,
      bg: C.raise,
      fg: C.t2,
      bd: C.line,
      pad: const EdgeInsets.symmetric(horizontal: 10, vertical: 4));
  Widget thumb(List<Color> g, bool first) => Container(
      width: 64,
      height: 64,
      margin: EdgeInsets.only(left: first ? 0 : -16),
      decoration: BoxDecoration(
          gradient: lg(g),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: C.card, width: 3)));
  Widget fld(String l, String v, [TextInputType? k]) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          lbl(l),
          gap(8),
          TextFormField(
            initialValue: v,
            keyboardType: k,
            style: mn(16, w: w7),
            decoration: InputDecoration(
                filled: true,
                fillColor: C.raise,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: C.line)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: C.mint))),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final cover = Rise(
      Container(
        decoration: BoxDecoration(
            color: C.card,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: C.line)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Column(children: [
            SizedBox(
              height: 170,
              width: double.infinity,
              child: Stack(children: [
                Positioned.fill(
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            gradient: lg(
                                const [Color(0xFF2F8F6B), Color(0xFF0F2A20)],
                                135,
                                const [0, .75])))),
                Positioned.fill(
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            gradient: RadialGradient(
                                center: const Alignment(-.64, -.8),
                                radius: .55,
                                colors: [a(C.mint, .55), a(C.mint, 0)])))),
                Positioned.fill(
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            gradient: RadialGradient(
                                center: const Alignment(.7, .8),
                                radius: .5,
                                colors: [
                      a(const Color(0xFFFFC478), .4),
                      a(const Color(0xFFFFC478), 0)
                    ])))),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 26),
              child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 22,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: 116,
                      height: 56,
                      child: Stack(clipBehavior: Clip.none, children: [
                        Positioned(
                          top: -60,
                          child: Container(
                            width: 116,
                            height: 116,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: lg(const [
                                  Color(0xFF3FAE86),
                                  Color(0xFF0F2A20)
                                ]),
                                border: Border.all(color: C.card, width: 4),
                                boxShadow: [
                                  const BoxShadow(
                                      color: C.mint, spreadRadius: 3 + 4),
                                  BoxShadow(
                                      color: a(C.mint, .35), blurRadius: 40)
                                ]),
                            child: Stack(clipBehavior: Clip.none, children: [
                              Center(child: Text('N', style: mn(44, w: w8))),
                              Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: C.mint,
                                          border: Border.all(
                                              color: C.card, width: 3)),
                                      child: const Icon(
                                          Icons.camera_alt_outlined,
                                          size: 16,
                                          color: C.ink))),
                            ]),
                          ),
                        ),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Nathan Feyisa', style: fr(36)),
                            gap(10),
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              softPill('Renter account'),
                              pill('Verified contact', fg: C.body, bd: C.line)
                            ]),
                          ]),
                    ),
                    Btn('Edit profile',
                        p: true, on: () => setState(() => edit = true)),
                  ]),
            ),
          ]),
        ),
      ),
    );

    final owner = Rise(
        d: 80,
        bt(
            grad: lg([a(C.mint, .12), C.card], 160, const [0, .6]),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                iconBox(Icons.swap_horiz),
                gw(12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  lbl('ACCOUNT TYPE'),
                  Text('Renter only', style: mn(20, w: w8))
                ])
              ]),
              gap(14),
              Text(
                  "One account has one role. This account can search, save and message, but it can't list properties.",
                  style: mn(14, c: C.body, h: 1.6)),
              gap(14),
              Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    step('1 Sign out'),
                    Text('→', style: mn(12, w: w7, c: C.mint)),
                    step('2 Choose Owner'),
                    Text('→', style: mn(12, w: w7, c: C.mint)),
                    step('3 Sign in')
                  ]),
              gap(14),
              Btn('Switch to an owner account',
                  p: true, full: true, on: () => setState(() => sw = true)),
            ])));

    final saved = Rise(
        d: 140,
        bt(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            lbl('SAVED HOMES'),
            Text('View favorites', style: mn(14, w: w7, c: C.mint))
          ]),
          gap(14),
          Text('3', style: fr(56, c: C.mint, h: 1)),
          gap(14),
          Row(children: [
            thumb(const [Color(0xFF2F8F6B), Color(0xFF0F2A20)], true),
            thumb(const [Color(0xFF27775A), Color(0xFF133126)], false),
            thumb(const [Color(0xFF1F6A50), Color(0xFF0E261D)], false)
          ]),
        ])));

    final contact = Rise(
        d: 200,
        bt(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          lbl('CONTACT'),
          gap(14),
          row(Icons.phone_outlined, 'PHONE', '0921990808'),
          gap(14),
          row(Icons.mail_outline, 'EMAIL', 'nathanfeyisa6@gmail.com')
        ])));

    final location = Rise(
        d: 260,
        Hov(
            r: 24,
            lift: 3,
            b: (h) => ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                      color: C.card,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: h ? a(C.mint, .6) : C.line)),
                  child: CustomPaint(
                      painter: const GridBg(36),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            lbl('LOCATION'),
                            gap(14),
                            Center(
                                child: Container(
                                    width: 84,
                                    height: 84,
                                    decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: a(C.mint, .14),
                                        border:
                                            Border.all(color: a(C.mint, .4))),
                                    child: const Icon(Icons.location_on,
                                        color: C.mint, size: 32))),
                            gap(14),
                            Text('Bole, Addis Ababa', style: mn(16, w: w8)),
                          ])),
                ))));

    final ring = Rise(
        d: 300,
        bt(Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Align(alignment: Alignment.centerLeft, child: lbl('PROFILE')),
          gap(14),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: .75),
            duration: const Duration(milliseconds: 2800),
            curve: const Interval(.22, 1, curve: ease),
            builder: (_, v, __) => Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                  BoxShadow(color: a(C.mint, .15), blurRadius: 30)
                ]),
                child: CustomPaint(
                    painter: RingP(v),
                    child: Center(
                        child: Text('75%', style: mn(22, w: w8, c: C.mint))))),
          ),
          gap(14),
          Text.rich(
              textAlign: TextAlign.center,
              TextSpan(style: mn(14, w: w6, c: C.body, h: 1.5), children: [
                const TextSpan(text: '3 of 4 steps done.\n'),
                TextSpan(
                    text: 'Add a profile photo',
                    style: mn(14, w: w7, c: C.mint, h: 1.5)),
                const TextSpan(text: ' to finish.')
              ])),
        ])));

    final up = Rise(
        d: 340,
        bt(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          lbl('UPCOMING VIEWING'),
          gap(14),
          Row(children: [
            Container(
                width: 76,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                    color: C.mint, borderRadius: BorderRadius.circular(18)),
                child: Column(children: [
                  Text('SAT', style: mn(12, w: w8, c: C.ink, ls: .72)),
                  Text('10', style: mn(30, w: w8, c: C.ink, h: 1.1)),
                  Text('OCT', style: mn(12, w: w8, c: C.ink))
                ])),
            gw(16),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('Modern 2-bedroom apartment', style: mn(18, w: w8)),
                  gap(4),
                  Text('Bole Medhanialem, Addis Ababa · 14:00',
                      style: mn(14, c: C.t2))
                ])),
          ]),
          gap(14),
          const Row(children: [
            Expanded(child: Btn('Reschedule')),
            SizedBox(width: 10),
            Expanded(child: Btn('Get directions', p: true))
          ]),
        ])));

    final recent = Rise(
        d: 380,
        bt(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          lbl('RECENT ACTIVITY'),
          gap(14),
          Stack(children: [
            Positioned(
                left: 10,
                top: 8,
                bottom: 8,
                width: 2,
                child: Container(color: C.line)),
            Padding(
              padding: const EdgeInsets.only(left: 30),
              child: Column(children: [
                for (final e in [
                  ('Booked a viewing for Modern 2-bedroom apartment', 'Today'),
                  ('Messaged the owner of Cozy studio, Sarbet', 'Yesterday'),
                  ('Saved Family villa with private garden', '2 days ago')
                ])
                  Padding(
                    padding:
                        EdgeInsets.only(bottom: e.$2 == '2 days ago' ? 0 : 18),
                    child: Stack(clipBehavior: Clip.none, children: [
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: Text(e.$1, style: mn(15))),
                            gw(12),
                            Text(e.$2, style: mn(13, c: C.t2))
                          ]),
                      Positioned(
                          left: -26,
                          top: 5,
                          child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: C.mint,
                                  boxShadow: [
                                    BoxShadow(
                                        color: a(C.mint, .18), spreadRadius: 4)
                                  ]))),
                    ]),
                  ),
              ]),
            ),
          ]),
        ])));

    final prefs = Rise(
        d: 420,
        bt(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          lbl('PREFERENCES'),
          gap(14),
          row(Icons.brightness_6_outlined, 'THEME', 'System', chev: true),
          gap(14),
          row(Icons.language, 'LANGUAGE', 'System', chev: true)
        ])));

    final session = Rise(
        d: 380,
        bt(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              lbl('SESSION'),
              gap(14),
              Text(
                  'Signed in as a renter on this device. Sign out to use a different account.',
                  style: mn(14, c: C.body, h: 1.6)),
              gap(14),
              const Btn('Sign out', full: true),
            ])));

    final danger = Rise(
        d: 440,
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          decoration: BoxDecoration(
              color: const Color(0xFF1A0F0E),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: a(C.red, .35))),
          child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 16,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Danger zone', style: mn(16, w: w8, c: C.red)),
                  gap(4),
                  Text(
                      "Permanently delete your account and saved homes. This can't be undone.",
                      style: mn(14, c: C.t2))
                ]),
                Btn('Delete account',
                    fg: C.red, bd: a(C.red, .5), bg: Colors.transparent),
              ]),
        ));

    final scrim = Positioned.fill(
        child: IgnorePointer(
            ignoring: !edit,
            child: GestureDetector(
                onTap: () => setState(() => edit = false),
                child: AnimatedOpacity(
                    opacity: edit ? 1 : 0,
                    duration: const Duration(milliseconds: 550),
                    child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                        child: Container(
                            color: a(const Color(0xFF020604), .55)))))));

    final drawer = Positioned(
      top: 0,
      right: 0,
      bottom: 0,
      child: IgnorePointer(
        ignoring: !edit,
        child: AnimatedSlide(
          offset: Offset(edit ? 0 : 1.05, 0),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
          child: Container(
            width: math.min(420, MediaQuery.of(context).size.width * .92),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
                color: a(C.card, .96),
                border: Border(left: BorderSide(color: a(C.mint, .35))),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0xCC000000),
                      blurRadius: 60,
                      offset: Offset(-30, 0),
                      spreadRadius: -20)
                ]),
            child: Material(
              color: Colors.transparent,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Edit profile', style: fr(28)),
                          roundBtn(Icons.close,
                              on: () => setState(() => edit = false))
                        ]),
                    fld('NAME', 'Nathan'),
                    fld("FATHER'S NAME (OPTIONAL)", 'Feyisa'),
                    fld('PHONE', '0921990808', TextInputType.phone),
                    fld('EMAIL', 'nathanfeyisa6@gmail.com',
                        TextInputType.emailAddress),
                    const Spacer(),
                    Row(children: [
                      Expanded(
                          child: Btn('Cancel',
                              on: () => setState(() => edit = false))),
                      gw(10),
                      Expanded(
                          flex: 14,
                          child: Btn('Save changes',
                              p: true, on: () => setState(() => edit = false)))
                    ]),
                  ]),
            ),
          ),
        ),
      ),
    );

    final modal = Positioned.fill(
      child: IgnorePointer(
        ignoring: !sw,
        child: AnimatedOpacity(
          opacity: sw ? 1 : 0,
          duration: const Duration(milliseconds: 450),
          child: Stack(children: [
            Positioned.fill(
                child: GestureDetector(
                    onTap: () => setState(() => sw = false),
                    child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                        child: Container(
                            color: a(const Color(0xFF020604), .65))))),
            Center(
              child: Container(
                width: 440,
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * .9),
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                    color: a(C.card, .95),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: a(C.mint, .4)),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0xCC000000),
                          blurRadius: 80,
                          offset: Offset(0, 40),
                          spreadRadius: -20)
                    ]),
                child: Material(
                  color: Colors.transparent,
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        iconBox(Icons.logout, s: 48),
                        gap(16),
                        Text('Sign out to switch?', style: fr(26)),
                        gap(16),
                        Text(
                            "Owner accounts are separate from renter accounts. You'll be signed out of this renter account first, then you can sign in to or create an owner account. Your saved homes and messages stay here.",
                            style: mn(15, w: w4, c: C.body, h: 1.6)),
                        gap(16),
                        Row(children: [
                          Expanded(
                              child: Btn('Cancel',
                                  on: () => setState(() => sw = false))),
                          gw(10),
                          Expanded(
                              flex: 14,
                              child: Btn('Sign out and continue',
                                  p: true,
                                  on: () => setState(() => sw = false)))
                        ]),
                      ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );

    return Shell(
      active: 'profile',
      maxW: 1040,
      over: [scrim, drawer, modal],
      child: Column(children: [
        cover,
        gap(16),
        brow(context, [(1, owner), (1, saved)]),
        gap(16),
        brow(context, [(2, contact), (1, location)]),
        gap(16),
        brow(context, [(1, ring), (2, up)]),
        gap(16),
        recent,
        gap(16),
        brow(context, [(1, prefs), (1, session)]),
        gap(16),
        danger,
        gap(24),
      ]),
    );
  }
}

// ═════════════════════════ SCREEN 4: NOTIFICATIONS ═════════════════════════
class DialP extends CustomPainter {
  final double pulse;
  DialP(this.pulse);
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero), r = s.width / 2 - 16;
    const cols = [C.g, C.g, C.y, C.y, C.o, C.r];
    const gapA = 8 * math.pi / 180, seg = 2 * math.pi / 6;
    for (var i = 0; i < 6; i++) {
      final o = i < 2 ? 1.0 : (i == 2 ? .45 + .55 * pulse : .22);
      final p = Paint()
        ..color = a(cols[i], o)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round;
      c.drawArc(Rect.fromCircle(center: ctr, radius: r),
          -math.pi / 2 + i * seg + gapA / 2 + .08, seg - gapA - .16, false, p);
    }
  }

  @override
  bool shouldRepaint(DialP o) => o.pulse != pulse;
}

class NotifScreen extends StatefulWidget {
  const NotifScreen({super.key});
  @override
  State<NotifScreen> createState() => _NotifS();
}

class _NotifS extends State<NotifScreen> with SingleTickerProviderStateMixin {
  late final AnimationController pc = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat(reverse: true);
  bool mg = false;
  final pay = [true, true, true];
  final con = List.filled(6, true);
  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  Widget card(Widget child, {Gradient? grad}) => Glass(child,
      r: 28,
      blur: 22,
      op: .56,
      bd: C.line,
      grad: grad,
      pad: const EdgeInsets.all(26));

  Widget alert(Color c, IconData ic, String when, String badge, String title,
          String text, double bgA, double bdA,
          {bool pulse = false}) =>
      Hov(
        r: 22,
        lift: 4,
        glow: true,
        b: (hv) {
          final box = Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                gradient: lg([a(c, bgA), a(C.card, .6)]),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: a(c, bdA))),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                AnimatedBuilder(
                  animation: pc,
                  builder: (_, __) => Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                          color: a(c, pulse ? .25 : .2),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: pulse
                              ? [
                                  BoxShadow(
                                      color: a(C.r, .4 * (1 - pc.value)),
                                      spreadRadius: 10 * pc.value)
                                ]
                              : null),
                      child: Icon(ic, size: 22, color: c)),
                ),
                gw(12),
                Expanded(child: Text(when, style: mn(12, w: w7, c: C.t2))),
                pill(badge,
                    bg: a(c, .22),
                    fg: c,
                    w: w8,
                    fs: 11,
                    pad:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3)),
              ]),
              gap(12),
              Text(title, style: mn(17, w: w8)),
              gap(12),
              Text(text, style: mn(14, c: C.body, h: 1.6)),
            ]),
          );
          return pulse
              ? WaterWave(hovering: hv, child: box)
              : box; // critical contract-end panel ripples like water when hovered a while
        },
      );

  Widget tr(String t, bool v, ValueChanged<bool> on) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
              color: C.raise,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: C.line)),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(t, style: mn(15)),
            GestureDetector(
              onTap: () => setState(() => on(!v)),
              child: AnimatedContainer(
                  duration: const Duration(milliseconds: 380),
                  width: 46,
                  height: 26,
                  decoration: BoxDecoration(
                      color: v ? C.g : C.line,
                      borderRadius: BorderRadius.circular(99)),
                  child: AnimatedAlign(
                      duration: const Duration(milliseconds: 380),
                      alignment:
                          v ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                          margin: const EdgeInsets.all(3),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: v ? const Color(0xFF052E16) : C.tx)))),
            ),
          ]),
        ),
      );

  Widget add(String v, String t) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(children: [
          SizedBox(
            width: 76,
            height: 44,
            child: TextFormField(
                initialValue: v,
                keyboardType: TextInputType.number,
                style: mn(15, w: w7),
                decoration: InputDecoration(
                    filled: true,
                    fillColor: C.raise,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: C.line)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: C.mint)))),
          ),
          gw(10),
          Expanded(child: Text(t, style: mn(14, c: C.t2))),
          const Btn('Add'),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final wide = !narrow(context);
    final dial = card(Stack(children: [
      Positioned(
          top: 90,
          left: 0,
          right: 0,
          child: Center(
              child: Container(
                  width: 380,
                  height: 380,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                          colors: [a(C.mint, .14), a(C.mint, 0)],
                          stops: const [.3, 1]))))),
      Column(children: [
        Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    lbl('CONTRACT-END WARNINGS'),
                    gap(4),
                    h2('2 of 6 sent')
                  ])),
              pin('Contract ends 20 Nov 2026'),
            ]),
        gap(16),
        Hov(
          r: 150,
          scale: 1.03,
          glow: false,
          b: (_) => SizedBox(
            width: 300,
            height: 300,
            child: AnimatedBuilder(
                animation: pc,
                builder: (_, __) => CustomPaint(
                    painter: DialP(pc.value),
                    child: Center(
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                          Text('44', style: fr(56, h: 1)),
                          Text('days left', style: mn(14, c: C.t2))
                        ])))),
          ),
        ),
        gap(16),
        Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              pin('Safe · 3 and 2 months', C.g),
              pin('Caution · 1 month, 15 days', C.y),
              pin('Urgent · 1 week', C.o, .14, .55),
              pin('Critical · last 3 days', C.r, .14, .6)
            ]),
        gap(16),
        Text('Solid = already sent · pulsing = next · dim = upcoming',
            textAlign: TextAlign.center, style: mn(13, c: C.t2)),
      ]),
    ]));

    final rent = card(
        grad: lg([const Color(0xFF0F2A20), C.card], 160, const [0, .65]),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [lbl('RENT DUE'), pin('Sat 10 Oct')]),
          gap(16),
          Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('3', style: fr(76, c: C.y, h: 1)),
                gw(12),
                Text('days to pay', style: mn(20, w: w7))
              ]),
          gap(16),
          Text.rich(TextSpan(children: [
            TextSpan(text: 'ETB 14,400', style: mn(26, w: w8)),
            TextSpan(text: ' / month', style: mn(15, c: C.t2))
          ])),
          gap(22),
          SizedBox(
              height: 2,
              child: Stack(clipBehavior: Clip.none, children: const [
                Positioned(
                    left: -26,
                    right: -26,
                    top: 0,
                    bottom: 0,
                    child: CustomPaint(painter: Dash(C.line, line: true)))
              ])),
          gap(16),
          Wrap(spacing: 8, runSpacing: 8, children: [
            pin('✓ 3 days before · sent', C.y),
            pin('1 day before · Fri 9 Oct', C.o, .14, .55),
            pin('Due day · Sat 10 Oct', C.r, .14, .6)
          ]),
          gap(16),
          Row(children: [
            const Icon(Icons.check_circle_outline, size: 18, color: C.g),
            gw(8),
            Expanded(
                child: Text('Once you pay, the remaining reminders stop',
                    style: mn(14, w: w7, c: C.g)))
          ]),
        ]));

    final lock =
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        SizedBox(
            width: 64,
            height: 64,
            child: Stack(alignment: Alignment.center, children: [
              Icon(Icons.notifications_off_outlined,
                  size: 40, color: a(C.t2, .5)),
              const Positioned(
                  right: 4,
                  bottom: 4,
                  child: Icon(Icons.lock, size: 22, color: C.t2))
            ])),
        gw(16),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Stop warnings is locked', style: mn(17, w: w8)),
          gap(4),
          Text(
              'Unlocks 13 Nov, once the 1-week warning is sent. 37 days to go.',
              style: mn(14, c: C.t2, h: 1.5))
        ])),
      ]),
      gap(16),
      const Btn('Stop contract warnings', dis: true, full: true),
    ]));

    final preview =
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 8,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              lbl('PREVIEW'),
              gap(4),
              h2('How the alerts will look')
            ]),
            Text('Four levels, each with its own icon and label',
                style: mn(14, c: C.t2)),
          ]),
      gap(16),
      gridN(
          context,
          4,
          [
            alert(
                C.g,
                Icons.check_circle_outline,
                'Yenebet · 3 months',
                'SAFE',
                'Your contract ends in 3 months',
                'Plenty of time. Think about renewing or looking for a new place.',
                .14,
                .4),
            alert(
                C.y,
                Icons.schedule,
                'Yenebet · 1 month',
                'CAUTION',
                'Your contract ends in 1 month',
                'Start planning. Ask your owner about renewal terms.',
                .14,
                .45),
            alert(
                C.o,
                Icons.warning_amber_rounded,
                'Yenebet · 1 week',
                'URGENT',
                'Your contract ends in 1 week',
                'Time to decide. Talk to your owner about renewing or moving out.',
                .16,
                .5),
            alert(
                C.r,
                Icons.error_outline,
                'Yenebet · last 3 days',
                'CRITICAL',
                'Last 3 days: contract ends 20 Nov',
                'Confirm your renewal or move-out now so nothing is missed.',
                .2,
                .6,
                pulse: true),
          ],
          g: 14),
    ]));

    final scrim = Positioned.fill(
        child: IgnorePointer(
            ignoring: !mg,
            child: GestureDetector(
                onTap: () => setState(() => mg = false),
                child: AnimatedOpacity(
                    opacity: mg ? 1 : 0,
                    duration: const Duration(milliseconds: 550),
                    child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                        child: Container(
                            color: a(const Color(0xFF020604), .55)))))));

    final drawer = Positioned(
      top: 0,
      right: 0,
      bottom: 0,
      child: IgnorePointer(
        ignoring: !mg,
        child: AnimatedSlide(
          offset: Offset(mg ? 0 : 1.05, 0),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
          child: Container(
            width: math.min(420, MediaQuery.of(context).size.width * .92),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
                color: a(C.card, .96),
                border: Border(left: BorderSide(color: a(C.mint, .35))),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0xCC000000),
                      blurRadius: 60,
                      offset: Offset(-30, 0),
                      spreadRadius: -20)
                ]),
            child: Material(
              color: Colors.transparent,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                              child:
                                  Text('Notification schedule', style: fr(28))),
                          roundBtn(Icons.close,
                              on: () => setState(() => mg = false))
                        ]),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              gap(8),
                              lbl('PAYMENT REMINDERS'),
                              for (var i = 0; i < 3; i++)
                                tr(
                                    [
                                      '3 days before',
                                      '1 day before',
                                      'On the due day'
                                    ][i],
                                    pay[i],
                                    (v) => pay[i] = v),
                              add('5', 'days before payment'),
                              gap(14),
                              lbl('CONTRACT-END WARNINGS'),
                              for (var i = 0; i < 6; i++)
                                tr(
                                    [
                                      '3 months before',
                                      '2 months before',
                                      '1 month before',
                                      '15 days before',
                                      '1 week before',
                                      'Last 3 days'
                                    ][i],
                                    con[i],
                                    (v) => con[i] = v),
                              add('45', 'days before contract end'),
                            ]),
                      ),
                    ),
                    gap(14),
                    Row(children: [
                      Expanded(
                          child: Btn('Reset to default',
                              on: () => setState(() {
                                    pay.fillRange(0, 3, true);
                                    con.fillRange(0, 6, true);
                                  }))),
                      gw(10),
                      Expanded(
                          flex: 14,
                          child: Btn('Save schedule',
                              p: true, on: () => setState(() => mg = false))),
                    ]),
                  ]),
            ),
          ),
        ),
      ),
    );

    return Shell(
      active: 'notif',
      notif: true,
      over: [scrim, drawer],
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Rise(
          Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              runSpacing: 16,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Modern 2-bedroom apartment · Bole Medhanialem',
                      style: mn(14, c: C.t2)),
                  gap(6),
                  Builder(builder: (_) {
                    const g = LinearGradient(colors: [C.g, C.y, C.o, C.r]);
                    return Text.rich(TextSpan(style: fr(40), children: [
                      const TextSpan(text: 'Reminders that '),
                      TextSpan(
                          text: 'grow louder',
                          style: GoogleFonts.fraunces(
                              fontSize: 40,
                              fontWeight: w6,
                              height: 1.1,
                              foreground: Paint()
                                ..shader = g.createShader(
                                    const Rect.fromLTWH(0, 0, 220, 44)))),
                      const TextSpan(text: ' as time runs out'),
                    ]));
                  }),
                ]),
                Btn('Manage schedule',
                    p: true,
                    ic: Icons.tune,
                    on: () => setState(() => mg = true)),
              ]),
        ),
        gap(20),
        Rise(
          d: 80,
          wide
              ? IntrinsicHeight(
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                      Expanded(flex: 115, child: dial),
                      gw(20),
                      Expanded(
                          flex: 100,
                          child: Column(
                              children: [Expanded(child: rent), gap(20), lock]))
                    ]))
              : Column(children: [dial, gap(20), rent, gap(20), lock]),
        ),
        gap(20),
        Rise(d: 320, preview),
        gap(24),
      ]),
    );
  }
}
