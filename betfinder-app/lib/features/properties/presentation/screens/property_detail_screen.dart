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
    final price = NumberFormat.decimalPattern().format(listing.priceEtb);
    final description = _showAmharic
        ? (_translatedAm ?? listing.descriptionAm)
        : (_translatedEn ?? listing.descriptionEn);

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
                onPressed: () => _showMessage('Saved to favorites'),
                icon: const Icon(Icons.favorite_border),
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _ListingImage(
                imageUrl: listing.imageUrl,
                title: listing.title,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 760;
                      final details = _buildDetails(
                        context,
                        listing,
                        description,
                        price,
                      );
                      final booking = _BookingCard(
                        listing: listing,
                        onBook: _bookVisit,
                        onMessage: _startChat,
                      );
                      return isWide
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 7, child: details),
                                const SizedBox(width: 28),
                                SizedBox(width: 320, child: booking),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                details,
                                const SizedBox(height: 24),
                                booking
                              ],
                            );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetails(
    BuildContext context,
    PropertyListing listing,
    String description,
    String price,
  ) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _DetailPill(
              icon: Icons.home_work_outlined,
              label: listing.purpose == ListingPurpose.rent
                  ? 'For rent'
                  : 'For sale',
            ),
            if (listing.isVerified)
              _DetailPill(icon: Icons.verified, label: l10n.homeVerified),
            _DetailPill(
              icon: Icons.speed_outlined,
              label: l10n.homeQualityScore(listing.qualityScore),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(listing.title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.location_on_outlined, color: context.colors.inkSoft),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                listing.locationLabel,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'ETB $price${listing.purpose == ListingPurpose.rent ? ' / month' : ''}',
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(color: context.colors.primary),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _FactTile(
              icon: Icons.bed_outlined,
              label: '${listing.bedrooms} bedrooms',
            ),
            _FactTile(
              icon: Icons.bathtub_outlined,
              label: '${listing.bathrooms} bathrooms',
            ),
            _FactTile(
              icon: Icons.square_foot_outlined,
              label: '${listing.areaSquareMeters} m²',
            ),
            _FactTile(
              icon: Icons.apartment_outlined,
              label: _propertyTypeLabel(listing.type),
            ),
          ],
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: Text(
                'Description',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton.icon(
              onPressed: _isTranslating
                  ? null
                  : () async {
                      setState(() => _showAmharic = !_showAmharic);
                      await _translateIfNeeded();
                    },
              icon: _isTranslating
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.translate),
              label: Text(_showAmharic ? 'English' : 'አማርኛ'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(description, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 28),
        Text('Location', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Container(
          height: 180,
          decoration: BoxDecoration(
            color: context.colors.surface2,
            borderRadius: BorderRadius.circular(AppRadius.l),
            border: Border.all(color: context.colors.line),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.map_outlined,
                    size: 36, color: context.colors.primary),
                const SizedBox(height: 8),
                Text('${listing.city}, ${listing.region}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: context.colors.primaryPale,
            child: Icon(Icons.person_outline, color: context.colors.primary),
          ),
          title: Text(listing.sellerName),
          subtitle: Text(l10n.propertyViewOwnerProfile),
          trailing: const Icon(Icons.chevron_right),
          onTap: listing.ownerId == null
              ? null
              : () => context.push(
                    '${AppRoutePaths.ownerProfile}/${listing.ownerId}',
                  ),
        ),
      ],
    );
  }

  void _showMessage(String message) {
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
    } on ChatUnavailableException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Could not start the chat. Please try again.');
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
    } on ChatUnavailableException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Could not book the visit. Please try again.');
    }
  }

  bool _requireAuthForAction(String message) {
    final authState = ref.read(authControllerProvider);
    final isSignedIn = !authState.hasError && authState.valueOrNull != null;
    if (isSignedIn) return true;
    _showMessage(message);
    context.go(AppRoutePaths.auth);
    return false;
  }

  String _propertyTypeLabel(PropertyType type) => switch (type) {
        PropertyType.apartment => 'Apartment',
        PropertyType.villa => 'Villa',
        PropertyType.house => 'House',
        PropertyType.condominium => 'Condominium',
        PropertyType.sharedHouse => 'Shared house',
        PropertyType.commercial => 'Commercial',
        PropertyType.office => 'Office',
        PropertyType.land => 'Land',
      };

  Future<void> _translateIfNeeded() async {
    final source = _showAmharic
        ? widget.listing.descriptionEn
        : widget.listing.descriptionAm;
    final existing = _showAmharic
        ? widget.listing.descriptionAm
        : widget.listing.descriptionEn;
    if (existing.trim().isNotEmpty || source.trim().isEmpty) return;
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

class _ListingImage extends StatelessWidget {
  final String imageUrl;
  final String title;

  const _ListingImage({required this.imageUrl, required this.title});

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: context.colors.primaryPale,
      child: Center(
        child: Icon(Icons.apartment, color: context.colors.primary, size: 56),
      ),
    );
    if (imageUrl.isEmpty) return fallback;
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      semanticLabel: title,
      errorBuilder: (context, error, stackTrace) => fallback,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : fallback,
    );
  }
}

class _BookingCard extends StatelessWidget {
  final PropertyListing listing;
  final VoidCallback onBook;
  final VoidCallback onMessage;

  const _BookingCard({
    required this.listing,
    required this.onBook,
    required this.onMessage,
  });

  @override
  Widget build(BuildContext context) {
    final price = NumberFormat.decimalPattern().format(listing.priceEtb);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'ETB $price',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(color: context.colors.primary),
            ),
            if (listing.purpose == ListingPurpose.rent)
              Text('per month', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onBook,
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('Book a visit'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onMessage,
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Message owner'),
            ),
            const SizedBox(height: 10),
            Text(
              'Free to book. You can cancel anytime.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _DetailPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Container(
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

class _FactTile extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FactTile({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: context.colors.surface2,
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
