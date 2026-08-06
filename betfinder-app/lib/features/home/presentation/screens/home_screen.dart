import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/settings/app_settings_controller.dart';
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
            _HomeTab(onSearchTap: () => setState(() => _selectedIndex = 1)),
            const _SearchTab(),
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
  final VoidCallback onSearchTap;

  const _HomeTab({required this.onSearchTap});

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
                _SearchButton(label: l10n.homeSearchHint, onTap: onSearchTap),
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
  final VoidCallback onTap;

  const _SearchButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.m),
      onTap: onTap,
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

class _SearchTab extends StatefulWidget {
  const _SearchTab();

  @override
  State<_SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<_SearchTab> {
  final _queryController = TextEditingController();
  ListingPurpose? _purpose;
  PropertyType? _type;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = _queryController.text.trim().toLowerCase();
    final results = mockPropertyListings.where((listing) {
      final matchesQuery = query.isEmpty ||
          listing.title.toLowerCase().contains(query) ||
          listing.locationLabel.toLowerCase().contains(query) ||
          listing.type.label.toLowerCase().contains(query) ||
          listing.purpose.label.toLowerCase().contains(query) ||
          listing.priceEtb.toString().contains(query);
      final matchesPurpose = _purpose == null || listing.purpose == _purpose;
      final matchesType = _type == null || listing.type == _type;
      return matchesQuery && matchesPurpose && matchesType;
    }).toList();

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.navSearch, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 14),
                TextField(
                  controller: _queryController,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: l10n.homeSearchHint,
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear',
                            onPressed: () {
                              _queryController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterChip(
                      label: 'Rent',
                      selected: _purpose == ListingPurpose.rent,
                      onSelected: () => setState(() {
                        _purpose = _purpose == ListingPurpose.rent ? null : ListingPurpose.rent;
                      }),
                    ),
                    _FilterChip(
                      label: 'Sale',
                      selected: _purpose == ListingPurpose.sale,
                      onSelected: () => setState(() {
                        _purpose = _purpose == ListingPurpose.sale ? null : ListingPurpose.sale;
                      }),
                    ),
                    for (final type in PropertyType.values.take(4))
                      _FilterChip(
                        label: type.label,
                        selected: _type == type,
                        onSelected: () => setState(() {
                          _type = _type == type ? null : type;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  '${results.length} result${results.length == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            ),
          ),
        ),
        if (results.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No properties match your search.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            sliver: SliverList.separated(
              itemCount: results.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) => PropertyCard(
                listing: results[index],
                wide: true,
              ),
            ),
          ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      selected: selected,
      label: Text(label),
      onSelected: (_) => onSelected(),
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

class _ProfileTab extends ConsumerStatefulWidget {
  final VoidCallback onSignOut;

  const _ProfileTab({required this.onSignOut});

  @override
  ConsumerState<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<_ProfileTab> {
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsControllerProvider);
    if (_nameController.text.isEmpty) {
      _nameController.text = settings.displayName;
    }

    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(settings.displayName, style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 3),
                            Text(
                              l10n.profileSignedInMessage,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text('Settings', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Display name',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  onSubmitted: (_) => _saveName(),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _saveName,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save name'),
                  ),
                ),
                const SizedBox(height: 18),
                Text('Theme', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.phone_android),
                      label: Text('System'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined),
                      label: Text('Light'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined),
                      label: Text('Dark'),
                    ),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (selection) {
                    ref.read(appSettingsControllerProvider.notifier).setThemeMode(selection.first);
                  },
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: widget.onSignOut,
                    icon: const Icon(Icons.logout),
                    label: Text(l10n.profileSignOut),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _saveName() {
    ref.read(appSettingsControllerProvider.notifier).setDisplayName(_nameController.text);
    FocusManager.instance.primaryFocus?.unfocus();
  }
}

extension on ListingPurpose {
  String get label {
    return switch (this) {
      ListingPurpose.rent => 'Rent',
      ListingPurpose.sale => 'Sale',
    };
  }
}

extension on PropertyType {
  String get label {
    return switch (this) {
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
