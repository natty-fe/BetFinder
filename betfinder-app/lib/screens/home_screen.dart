// SCREEN: Home
// (Original section marker: SCREEN 1: HOME)
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/core.dart';
import '../features/properties/domain/entities/property_listing.dart';
import '../widgets/bell.dart';
import '../widgets/featured_carousel.dart';
import '../widgets/property_card.dart';
import '../widgets/shell.dart';

class HomeScreen extends StatefulWidget {
  final String userName, location;
  final String userRole;
  final List<PropertyListing>? listings;
  final bool favoritesOnly;
  final Set<String> favoriteIds;
  final String initialQuery, initialLocation, initialPropertyType;
  final bool initialRent, focusSearch;
  final int? initialMaxBudget;
  final ValueChanged<PropertyListing>? onOpenListing,
      onFavorite,
      onMessage,
      onBookViewing;
  final ValueChanged<String>? onAreaSelected;
  final VoidCallback? onFilters, onBecomeSeller;
  const HomeScreen({
    super.key,
    this.userName = 'Nathan',
    this.location = 'Bole, Addis Ababa',
    this.userRole = 'Renter',
    this.listings,
    this.favoritesOnly = false,
    this.favoriteIds = const {},
    this.initialQuery = '',
    this.initialLocation = '',
    this.initialPropertyType = 'All property types',
    this.initialRent = true,
    this.focusSearch = false,
    this.initialMaxBudget,
    this.onOpenListing,
    this.onFavorite,
    this.onMessage,
    this.onBookViewing,
    this.onAreaSelected,
    this.onFilters,
    this.onBecomeSeller,
  });
  @override
  State<HomeScreen> createState() => _HomeS();
}

class _HomeS extends State<HomeScreen> {
  final GlobalKey _filterOptionsKey = GlobalKey();
  final FocusNode _searchFocusNode = FocusNode();
  bool rent = true;
  int type = 0;
  String query = '';
  String? area;
  bool showAllNearbyListings = false;
  bool showAllRecentListings = false;

  @override
  void initState() {
    super.initState();
    _applyInitialFilters();
    if (widget.focusSearch) _focusSearchAfterBuild();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuery != widget.initialQuery ||
        oldWidget.initialLocation != widget.initialLocation ||
        oldWidget.initialPropertyType != widget.initialPropertyType ||
        oldWidget.initialRent != widget.initialRent ||
        oldWidget.initialMaxBudget != widget.initialMaxBudget) {
      _applyInitialFilters();
    }
    if (!oldWidget.focusSearch && widget.focusSearch) {
      _focusSearchAfterBuild();
    }
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _focusSearchAfterBuild() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocusNode.requestFocus();
    });
  }

  void _applyInitialFilters() {
    query = widget.initialQuery;
    area = widget.initialLocation.isEmpty ? null : widget.initialLocation;
    rent = widget.initialRent;
    type = switch (widget.initialPropertyType) {
      'Apartment' => 1,
      'Villa' => 2,
      'Studio' => 3,
      _ => 0,
    };
  }

  List<PropertyListing> get filteredListings {
    final listings = widget.listings ?? const <PropertyListing>[];
    return listings.where((listing) {
      if (widget.favoritesOnly &&
          !widget.favoriteIds.contains(listing.id)) {
        return false;
      }
      if (!widget.favoritesOnly &&
          (listing.purpose == ListingPurpose.rent) != rent) {
        return false;
      }
      if (!widget.favoritesOnly && type != 0) {
        final expected = switch (type) {
          1 => PropertyType.apartment,
          2 => PropertyType.villa,
          _ => null,
        };
        if (expected != null && listing.type != expected) return false;
        if (type == 3 && listing.bedrooms > 1) return false;
      }
      if (!widget.favoritesOnly &&
          area != null &&
          !listing.locationLabel.toLowerCase().contains(area!.toLowerCase())) {
        return false;
      }
      final maximumBudget = widget.initialMaxBudget;
      if (!widget.favoritesOnly &&
          maximumBudget != null &&
          listing.priceEtb > maximumBudget) {
        return false;
      }
      final normalizedQuery = query.trim().toLowerCase();
      final normalizedPriceQuery =
          normalizedQuery.replaceAll(RegExp(r'[^0-9]'), '');
      return normalizedQuery.isEmpty ||
          listing.title.toLowerCase().contains(normalizedQuery) ||
          listing.locationLabel.toLowerCase().contains(normalizedQuery) ||
          listing.type.name.toLowerCase().contains(normalizedQuery) ||
          (normalizedPriceQuery.isNotEmpty &&
              listing.priceEtb.toString().contains(normalizedPriceQuery));
    }).toList();
  }

  Prop propertyCard(PropertyListing listing, int index) {
    final rentListing = listing.purpose == ListingPurpose.rent;
    final gradients = [
      const [Color(0xFF3F86CC), Color(0xFF12365E)],
      const [Color(0xFF4A98DD), Color(0xFF173F6C)],
      const [Color(0xFF5AAEE8), Color(0xFF1B4E80)],
    ];
    return Prop(
      'ETB ${NumberFormat.decimalPattern().format(listing.priceEtb)}',
      rentListing ? '/ month' : '',
      listing.title,
      listing.locationLabel,
      [
        '${listing.bedrooms} bd',
        '${listing.bathrooms} ba',
        '${listing.areaSquareMeters} m²'
      ],
      listing.purpose == ListingPurpose.sale ? 'For sale' : 'For rent',
      gradients[index % gradients.length],
      heart: widget.favoriteIds.contains(listing.id) ? 1 : 0,
      acts: true,
      onTap: widget.onOpenListing == null
          ? null
          : () => widget.onOpenListing!(listing),
      onFavorite:
          widget.onFavorite == null ? null : () => widget.onFavorite!(listing),
      onMessage:
          widget.onMessage == null ? null : () => widget.onMessage!(listing),
      onBook: widget.onBookViewing == null
          ? null
          : () => widget.onBookViewing!(listing),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gA = [Color(0xFF3F86CC), Color(0xFF12365E)],
        gB = [Color(0xFF4A98DD), Color(0xFF173F6C)],
        gC = [Color(0xFF5AAEE8), Color(0xFF1B4E80)];
    return Shell(
      active: widget.favoritesOnly
          ? 'favorites'
          : widget.focusSearch
              ? 'search'
              : 'home',
      user: true,
      notif: true,
      userName: widget.userName,
      userRole: widget.userRole,
      userInitial: widget.userName.isEmpty
          ? 'N'
          : widget.userName.characters.first.toUpperCase(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          glassPill(widget.location,
              lead: Icons.place_outlined,
              trail: Icons.expand_more,
              on: () => go('location')),
          Bell(on: () => go('notif')),
        ]),
        gap(24),
        Text('Welcome back, ${widget.userName}', style: mn(14, c: C.t2)),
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
                  child: TextField(
                      focusNode: _searchFocusNode,
                      onChanged: (value) => setState(() => query = value),
                      style: mn(15, w: w4, c: C.tx),
                      decoration: InputDecoration(
                          hintText: 'Search by area, price or property type',
                          hintStyle: mn(15, w: w4, c: C.t2),
                          border: InputBorder.none,
                          isDense: true))),
              Btn(
                'Filters',
                ic: Icons.tune,
                fs: 14,
                on: widget.onFilters ?? () {
                  final target = _filterOptionsKey.currentContext;
                  if (target != null) {
                    Scrollable.ensureVisible(
                      target,
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeInOut,
                    );
                  }
                },
              )
            ]),
          ),
          r: 18,
          blur: 18,
          op: .7,
        ),
        gap(24),
        Wrap(
            key: _filterOptionsKey,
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
                areaChip(t, onTap: () {
                  setState(() => area = area == t ? null : t);
                  widget.onAreaSelected?.call(t);
                }),
            ]),
        gap(24),
        if (widget.listings == null)
          const FeaturedCarousel()
        else
          FeaturedCarousel(
            listings: filteredListings.take(6).toList(),
            onOpenListing: widget.onOpenListing,
            onBookViewing: widget.onBookViewing,
          ),
        gap(24),
        sectionHead(widget.favoritesOnly ? 'Saved homes' : 'Nearby properties',
            onSeeAll: () => setState(() => showAllNearbyListings = true)),
        gap(24),
        gridN(
            context,
            3,
            widget.listings == null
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
                  ]
                : [
                    for (final entry in (showAllNearbyListings
                            ? filteredListings
                            : filteredListings.take(3).toList())
                        .asMap()
                        .entries)
                      propertyCard(entry.value, entry.key),
                  ]),
        if (!showAllNearbyListings) ...[
          gap(24),
          sectionHead(
              widget.favoritesOnly ? 'More saved homes' : 'Recently added',
              onSeeAll: () => setState(() => showAllRecentListings = true)),
          gap(24),
          gridN(
              context,
              3,
              widget.listings == null
                  ? [
                      const Prop(
                          'ETB 4,940,000',
                          '',
                          '3-bedroom residential building',
                          'CMC, Addis Ababa',
                          ['3 bd', '2 ba', '140 m²'],
                          'For sale',
                          gB,
                          acts: true),
                      const Prop(
                          'ETB 12,300',
                          '/ month',
                          'Garden apartment with balcony',
                          'Ayat Zone 2, Addis Ababa',
                          ['2 bd', '1 ba', '68 m²'],
                          'New',
                          gA,
                          acts: true),
                      const Prop(
                          'ETB 21,000',
                          '/ month',
                          'Classic villa with courtyard',
                          'CMC, Addis Ababa',
                          ['4 bd', '3 ba', '180 m²'],
                          'Reserved',
                          gC,
                          acts: true,
                          flip: true),
                    ]
                  : [
                      for (final entry in (showAllRecentListings
                              ? filteredListings.skip(3).toList()
                              : filteredListings.skip(3).take(3).toList())
                          .asMap()
                          .entries)
                        propertyCard(entry.value, entry.key + 3),
                    ]),
          gap(24),
        ],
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
            Btn('Become a seller',
                p: true, fs: 15, pad: 22, on: widget.onBecomeSeller),
          ]),
        ),
        gap(24),
      ]),
    );
  }
}
