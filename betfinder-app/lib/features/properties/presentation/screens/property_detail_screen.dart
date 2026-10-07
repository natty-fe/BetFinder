import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../chat/application/chat_providers.dart';
import '../../../chat/data/chat_repository.dart';
import '../../data/services/property_translation_service.dart';
import '../../domain/entities/property_listing.dart';

class PropertyDetailScreen extends ConsumerStatefulWidget {
  final PropertyListing listing;

  const PropertyDetailScreen({required this.listing, super.key});

  @override
  ConsumerState<PropertyDetailScreen> createState() =>
      _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends ConsumerState<PropertyDetailScreen> {
  late bool _showAmharic;
  String? _translatedEn;
  String? _translatedAm;
  bool _isTranslating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _showAmharic = Localizations.localeOf(context).languageCode == 'am';
  }

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;
    final l10n = AppLocalizations.of(context);
    final formattedPrice =
        NumberFormat.decimalPattern().format(listing.priceEtb);
    final pricePeriod =
        listing.purpose == ListingPurpose.rent ? l10n.homePricePeriodMonth : '';
    final description = _currentDescription(listing);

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
              background: listing.imageUrl.isEmpty
                  ? ColoredBox(
                      color: context.colors.primaryPale,
                      child: Icon(Icons.apartment,
                          color: context.colors.primary, size: 56),
                    )
                  : Image.network(
                      listing.imageUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return ColoredBox(
                          color: context.colors.primaryPale,
                          child: Icon(Icons.apartment,
                              color: context.colors.primary, size: 56),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) => ColoredBox(
                        color: context.colors.primaryPale,
                        child: Icon(Icons.apartment,
                            color: context.colors.primary, size: 56),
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
                      if (listing.isVerified)
                        _DetailPill(
                            icon: Icons.verified, label: l10n.homeVerified),
                      if (listing.isVerified) const SizedBox(width: 8),
                      _DetailPill(
                          icon: Icons.speed_outlined,
                          label: l10n.homeQualityScore(listing.qualityScore)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(listing.title,
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined,
                          size: 18, color: context.colors.inkSoft),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(listing.locationLabel,
                            style: Theme.of(context).textTheme.bodyMedium),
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
                      _FactTile(
                          icon: Icons.bed_outlined,
                          label: '${listing.bedrooms} bedrooms'),
                      _FactTile(
                          icon: Icons.bathtub_outlined,
                          label: '${listing.bathrooms} bathrooms'),
                      _FactTile(
                        icon: Icons.square_foot_outlined,
                        label:
                            l10n.homeAreaSquareMeters(listing.areaSquareMeters),
                      ),
                      _FactTile(
                          icon: Icons.home_work_outlined,
                          label: _propertyTypeLabel(listing.type)),
                      _FactTile(
                          icon: Icons.sell_outlined,
                          label: _purposeLabel(listing.purpose)),
                      _FactTile(
                          icon: Icons.chair_outlined,
                          label: _furnishingLabel(listing.furnishingStatus)),
                      _FactTile(
                          icon: Icons.layers_outlined,
                          label: 'Floor ${listing.floorLevel}'),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Details',
                            style: Theme.of(context).textTheme.titleLarge),
                      ),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('EN')),
                          ButtonSegment(value: true, label: Text('አማ')),
                        ],
                        selected: {_showAmharic},
                        onSelectionChanged: (value) {
                          setState(() => _showAmharic = value.first);
                          _translateIfNeeded();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_isTranslating) ...[
                    LinearProgressIndicator(color: context.colors.accent),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (listing.ownerId != null &&
                      listing.ownerId!.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: context.colors.primaryPale,
                        child: Icon(Icons.person_outline,
                            color: context.colors.primary),
                      ),
                      title: Text(listing.sellerName),
                      subtitle: Text(l10n.propertyViewOwnerProfile),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(
                        '${AppRoutePaths.ownerProfile}/${listing.ownerId}',
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _startChat,
                          icon: const Icon(Icons.chat_bubble_outline),
                          label: const Text('Message'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _bookVisit,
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
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _startChat() async {
    if (!_requireAuthForAction('Sign in to message the owner.')) return;

    try {
      final conversationId =
          await ref.read(chatRepositoryProvider).startConversation(
                propertyId: widget.listing.id,
                ownerId: widget.listing.ownerId,
                propertyTitle: widget.listing.title,
              );
      ref.invalidate(chatConversationsProvider);
      if (!mounted) return;
      context.go('${AppRoutePaths.home}?chat=$conversationId');
    } on ChatUnavailableException catch (e) {
      if (!mounted) return;
      _showMessage(context, e.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage(context, 'Could not start the chat. Please try again.');
    }
  }

  Future<void> _bookVisit() async {
    if (!_requireAuthForAction('Sign in to book a visit.')) return;

    try {
      final repository = ref.read(chatRepositoryProvider);
      final conversationId = await repository.startConversation(
        propertyId: widget.listing.id,
        ownerId: widget.listing.ownerId,
        propertyTitle: widget.listing.title,
      );
      await repository.sendMessage(
        conversationId: conversationId,
        text: 'I would like to book a visit for ${widget.listing.title}.',
      );
      ref.invalidate(chatConversationsProvider);
      ref.invalidate(chatMessagesProvider(conversationId));
      if (!mounted) return;
      context.go('${AppRoutePaths.home}?chat=$conversationId');
    } on ChatUnavailableException catch (e) {
      if (!mounted) return;
      _showMessage(context, e.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage(context, 'Could not book the visit. Please try again.');
    }
  }

  bool _requireAuthForAction(String message) {
    final authState = ref.read(authControllerProvider);
    final isSignedIn = !authState.hasError && authState.valueOrNull != null;
    if (isSignedIn) return true;
    _showMessage(context, message);
    context.go(AppRoutePaths.auth);
    return false;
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

  String _furnishingLabel(FurnishingStatus status) {
    return switch (status) {
      FurnishingStatus.furnished => 'Furnished',
      FurnishingStatus.semiFurnished => 'Semi furnished',
      FurnishingStatus.unfurnished => 'Normal',
    };
  }

  String _currentDescription(PropertyListing listing) {
    if (_showAmharic) {
      return _translatedAm ?? listing.descriptionAm;
    }
    return _translatedEn ?? listing.descriptionEn;
  }

  Future<void> _translateIfNeeded() async {
    final listing = widget.listing;
    if (_showAmharic && listing.descriptionAm.trim().isNotEmpty) return;
    if (!_showAmharic && listing.descriptionEn.trim().isNotEmpty) return;

    final source = _showAmharic ? listing.descriptionEn : listing.descriptionAm;
    if (source.trim().isEmpty) return;

    setState(() => _isTranslating = true);
    try {
      final translated =
          await ref.read(propertyTranslationServiceProvider).translate(
                text: source,
                sourceLanguage: _showAmharic ? 'en' : 'am',
                targetLanguage: _showAmharic ? 'am' : 'en',
              );
      if (!mounted) return;
      setState(() {
        if (_showAmharic) {
          _translatedAm = translated;
        } else {
          _translatedEn = translated;
        }
      });
    } finally {
      if (mounted) setState(() => _isTranslating = false);
    }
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? context.colors.primaryPale : context.colors.surface,
        border: Border.all(
            color: isDark
                ? context.colors.primary.withValues(alpha: 0.35)
                : context.colors.line),
        borderRadius: BorderRadius.circular(AppRadius.s),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 18,
              color: isDark
                  ? context.colors.primaryLight
                  : context.colors.inkSoft),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: context.colors.ink,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}
