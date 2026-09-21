import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/property_listing.dart';

class PropertyCard extends StatelessWidget {
  final PropertyListing listing;
  final bool wide;
  final bool isFavorite;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;

  const PropertyCard({
    required this.listing,
    this.wide = false,
    this.isFavorite = false,
    this.onTap,
    this.onFavoriteTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.m),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Material(
          color: context.colors.surface.withValues(alpha: isDark ? 0.58 : 0.78),
          elevation: isDark ? 14 : 8,
          shadowColor: Colors.black.withValues(alpha: isDark ? 0.62 : 0.20),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.m),
            side: BorderSide(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : Colors.white.withValues(alpha: 0.82),
            ),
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

  const _CompactCard({
    required this.listing,
    required this.isFavorite,
    required this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PropertyImage(
            listing: listing,
            height: 126,
            isFavorite: isFavorite,
            onFavoriteTap: onFavoriteTap,
          ),
          _PropertyBody(listing: listing),
        ],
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
            ColoredBox(
              color: context.colors.primaryPale,
              child: Icon(Icons.apartment, color: context.colors.primary),
            )
          else
            Image.network(
              listing.imageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return ColoredBox(
                  color: context.colors.primaryPale,
                  child: Icon(Icons.apartment, color: context.colors.primary),
                );
              },
              errorBuilder: (context, error, stackTrace) => ColoredBox(
                color: context.colors.primaryPale,
                child: Icon(Icons.apartment, color: context.colors.primary),
              ),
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
            const Positioned(
              top: 8,
              left: 8,
              child: _VerifiedPill(label: 'Available'),
            ),
          Positioned(
            bottom: 8,
            left: 8,
            child: _QualityPill(
              label: l10n.homeQualityScore(listing.qualityScore),
            ),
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
    final formattedPrice = NumberFormat.decimalPattern().format(listing.priceEtb);
    final period = listing.purpose == ListingPurpose.rent ? l10n.homePricePeriodMonth : '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            text: TextSpan(
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.colors.primary,
                    fontFamily: AppTypography.monoLabel(context.colors.primary).fontFamily,
                    fontWeight: FontWeight.w700,
                  ),
              children: [
                TextSpan(text: l10n.homePriceEtb(formattedPrice)),
                TextSpan(
                  text: period,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.colors.inkFaint,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            listing.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 14, color: context.colors.inkSoft),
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
              _MetaItem(icon: Icons.bathtub_outlined, label: '${listing.bathrooms}'),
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
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.black.withValues(alpha: 0.56)
              : Colors.white.withValues(alpha: 0.92),
          foregroundColor: isActive ? context.colors.danger : context.colors.primary,
          fixedSize: const Size(30, 30),
          minimumSize: const Size(30, 30),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: Icon(icon, size: 17),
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
        color: context.colors.primary,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: context.colors.primary.withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check,
            size: 11,
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF11120F)
                : Colors.white,
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF11120F)
                      : Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _QualityPill extends StatelessWidget {
  final String label;

  const _QualityPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
      ),
      child: Text(
        label,
        style: AppTypography.monoLabel(Colors.white).copyWith(
          fontSize: 10,
          fontWeight: FontWeight.w600,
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
