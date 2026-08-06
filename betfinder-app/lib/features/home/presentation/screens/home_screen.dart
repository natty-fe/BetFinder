import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../location/application/location_providers.dart';
import '../../../properties/data/mock_property_listings.dart';
import '../../../properties/domain/entities/property_listing.dart';
import '../../../properties/presentation/widgets/property_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            const _HomeTab(),
            _ComingSoonTab(title: l10n.navSearch),
            _ComingSoonTab(title: l10n.navFavorites),
            _ComingSoonTab(title: l10n.navChat),
            _ProfileTab(onSignOut: () => ref.read(authControllerProvider.notifier).signOut()),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.search_outlined),
            selectedIcon: const Icon(Icons.search),
            label: l10n.navSearch,
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_border),
            selectedIcon: const Icon(Icons.favorite),
            label: l10n.navFavorites,
          ),
          NavigationDestination(
            icon: const Icon(Icons.chat_bubble_outline),
            selectedIcon: const Icon(Icons.chat_bubble),
            label: l10n.navChat,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _TopBar(),
                const SizedBox(height: 14),
                _SearchButton(label: l10n.homeSearchHint),
                const SizedBox(height: 14),
                _CategoryRail(
                  labels: [
                    l10n.homeCategoryAll,
                    l10n.homeCategoryRent,
                    l10n.homeCategorySale,
                    l10n.homeCategoryApartments,
                    l10n.homeCategoryVillas,
                  ],
                ),
                const SizedBox(height: 22),
                _HorizontalSection(
                  title: l10n.homeSectionNearby,
                  listings: mockPropertyListings.take(3).toList(),
                ),
                _HorizontalSection(
                  title: l10n.homeSectionRecent,
                  listings: mockPropertyListings.skip(2).take(3).toList(),
                ),
                _VerticalSection(
                  title: l10n.homeSectionRecommended,
                  listings: mockPropertyListings,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selectedLocation = ref.watch(locationControllerProvider).selectedLocation;
    final locationTitle = selectedLocation?.city ?? l10n.homeLocationLabel;
    final locationDetail = selectedLocation == null
        ? l10n.homeLocationDetail
        : l10n.homeLocationDetailDynamic(selectedLocation.subcity);

    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: context.colors.primaryPale,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.location_on, color: context.colors.primary, size: 21),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(locationTitle, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(locationDetail, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        IconButton.filledTonal(
          tooltip: l10n.homeNotificationTooltip,
          onPressed: () {},
          icon: const Icon(Icons.notifications_outlined),
        ),
      ],
    );
  }
}

class _SearchButton extends StatelessWidget {
  final String label;

  const _SearchButton({required this.label});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.m),
      onTap: () {},
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        decoration: BoxDecoration(
          color: context.colors.surface,
          border: Border.all(color: context.colors.line, width: 1.5),
          borderRadius: BorderRadius.circular(AppRadius.m),
        ),
        child: Row(
          children: [
            Icon(Icons.search, color: context.colors.inkFaint, size: 21),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: context.colors.inkFaint,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            Icon(Icons.tune, color: context.colors.primary, size: 20),
          ],
        ),
      ),
    );
  }
}

class _CategoryRail extends StatelessWidget {
  final List<String> labels;

  const _CategoryRail({required this.labels});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isSelected = index == 0;
          return Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 15),
            decoration: BoxDecoration(
              color: isSelected ? context.colors.primary : context.colors.surface,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: isSelected ? context.colors.primary : context.colors.line,
                width: 1.5,
              ),
            ),
            child: Text(
              labels[index],
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: isSelected ? Colors.white : context.colors.inkSoft,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          );
        },
      ),
    );
  }
}

class _HorizontalSection extends StatelessWidget {
  final String title;
  final List<PropertyListing> listings;

  const _HorizontalSection({required this.title, required this.listings});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        children: [
          _SectionHeader(title: title, actionLabel: l10n.homeSeeAll),
          const SizedBox(height: 12),
          SizedBox(
            height: 258,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: listings.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) => PropertyCard(listing: listings[index]),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalSection extends StatelessWidget {
  final String title;
  final List<PropertyListing> listings;

  const _VerticalSection({required this.title, required this.listings});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          _SectionHeader(title: title, actionLabel: l10n.homeSeeAll),
          const SizedBox(height: 12),
          ...listings.map(
            (listing) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: PropertyCard(listing: listing, wide: true),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;

  const _SectionHeader({required this.title, required this.actionLabel});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 18)),
        TextButton(
          onPressed: () {},
          child: Text(
            actionLabel,
            style: TextStyle(color: context.colors.accentDeep, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _ComingSoonTab extends StatelessWidget {
  final String title;

  const _ComingSoonTab({required this.title});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.construction_outlined, size: 36, color: context.colors.inkFaint),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              l10n.homeFeatureComingSoon,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  final VoidCallback onSignOut;

  const _ProfileTab({required this.onSignOut});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.navProfile, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.m),
              border: Border.all(color: context.colors.line),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: context.colors.primaryPale,
                  foregroundColor: context.colors.primary,
                  child: const Icon(Icons.person),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.profileSignedInMessage,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onSignOut,
              icon: const Icon(Icons.logout),
              label: Text(l10n.profileSignOut),
            ),
          ),
        ],
      ),
    );
  }
}
