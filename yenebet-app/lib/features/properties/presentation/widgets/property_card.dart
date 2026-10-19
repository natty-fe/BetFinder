import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/property_listing.dart';

class PropertyCard extends StatelessWidget {
  final PropertyListing listing;
  final bool wide;
  final bool isFavorite;
  final bool fillWidth;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;

  const PropertyCard({
    required this.listing,
    this.wide = false,
    this.fillWidth = false,
    this.isFavorite = false,
    this.onTap,
    this.onFavoriteTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.m),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: context.colors.glassBlur,
          sigmaY: context.colors.glassBlur,
        ),
        child: Material(
          color: context.colors.glassBg,
          elevation: 0,
          shadowColor: context.colors.shadow,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.m),
            side: BorderSide(color: context.colors.glassBorder),
          ),
          child: InkWell(
            onTap: onTap,
            child: wide
                ? _WideCard(
                    listing: listing,
                    isFavorite: isFavorite,
                    onFavoriteTap: onFavoriteTap,
                  )
                : _CompactCard(
                    listing: listing,
                    isFavorite: isFavorite,
                    onFavoriteTap: onFavoriteTap,
                    fillWidth: fillWidth,
                  ),
          ),
        ),
      ),
    );
  }
}

class _CompactCard extends StatelessWidget {
  final PropertyListing listing;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;
  final bool fillWidth;

  const _CompactCard({
    required this.listing,
    required this.isFavorite,
    required this.onFavoriteTap,
    required this.fillWidth,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: fillWidth ? double.infinity : 276,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width =
              constraints.maxWidth.isFinite ? constraints.maxWidth : 276.0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PropertyImage(
                listing: listing,
                height: width * 0.75,
                isFavorite: isFavorite,
                onFavoriteTap: onFavoriteTap,
              ),
              _PropertyBody(listing: listing),
            ],
          );
        },
      ),
    );
  }
}

class _WideCard extends StatelessWidget {
  final PropertyListing listing;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;

  const _WideCard({
    required this.listing,
    required this.isFavorite,
    required this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final imageWidth = constraints.maxWidth >= 720 ? 280.0 : 168.0;
        final cardHeight = constraints.maxWidth >= 720 ? 176.0 : 132.0;

        return SizedBox(
          height: cardHeight,
          child: Row(
            children: [
              SizedBox(
                width: imageWidth,
                child: _PropertyImage(
                  listing: listing,
                  height: cardHeight,
                  isFavorite: isFavorite,
                  onFavoriteTap: onFavoriteTap,
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _PropertyBody(listing: listing),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PropertyImage extends StatelessWidget {
  final PropertyListing listing;
  final double height;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;

  const _PropertyImage({
    required this.listing,
    required this.height,
    required this.isFavorite,
    required this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (listing.imageUrl.isEmpty)
            _NoPhotoPlaceholder(label: l10n.homeNoPhotoYet)
          else
            Image.network(
              listing.imageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return _NoPhotoPlaceholder(label: l10n.homeNoPhotoYet);
              },
              errorBuilder: (context, error, stackTrace) =>
                  _NoPhotoPlaceholder(label: l10n.homeNoPhotoYet),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 58,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.45),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: _CircleIconButton(
              icon: isFavorite ? Icons.favorite : Icons.favorite_border,
              semanticLabel: l10n.homeFavoriteTooltip,
              isActive: isFavorite,
              onPressed: onFavoriteTap,
            ),
          ),
          if (listing.isVerified)
            Positioned(
              top: 8,
              left: 8,
              child: _VerifiedPill(label: l10n.homeVerified),
            ),
        ],
      ),
    );
  }
}

class _PropertyBody extends StatelessWidget {
  final PropertyListing listing;

  const _PropertyBody({required this.listing});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final formattedPrice =
        NumberFormat.decimalPattern().format(listing.priceEtb);
    final period =
        listing.purpose == ListingPurpose.rent ? l10n.homePricePeriodMonth : '';
    final purposeLabel = listing.purpose == ListingPurpose.rent
        ? l10n.homePropertyForRent
        : l10n.homePropertyForSale;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: RichText(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: context.colors.ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    children: [
                      TextSpan(text: l10n.homePriceEtb(formattedPrice)),
                      if (period.isNotEmpty)
                        TextSpan(
                          text: period,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: context.colors.inkSoft,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                purposeLabel,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: context.colors.inkSoft,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            listing.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Icon(Icons.location_on_outlined,
                  size: 14, color: context.colors.inkSoft),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  listing.locationLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              _MetaItem(icon: Icons.bed_outlined, label: '${listing.bedrooms}'),
              _MetaItem(
                  icon: Icons.bathtub_outlined, label: '${listing.bathrooms}'),
              _MetaItem(
                icon: Icons.square_foot_outlined,
                label: l10n.homeAreaSquareMeters(listing.areaSquareMeters),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final String semanticLabel;
  final bool isActive;
  final VoidCallback? onPressed;

  const _CircleIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.isActive,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      button: true,
      child: IconButton(
        tooltip: semanticLabel,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: isActive
              ? context.colors.dangerPale
              : context.colors.surface2.withValues(alpha: 0.94),
          foregroundColor:
              isActive ? context.colors.danger : context.colors.primary,
          fixedSize: const Size(44, 44),
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.all(10),
        ),
        icon: AnimatedScale(
          scale: isActive ? 1.08 : 1,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 140),
          child: Icon(icon, size: 20),
        ),
      ),
    );
  }
}

class _VerifiedPill extends StatelessWidget {
  final String label;

  const _VerifiedPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: context.colors.successPale,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: context.colors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check,
            size: 11,
            color: context.colors.primary,
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.colors.primary,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _NoPhotoPlaceholder extends StatelessWidget {
  final String label;

  const _NoPhotoPlaceholder({required this.label});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.surface2,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.image_outlined, color: context.colors.inkSoft, size: 28),
            const SizedBox(height: 6),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: context.colors.ink),
        const SizedBox(width: 3),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.colors.ink,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
