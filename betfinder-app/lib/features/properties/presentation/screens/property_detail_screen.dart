import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/property_listing.dart';

class PropertyDetailScreen extends StatelessWidget {
  final PropertyListing listing;

  const PropertyDetailScreen({required this.listing, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final formattedPrice = NumberFormat.decimalPattern().format(listing.priceEtb);
    final pricePeriod = listing.purpose == ListingPurpose.rent ? l10n.homePricePeriodMonth : '';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            leading: IconButton.filledTonal(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back),
            ),
            actions: [
              IconButton.filledTonal(
                tooltip: l10n.homeFavoriteTooltip,
                onPressed: () => _showMessage(context, 'Saved to favorites'),
                icon: const Icon(Icons.favorite_border),
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Image.network(
                listing.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => ColoredBox(
                  color: context.colors.primaryPale,
                  child: Icon(Icons.apartment, color: context.colors.primary, size: 56),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (listing.isVerified) _DetailPill(icon: Icons.verified, label: l10n.homeVerified),
                      if (listing.isVerified) const SizedBox(width: 8),
                      _DetailPill(icon: Icons.speed_outlined, label: l10n.homeQualityScore(listing.qualityScore)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(listing.title, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 18, color: context.colors.inkSoft),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(listing.locationLabel, style: Theme.of(context).textTheme.bodyMedium),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '${l10n.homePriceEtb(formattedPrice)}$pricePeriod',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: context.colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _FactTile(icon: Icons.bed_outlined, label: '${listing.bedrooms} bedrooms'),
                      _FactTile(icon: Icons.bathtub_outlined, label: '${listing.bathrooms} bathrooms'),
                      _FactTile(
                        icon: Icons.square_foot_outlined,
                        label: l10n.homeAreaSquareMeters(listing.areaSquareMeters),
                      ),
                      _FactTile(icon: Icons.home_work_outlined, label: _propertyTypeLabel(listing.type)),
                      _FactTile(icon: Icons.sell_outlined, label: _purposeLabel(listing.purpose)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text('Details', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'This listing includes the core information a buyer or renter needs first: location, price, rooms, area, verification status, and quality score. Owner contact, appointments, map view, and image gallery are the next detail-screen upgrades.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _showMessage(context, 'Contact owner will be connected next.'),
                          icon: const Icon(Icons.call_outlined),
                          label: const Text('Contact'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _showMessage(context, 'Appointment booking will be connected next.'),
                          icon: const Icon(Icons.event_available_outlined),
                          label: const Text('Book visit'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _purposeLabel(ListingPurpose purpose) {
    return switch (purpose) {
      ListingPurpose.rent => 'For rent',
      ListingPurpose.sale => 'For sale',
    };
  }

  String _propertyTypeLabel(PropertyType type) {
    return switch (type) {
      PropertyType.apartment => 'Apartment',
      PropertyType.villa => 'Villa',
      PropertyType.house => 'House',
      PropertyType.condominium => 'Condominium',
      PropertyType.sharedHouse => 'Shared house',
      PropertyType.commercial => 'Commercial',
      PropertyType.office => 'Office',
      PropertyType.land => 'Land',
    };
  }
}

class _DetailPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _DetailPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: context.colors.primaryPale,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: context.colors.primary),
          const SizedBox(width: 5),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _FactTile extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FactTile({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.line),
        borderRadius: BorderRadius.circular(AppRadius.s),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: context.colors.inkSoft),
          const SizedBox(width: 6),
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}
