import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/settings/app_settings_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/glass_panel.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/hardcoded_localizations.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../chat/application/chat_providers.dart';
import '../../../chat/domain/chat_models.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../location/application/location_providers.dart';
import '../../../location/data/ethiopia_location_options.dart';
import '../../../location/domain/entities/ethiopian_location.dart';
import '../../../location/presentation/location_failure_text.dart';
import '../../../location/presentation/widgets/location_picker.dart';
import '../../../profile/application/profile_details_controller.dart';
import '../../../profile/application/role_state_controller.dart';
import '../../../profile/presentation/widgets/profile_details_form.dart';
import '../../../profile/presentation/widgets/role_switch.dart';
import '../../../properties/application/property_listings_provider.dart';
import '../../../properties/data/mock_property_listings.dart';
import '../../../properties/domain/entities/property_listing.dart';
import '../../../properties/presentation/widgets/property_card.dart';

const double _wideContentMaxWidth = 1200;

class HomeScreen extends ConsumerStatefulWidget {
  final int initialTabIndex;
  final String? initialChatConversationId;
  final bool requestSellerMode;
  final String sellerDestination;
  final bool showSellerInquiriesOnly;

  const HomeScreen({
    super.key,
    this.initialTabIndex = 0,
    this.initialChatConversationId,
    this.requestSellerMode = false,
    this.sellerDestination = AppRoutePaths.postProperty,
    this.showSellerInquiriesOnly = false,
  });

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedIndex = 0;
  bool _chatThreadOpen = false;
  bool _sellerRouteHandled = false;
  final Set<String> _favoriteIds = <String>{};
  DateTime? _lastBackPressed;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTabIndex;
    _chatThreadOpen =
        widget.initialTabIndex == 3 && widget.initialChatConversationId != null;
    Future.microtask(
      () => ref.read(roleStateControllerProvider.notifier).load(),
    );
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialChatConversationId !=
            widget.initialChatConversationId &&
        widget.initialChatConversationId != null) {
      setState(() {
        _selectedIndex = 3;
        _chatThreadOpen = true;
      });
    }
  }

  void _toggleFavorite(PropertyListing listing) {
    if (!_requireAuthForAction('Sign in to save favorite properties.')) return;

    setState(() {
      if (_favoriteIds.contains(listing.id)) {
        _favoriteIds.remove(listing.id);
      } else {
        _favoriteIds.add(listing.id);
      }
    });
    _showSnack(
      context,
      _favoriteIds.contains(listing.id)
          ? 'Saved to favorites'
          : 'Removed from favorites',
    );
  }

  bool get _isSignedIn {
    final authState = ref.read(authControllerProvider);
    return !authState.hasError && authState.valueOrNull != null;
  }

  bool _requireAuthForAction(String message) {
    if (_isSignedIn) return true;
    _showSnack(context, message);
    context.go(AppRoutePaths.auth);
    return false;
  }

  void _selectTab(int index) {
    final roleState = ref.read(roleStateControllerProvider);
    if (index == 7) {
      if (roleState.activeRole == AppRole.seller) {
        context.push(AppRoutePaths.postProperty);
      }
      return;
    }
    if (index == 6) {
      context.go(AppRoutePaths.myListings);
      return;
    }
    if (index == 8) {
      context.go(AppRoutePaths.inquiries);
      return;
    }
    if (index >= 6 &&
        (!roleState.sellerEnabled || roleState.activeRole != AppRole.seller)) {
      return;
    }
    if ((index == 2 || index == 3 || index == 4 || index == 5) &&
        !_requireAuthForAction('Sign in to use this feature.')) {
      return;
    }
    setState(() {
      _selectedIndex = index;
      if (index != 3) _chatThreadOpen = false;
    });
  }

  Future<void> _handleSellerRouteRequest() async {
    if (_sellerRouteHandled || !widget.requestSellerMode || !mounted) return;
    _sellerRouteHandled = true;
    final controller = ref.read(roleStateControllerProvider.notifier);
    final roleState = ref.read(roleStateControllerProvider);

    if (roleState.sellerEnabled) {
      if (roleState.activeRole != AppRole.seller) {
        final switched = await controller.switchActiveRole(AppRole.seller);
        if (!switched) {
          if (!mounted) return;
          final l10n = AppLocalizations.of(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.roleSwitchFailed),
              action: SnackBarAction(
                label: l10n.commonRetry,
                onPressed: () {
                  _sellerRouteHandled = false;
                  _handleSellerRouteRequest();
                },
              ),
            ),
          );
          return;
        }
        if (mounted) _announceSellerModeChange();
      }
      if (mounted) context.go(widget.sellerDestination);
      return;
    }

    final enabled = await showDialog<bool>(
      context: context,
      builder: (context) => const BecomeSellerDialog(),
    );
    if (enabled == true && mounted) {
      _announceSellerModeChange();
      context.go(widget.sellerDestination);
    }
  }

  void _announceSellerModeChange() {
    final l10n = AppLocalizations.of(context);
    SemanticsService.sendAnnouncement(
      View.of(context),
      l10n.roleSwitchedToSeller,
      Directionality.of(context),
    );
  }

  Future<void> _openBecomeSellerDialog(BuildContext context) async {
    final enabled = await showDialog<bool>(
      context: context,
      builder: (context) => const BecomeSellerDialog(),
    );
    if (enabled == true && mounted) _announceSellerModeChange();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(roleStateControllerProvider, (previous, next) {
      if (next.hasLoaded && widget.requestSellerMode) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleSellerRouteRequest();
        });
      }
      if (previous != null && previous.activeRole != next.activeRole) {
        setState(() {
          _selectedIndex = 0;
          _chatThreadOpen = false;
        });
      }
    });
    final l10n = AppLocalizations.of(context);
    final roleState = ref.watch(roleStateControllerProvider);
    final isSellerMode =
        roleState.sellerEnabled && roleState.activeRole == AppRole.seller;
    if (widget.requestSellerMode &&
        roleState.hasLoaded &&
        !_sellerRouteHandled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleSellerRouteRequest();
      });
    }
    final listingsState = ref.watch(propertyListingsProvider);
    final listings = listingsState.valueOrNull ?? mockPropertyListings;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_selectedIndex != 0) {
          setState(() => _selectedIndex = 0);
          return;
        }
        final now = DateTime.now();
        final shouldExit = _lastBackPressed != null &&
            now.difference(_lastBackPressed!) < const Duration(seconds: 2);
        if (shouldExit) {
          SystemNavigator.pop();
          return;
        }
        _lastBackPressed = now;
        _showSnack(context, 'Press back again to exit.');
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final destinations = _navDestinations(l10n, sellerMode: isSellerMode);
          final bottomDestinations = destinations;
          final wideLayout = constraints.maxWidth > 1024;
          final pages = [
            _HomeTab(
              listings: listings,
              isLoading: listingsState.isLoading,
              favoriteIds: _favoriteIds,
              onFavoriteToggle: _toggleFavorite,
              onSearchTap: () => _selectTab(1),
              onOpenListing: (listing) =>
                  context.push(AppRoutePaths.propertyDetail(listing.id)),
              onBecomeSeller: () => _openBecomeSellerDialog(context),
            ),
            _SearchTab(
              listings: listings,
              favoriteIds: _favoriteIds,
              onFavoriteToggle: _toggleFavorite,
            ),
            _FavoritesTab(
              listings: listings,
              favoriteIds: _favoriteIds,
              onFavoriteToggle: _toggleFavorite,
              onExplore: () => _selectTab(1),
            ),
            _ChatTab(
              initialConversationId: widget.initialChatConversationId,
              sellerInquiriesOnly: widget.showSellerInquiriesOnly,
              onThreadChanged: (isOpen) {
                if (_chatThreadOpen != isOpen) {
                  setState(() => _chatThreadOpen = isOpen);
                }
              },
            ),
            const NotificationsScreen(),
            _ProfileTab(
              listings: listings,
              savedHomesCount: _favoriteIds.length,
              onOpenFavorites: () => _selectTab(2),
              onSignOut: () =>
                  ref.read(authControllerProvider.notifier).signOut(),
            ),
            if (isSellerMode)
              _SellerListingsTab(
                listings: _currentUserListings(listings),
                onPostProperty: () => context.push(AppRoutePaths.postProperty),
              ),
          ];

          if (wideLayout) {
            return Scaffold(
              backgroundColor: context.colors.bg,
              body: Stack(
                children: [
                  const Positioned.fill(child: _MidnightAtmosphere()),
                  SafeArea(
                    child: Row(
                      children: [
                        _DesktopNavRail(
                          selectedIndex: _selectedIndex,
                          destinations: destinations,
                          onSelected: _selectTab,
                        ),
                        Expanded(child: pages[_selectedIndex]),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          final navInset = _chatThreadOpen
              ? 0.0
              : 110 + MediaQuery.viewPaddingOf(context).bottom;
          return Scaffold(
            extendBody: true,
            backgroundColor: Colors.transparent,
            body: SafeArea(
              bottom: false,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.bg,
                  gradient: RadialGradient(
                    center: const Alignment(-.9, -1),
                    radius: 1.5,
                    colors: [
                      context.colors.primary.withValues(alpha: .1),
                      context.colors.bg,
                    ],
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: navInset),
                      child: SizedBox.expand(child: pages[_selectedIndex]),
                    ),
                    if (!_chatThreadOpen)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: _FloatingBottomNav(
                          selectedIndex: _selectedIndex,
                          onSelected: _selectTab,
                          destinations: bottomDestinations,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<NavigationDestination> _navDestinations(
    AppLocalizations l10n, {
    bool sellerMode = false,
  }) {
    final destinations = <NavigationDestination>[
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
        icon: const Icon(Icons.notifications_none_outlined),
        selectedIcon: const Icon(Icons.notifications),
        label: l10n.navNotifications,
      ),
      NavigationDestination(
        icon: const Icon(Icons.person_outline),
        selectedIcon: const Icon(Icons.person),
        label: l10n.navProfile,
      ),
    ];
    if (sellerMode) {
      destinations.addAll([
        NavigationDestination(
          icon: const Icon(Icons.home_work_outlined),
          selectedIcon: const Icon(Icons.home_work),
          label: l10n.navMyListings,
        ),
        NavigationDestination(
          icon: const Icon(Icons.add_home_work_outlined),
          selectedIcon: const Icon(Icons.add_home_work),
          label: l10n.navAddListing,
        ),
        NavigationDestination(
          icon: const Icon(Icons.mark_email_unread_outlined),
          selectedIcon: const Icon(Icons.mark_email_read),
          label: l10n.navInquiries,
        ),
      ]);
    }
    return destinations;
  }

  List<PropertyListing> _currentUserListings(List<PropertyListing> listings) {
    final userId = ref.read(authControllerProvider).valueOrNull?.id;
    if (userId == null) return const [];
    return listings.where((listing) => listing.ownerId == userId).toList();
  }
}

class _SellerListingsTab extends StatelessWidget {
  final List<PropertyListing> listings;
  final VoidCallback onPostProperty;

  const _SellerListingsTab({
    required this.listings,
    required this.onPostProperty,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _wideContentMaxWidth),
          child: _OwnerPostsCard(
            listings: listings,
            onPostProperty: onPostProperty,
          ),
        ),
      ),
    );
  }
}

class _FloatingBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<NavigationDestination> destinations;

  const _FloatingBottomNav({
    required this.selectedIndex,
    required this.onSelected,
    required this.destinations,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: GlassPanel(
            padding: const EdgeInsets.all(6),
            radius: 28,
            color: context.colors.glassBg,
            border: Border.all(color: context.colors.glassBorder),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var index = 0; index < destinations.length; index++)
                    if (destinations.length <= 5)
                      SizedBox(
                        width: 112,
                        child: _FloatingNavItem(
                          destination: destinations[index],
                          isSelected: selectedIndex == index,
                          onTap: () => onSelected(index),
                        ),
                      )
                    else
                      SizedBox(
                        width: 88,
                        child: _FloatingNavItem(
                          destination: destinations[index],
                          isSelected: selectedIndex == index,
                          onTap: () => onSelected(index),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingNavItem extends StatelessWidget {
  final NavigationDestination destination;
  final bool isSelected;
  final VoidCallback onTap;

  const _FloatingNavItem({
    required this.destination,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: destination.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 56),
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
            decoration: BoxDecoration(
              color:
                  isSelected ? context.colors.primaryPale : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconTheme(
                  data: IconThemeData(
                    size: 20,
                    color: isSelected
                        ? context.colors.primary
                        : context.colors.inkSoft,
                  ),
                  child: isSelected
                      ? (destination.selectedIcon ?? destination.icon)
                      : destination.icon,
                ),
                const SizedBox(height: 3),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: isSelected
                            ? context.colors.primary
                            : context.colors.inkSoft,
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopNavRail extends StatelessWidget {
  final int selectedIndex;
  final List<NavigationDestination> destinations;
  final ValueChanged<int> onSelected;

  const _DesktopNavRail({
    required this.selectedIndex,
    required this.destinations,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 224,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: GlassPanel(
          padding: const EdgeInsets.all(10),
          radius: AppRadius.l,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 22),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: context.colors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.home_work_rounded,
                        color: context.colors.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Yenebet',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              for (var index = 0; index < destinations.length; index++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: _DesktopNavItem(
                    destination: destinations[index],
                    selected: selectedIndex == index,
                    onTap: () => onSelected(index),
                  ),
                ),
              const Spacer(),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: context.colors.surface2,
                  borderRadius: BorderRadius.circular(AppRadius.s),
                  border: Border.all(color: context.colors.line),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: context.colors.primary,
                      foregroundColor: context.colors.onPrimary,
                      child: const Text('N',
                          style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Nathan',
                              style: Theme.of(context).textTheme.labelLarge),
                          Text(
                            'Renter',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: context.colors.inkSoft,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.expand_more, color: context.colors.inkSoft),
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

class _MidnightAtmosphere extends StatelessWidget {
  const _MidnightAtmosphere();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.bg,
          gradient: const RadialGradient(
            center: Alignment(-.9, -1),
            radius: 1.25,
            colors: [Color(0x292FD9B0), Colors.transparent],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _DesktopNavItem extends StatelessWidget {
  final NavigationDestination destination;
  final bool selected;
  final VoidCallback onTap;

  const _DesktopNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: SizedBox(
        width: double.infinity,
        child: TextButton.icon(
          onPressed: onTap,
          style: TextButton.styleFrom(
            alignment: Alignment.centerLeft,
            foregroundColor:
                selected ? context.colors.primary : context.colors.inkSoft,
            backgroundColor:
                selected ? context.colors.primaryPale : Colors.transparent,
            minimumSize: const Size.fromHeight(48),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.s),
            ),
          ),
          icon: selected
              ? (destination.selectedIcon ?? destination.icon)
              : destination.icon,
          label: Text(destination.label),
        ),
      ),
    );
  }
}

class _HomeTab extends StatefulWidget {
  final List<PropertyListing> listings;
  final bool isLoading;
  final Set<String> favoriteIds;
  final ValueChanged<PropertyListing> onFavoriteToggle;
  final VoidCallback onSearchTap;
  final ValueChanged<PropertyListing> onOpenListing;
  final VoidCallback onBecomeSeller;

  const _HomeTab({
    required this.listings,
    required this.isLoading,
    required this.favoriteIds,
    required this.onFavoriteToggle,
    required this.onSearchTap,
    required this.onOpenListing,
    required this.onBecomeSeller,
  });

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  int _selectedPurpose = 0;
  int _selectedPropertyType = 0;
  final _scrollController = ScrollController();
  double _scrollFade = 1;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      final nextFade =
          (1 - (_scrollController.offset / 72)).clamp(0.0, 1.0).toDouble();
      if ((nextFade - _scrollFade).abs() < 0.04) return;
      if (!mounted) return;
      setState(() => _scrollFade = nextFade);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filteredListings = widget.listings.where((listing) {
      final purposeMatches = _selectedPurpose == 0
          ? listing.purpose == ListingPurpose.rent
          : listing.purpose == ListingPurpose.sale;
      final typeMatches = switch (_selectedPropertyType) {
        0 => true,
        1 => listing.type == PropertyType.apartment,
        2 => listing.type == PropertyType.villa,
        _ => listing.type == PropertyType.apartment && listing.bedrooms <= 1,
      };
      return purposeMatches && typeMatches;
    }).toList(growable: false);

    return Stack(
      fit: StackFit.expand,
      children: [
        SingleChildScrollView(
          controller: _scrollController,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _wideContentMaxWidth),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(26, 112, 26, 48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back, Nathan',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: context.colors.inkSoft,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text.rich(
                      TextSpan(
                        style:
                            Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  fontSize: 40,
                                  height: 1.14,
                                ),
                        children: [
                          const TextSpan(text: 'Find a home that feels '),
                          TextSpan(
                            text: 'like yours',
                            style: TextStyle(color: context.colors.primary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    _SearchButton(
                      label: l10n.homeSearchHint,
                      filtersLabel: l10n.homeFiltersLabel,
                      onTap: widget.onSearchTap,
                    ),
                    const SizedBox(height: 14),
                    _CategoryRail(
                      labels: [l10n.homeCategoryRent, l10n.homeCategorySale],
                      selectedIndex: _selectedPurpose,
                      onSelected: (index) {
                        setState(() => _selectedPurpose = index);
                      },
                    ),
                    const SizedBox(height: 8),
                    _CategoryRail(
                      labels: [
                        l10n.homeFilterAllTypes,
                        l10n.homeCategoryApartments,
                        l10n.homeCategoryVillas,
                        l10n.homeCategoryStudio,
                      ],
                      selectedIndex: _selectedPropertyType,
                      onSelected: (index) {
                        setState(() => _selectedPropertyType = index);
                      },
                    ),
                    const SizedBox(height: 22),
                    _BrowseAreaChips(onSelected: widget.onSearchTap),
                    const SizedBox(height: 22),
                    if (filteredListings.isNotEmpty) ...[
                      _FeaturedPropertyCard(
                        listing: filteredListings.first,
                        onViewDetails: () =>
                            widget.onOpenListing(filteredListings.first),
                      ),
                      const SizedBox(height: 28),
                    ],
                    if (widget.isLoading)
                      _HomeSkeletonGrid(title: l10n.homeSectionRecommended)
                    else if (filteredListings.isEmpty)
                      _HomeEmptyState(
                        title: l10n.homeNoListings,
                        subtitle: l10n.homeNoListingsSubtitle,
                      )
                    else ...[
                      _HorizontalSection(
                        title: l10n.homeSectionNearby,
                        listings: filteredListings.take(3).toList(),
                        favoriteIds: widget.favoriteIds,
                        onFavoriteToggle: widget.onFavoriteToggle,
                        onSeeAll: widget.onSearchTap,
                      ),
                      _HorizontalSection(
                        title: l10n.homeSectionRecent,
                        listings: filteredListings.skip(2).take(3).toList(),
                        favoriteIds: widget.favoriteIds,
                        onFavoriteToggle: widget.onFavoriteToggle,
                        onSeeAll: widget.onSearchTap,
                      ),
                      _VerticalSection(
                        title: l10n.homeSectionRecommended,
                        listings: filteredListings,
                        favoriteIds: widget.favoriteIds,
                        onFavoriteToggle: widget.onFavoriteToggle,
                        onSeeAll: widget.onSearchTap,
                      ),
                    ],
                    const SizedBox(height: 26),
                    _BecomeSellerBanner(onPressed: widget.onBecomeSeller),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _GlassHomeHeader(scrollFade: _scrollFade),
        ),
      ],
    );
  }
}

class _BrowseAreaChips extends StatelessWidget {
  final VoidCallback onSelected;

  const _BrowseAreaChips({required this.onSelected});

  @override
  Widget build(BuildContext context) {
    const areas = ['Bole', 'Sarbet', 'Ayat', 'CMC', 'Piassa', 'Kazanchis'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Browse by area',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final area in areas)
              ActionChip(
                label: Text(area),
                onPressed: onSelected,
                backgroundColor: context.colors.surface,
                side: BorderSide(color: context.colors.line),
                labelStyle: Theme.of(context).textTheme.labelLarge,
                shape: const StadiumBorder(),
              ),
          ],
        ),
      ],
    );
  }
}

class _FeaturedPropertyCard extends StatelessWidget {
  final PropertyListing listing;
  final VoidCallback onViewDetails;

  const _FeaturedPropertyCard({
    required this.listing,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      height: 340,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: context.colors.primary.withValues(alpha: .5)),
        gradient: const LinearGradient(
          colors: [Color(0xFF1D7255), Color(0xFF0E261D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: context.colors.primary.withValues(alpha: .10),
            blurRadius: 34,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (listing.imageUrl.isNotEmpty)
            Image.network(
              listing.imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x22101F18),
                  Color(0xDD06110D),
                ],
              ),
            ),
          ),
          Positioned(
            top: 20,
            left: 20,
            child: _HomePill(
              icon: Icons.auto_awesome,
              label: 'Featured',
              color: context.colors.primary,
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 20,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: context.colors.surface.withValues(alpha: .88),
                    border: Border.all(color: context.colors.glassBorder),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked = constraints.maxWidth < 620;
                      final details = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${l10n.homePriceEtb(NumberFormat.decimalPattern().format(listing.priceEtb))}${listing.purpose == ListingPurpose.rent ? ' / month' : ''}',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(color: context.colors.primary),
                          ),
                          const SizedBox(height: 3),
                          Text(listing.title,
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(
                            '${listing.locationLabel} · ${listing.bedrooms} bd · ${listing.bathrooms} ba · ${listing.areaSquareMeters} m²',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      );
                      final actions = Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: onViewDetails,
                            child: const Text('View details'),
                          ),
                          FilledButton(
                            onPressed: onViewDetails,
                            child: const Text('Book a viewing'),
                          ),
                        ],
                      );
                      if (stacked) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            details,
                            const SizedBox(height: 12),
                            actions,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: details),
                          const SizedBox(width: 12),
                          actions,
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
}

class _HomePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _HomePill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface.withValues(alpha: .88),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: context.colors.glassBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(label, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
      ),
    );
  }
}

class _BecomeSellerBanner extends StatelessWidget {
  final VoidCallback onPressed;

  const _BecomeSellerBanner({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(color: context.colors.line),
        gradient: LinearGradient(
          colors: [
            context.colors.surface,
            context.colors.primaryPale.withValues(alpha: .8),
          ],
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 12,
        spacing: 18,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Own a property?',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Enable seller mode and list it in minutes. You keep your renter features.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.storefront_outlined),
            label: const Text('Become a seller'),
          ),
        ],
      ),
    );
  }
}

class _HomeSkeletonGrid extends StatelessWidget {
  final String title;

  const _HomeSkeletonGrid({required this.title});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1120
            ? 4
            : constraints.maxWidth >= 980
                ? 3
                : constraints.maxWidth >= 700
                    ? 2
                    : 1;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: columns * 2,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 20,
                mainAxisSpacing: 20,
                mainAxisExtent: 360,
              ),
              itemBuilder: (context, index) => const _PropertyCardSkeleton(),
            ),
          ],
        );
      },
    );
  }
}

class _HomeEmptyState extends StatelessWidget {
  final String title;
  final String subtitle;

  const _HomeEmptyState({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.home_work_outlined,
                size: 40, color: context.colors.inkSoft),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _PropertyCardSkeleton extends StatelessWidget {
  const _PropertyCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.colors.surface2,
              borderRadius: BorderRadius.circular(AppRadius.m),
            ),
          ),
        ),
        const SizedBox(height: 12),
        FractionallySizedBox(
          widthFactor: 0.62,
          child: Container(
            height: 20,
            decoration: BoxDecoration(
              color: context.colors.surface2,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
        const SizedBox(height: 9),
        FractionallySizedBox(
          widthFactor: 0.88,
          child: Container(
            height: 16,
            decoration: BoxDecoration(
              color: context.colors.surface2,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
      ],
    );
  }
}

class _GlassHomeHeader extends StatelessWidget {
  final double scrollFade;

  const _GlassHomeHeader({required this.scrollFade});

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: context.colors.glassBlur,
          sigmaY: context.colors.glassBlur,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.glassBg,
            border:
                Border(bottom: BorderSide(color: context.colors.glassBorder)),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _wideContentMaxWidth),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
                child: _TopBar(scrollFade: scrollFade),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  final double scrollFade;

  const _TopBar({required this.scrollFade});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selectedLocation =
        ref.watch(locationControllerProvider).selectedLocation;
    final locationLabel = selectedLocation == null
        ? l10n.homeLocationLabel
        : '${selectedLocation.subcity}, ${selectedLocation.city}';

    return GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      radius: AppRadius.l,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: l10n.homeLocationLabel,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.s),
                onTap: () => context.push(AppRoutePaths.location),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(Icons.location_on_outlined,
                          color: context.colors.primary, size: 21),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          locationLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      Icon(Icons.expand_more,
                          color: context.colors.inkSoft, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _AnimatedHeaderIconButton(
            tooltip: l10n.homeNotificationTooltip,
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              builder: (context) => const _NotificationsSheet(),
            ),
            icon: const Icon(Icons.notifications_outlined),
          ),
        ],
      ),
    );
  }
}

class _AnimatedHeaderIconButton extends StatefulWidget {
  final String tooltip;
  final Widget icon;
  final VoidCallback onPressed;

  const _AnimatedHeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  State<_AnimatedHeaderIconButton> createState() =>
      _AnimatedHeaderIconButtonState();
}

class _AnimatedHeaderIconButtonState extends State<_AnimatedHeaderIconButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? 0.88 : 1,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        child: IconButton(
          tooltip: widget.tooltip,
          onPressed: widget.onPressed,
          style: IconButton.styleFrom(
            foregroundColor: context.colors.primary,
            overlayColor: context.colors.primaryPale,
            fixedSize: const Size(44, 44),
            minimumSize: const Size(44, 44),
          ),
          icon: widget.icon,
        ),
      ),
    );
  }
}

class _SearchButton extends StatelessWidget {
  final String label;
  final String filtersLabel;
  final VoidCallback onTap;

  const _SearchButton({
    required this.label,
    required this.filtersLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.m),
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.m),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: context.colors.glassBlur,
            sigmaY: context.colors.glassBlur,
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: context.colors.glassBg,
              border: Border.all(color: context.colors.glassBorder),
              borderRadius: BorderRadius.circular(AppRadius.m),
            ),
            child: Row(
              children: [
                Icon(Icons.search, color: context.colors.inkSoft, size: 21),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: context.colors.inkSoft,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                Icon(Icons.tune, color: context.colors.primary, size: 20),
                const SizedBox(width: 5),
                Text(
                  filtersLabel,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: context.colors.primary,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchTab extends StatefulWidget {
  final List<PropertyListing> listings;
  final Set<String> favoriteIds;
  final ValueChanged<PropertyListing> onFavoriteToggle;

  const _SearchTab({
    required this.listings,
    required this.favoriteIds,
    required this.onFavoriteToggle,
  });

  @override
  State<_SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<_SearchTab> {
  final _queryController = TextEditingController();
  final _minPriceController = TextEditingController();
  final _maxPriceController = TextEditingController();
  ListingPurpose? _purpose;
  PropertyType? _type;
  EthiopiaRegionOption? _region;
  EthiopiaCityOption? _city;
  String? _woreda;
  int? _minBedrooms;
  _PricePreset? _pricePreset;
  bool _filtersExpanded = false;

  @override
  void dispose() {
    _queryController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = _queryController.text.trim();
    final parsedQuery = _ParsedSearchQuery.from(query);
    final minPrice =
        int.tryParse(_minPriceController.text.replaceAll(',', '').trim());
    final maxPrice =
        int.tryParse(_maxPriceController.text.replaceAll(',', '').trim());
    final results = widget.listings.where((listing) {
      final matchesQuery = parsedQuery.matches(listing);
      final matchesPurpose = _purpose == null || listing.purpose == _purpose;
      final matchesType = _type == null || listing.type == _type;
      final matchesRegion = _region == null || listing.region == _region!.name;
      final matchesCity = _city == null || listing.city == _city!.name;
      final matchesWoreda = _woreda == null || listing.woreda == _woreda;
      final matchesBedrooms =
          _minBedrooms == null || listing.bedrooms >= _minBedrooms!;
      final matchesMinPrice = minPrice == null || listing.priceEtb >= minPrice;
      final matchesMaxPrice = maxPrice == null || listing.priceEtb <= maxPrice;
      return matchesQuery &&
          matchesPurpose &&
          matchesType &&
          matchesRegion &&
          matchesCity &&
          matchesWoreda &&
          matchesBedrooms &&
          matchesMinPrice &&
          matchesMaxPrice;
    }).toList();

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _wideContentMaxWidth),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.navSearch,
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _queryController,
                      autofocus: true,
                      maxLength: 120,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        counterText: '',
                        prefixIcon: const Icon(Icons.search),
                        hintText:
                            '${l10n.homeSearchHint} or #bole #rent #villa',
                        suffixIcon: query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: context.tx('Clear'),
                                onPressed: () {
                                  _queryController.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: () => setState(
                            () => _filtersExpanded = !_filtersExpanded),
                        icon: Icon(_filtersExpanded
                            ? Icons.tune
                            : Icons.tune_outlined),
                        label: Text(
                          _activeFilterCount == 0
                              ? context.tx('Filters')
                              : '${context.tx('Filters')} ($_activeFilterCount)',
                        ),
                      ),
                    ),
                    if (_filtersExpanded) ...[
                      const SizedBox(height: 12),
                      _GlassPanel(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _FilterSectionTitle(label: context.tx('Location')),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<EthiopiaRegionOption>(
                              initialValue: _region,
                              decoration: InputDecoration(
                                labelText: context.tx('Region'),
                                prefixIcon: const Icon(Icons.map_outlined),
                              ),
                              items: [
                                DropdownMenuItem<EthiopiaRegionOption>(
                                  value: null,
                                  child: Text(context.tx('All Ethiopia')),
                                ),
                                for (final region in ethiopiaRegions)
                                  DropdownMenuItem(
                                    value: region,
                                    child: Text(region.name,
                                        overflow: TextOverflow.ellipsis),
                                  ),
                              ],
                              onChanged: (region) => setState(() {
                                _region = region;
                                _city = null;
                                _woreda = null;
                              }),
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<EthiopiaCityOption>(
                              initialValue: _city,
                              decoration: InputDecoration(
                                labelText: context.tx('City / zone'),
                                prefixIcon:
                                    const Icon(Icons.location_city_outlined),
                              ),
                              items: [
                                DropdownMenuItem<EthiopiaCityOption>(
                                  value: null,
                                  child: Text(context.tx('All cities')),
                                ),
                                for (final city in (_region?.cities ??
                                    const <EthiopiaCityOption>[]))
                                  DropdownMenuItem(
                                    value: city,
                                    child: Text(city.name,
                                        overflow: TextOverflow.ellipsis),
                                  ),
                              ],
                              onChanged: _region == null
                                  ? null
                                  : (city) => setState(() {
                                        _city = city;
                                        _woreda = null;
                                      }),
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              initialValue: _woreda,
                              decoration: InputDecoration(
                                labelText: context.tx('Woreda'),
                                prefixIcon: const Icon(Icons.place_outlined),
                              ),
                              items: [
                                DropdownMenuItem<String>(
                                  value: null,
                                  child: Text(context.tx('All woredas')),
                                ),
                                for (final woreda
                                    in (_city?.woredas ?? const <String>[]))
                                  DropdownMenuItem(
                                    value: woreda,
                                    child: Text(woreda,
                                        overflow: TextOverflow.ellipsis),
                                  ),
                              ],
                              onChanged: _city == null
                                  ? null
                                  : (woreda) =>
                                      setState(() => _woreda = woreda),
                            ),
                            const SizedBox(height: 14),
                            _FilterSectionTitle(label: context.tx('Price')),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final preset in _PricePreset.values)
                                  _FilterChip(
                                    label: preset.label,
                                    selected: _pricePreset == preset,
                                    onSelected: () => setState(() {
                                      if (_pricePreset == preset) {
                                        _pricePreset = null;
                                        _minPriceController.clear();
                                        _maxPriceController.clear();
                                      } else {
                                        _pricePreset = preset;
                                        _minPriceController.text =
                                            preset.min?.toString() ?? '';
                                        _maxPriceController.text =
                                            preset.max?.toString() ?? '';
                                      }
                                    }),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final fieldWidth = constraints.maxWidth >= 620
                                    ? (constraints.maxWidth - 10) / 2
                                    : constraints.maxWidth;
                                return Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: [
                                    SizedBox(
                                      width: fieldWidth,
                                      child: TextField(
                                        controller: _minPriceController,
                                        keyboardType: TextInputType.number,
                                        onChanged: (_) =>
                                            setState(() => _pricePreset = null),
                                        decoration: InputDecoration(
                                          labelText: context.tx('Min ETB'),
                                          prefixIcon:
                                              const Icon(Icons.attach_money),
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: fieldWidth,
                                      child: TextField(
                                        controller: _maxPriceController,
                                        keyboardType: TextInputType.number,
                                        onChanged: (_) =>
                                            setState(() => _pricePreset = null),
                                        decoration: InputDecoration(
                                          labelText: context.tx('Max ETB'),
                                          prefixIcon: const Icon(
                                              Icons.money_off_csred_outlined),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 14),
                            _FilterSectionTitle(label: context.tx('Property')),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _FilterChip(
                                  label: context.tx('Rent'),
                                  selected: _purpose == ListingPurpose.rent,
                                  onSelected: () => setState(() {
                                    _purpose = _purpose == ListingPurpose.rent
                                        ? null
                                        : ListingPurpose.rent;
                                  }),
                                ),
                                _FilterChip(
                                  label: context.tx('Sale'),
                                  selected: _purpose == ListingPurpose.sale,
                                  onSelected: () => setState(() {
                                    _purpose = _purpose == ListingPurpose.sale
                                        ? null
                                        : ListingPurpose.sale;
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
                                for (final bedrooms in [1, 2, 3, 4, 5])
                                  _FilterChip(
                                    label: bedrooms == 5
                                        ? '5+ beds'
                                        : '$bedrooms+ beds',
                                    selected: _minBedrooms == bedrooms,
                                    onSelected: () => setState(() {
                                      _minBedrooms = _minBedrooms == bedrooms
                                          ? null
                                          : bedrooms;
                                    }),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: _clearFilters,
                                icon: const Icon(Icons.restart_alt),
                                label: Text(context.tx('Clear filters')),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Text(
                      '${results.length} result${results.length == 1 ? '' : 's'}',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (results.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: _HomeEmptyState(
                  title: AppLocalizations.of(context).homeNoListings,
                  subtitle: AppLocalizations.of(context).homeNoListingsSubtitle,
                ),
              ),
            ),
          )
        else
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: _wideContentMaxWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 1120
                          ? 4
                          : constraints.maxWidth >= 900
                              ? 3
                              : constraints.maxWidth >= 620
                                  ? 2
                                  : 1;
                      if (columns == 1) {
                        return Column(
                          children: [
                            for (final listing in results)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: PropertyCard(
                                  listing: listing,
                                  fillWidth: true,
                                  isFavorite:
                                      widget.favoriteIds.contains(listing.id),
                                  onTap: () => context.push(
                                      AppRoutePaths.propertyDetail(listing.id)),
                                  onFavoriteTap: () =>
                                      widget.onFavoriteToggle(listing),
                                ),
                              ),
                          ],
                        );
                      }
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: results.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 20,
                          crossAxisSpacing: 20,
                          mainAxisExtent: 360,
                        ),
                        itemBuilder: (context, index) => PropertyCard(
                          listing: results[index],
                          fillWidth: true,
                          isFavorite:
                              widget.favoriteIds.contains(results[index].id),
                          onTap: () => context.push(
                              AppRoutePaths.propertyDetail(results[index].id)),
                          onFavoriteTap: () =>
                              widget.onFavoriteToggle(results[index]),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _clearFilters() {
    setState(() {
      _queryController.clear();
      _minPriceController.clear();
      _maxPriceController.clear();
      _purpose = null;
      _type = null;
      _region = null;
      _city = null;
      _woreda = null;
      _minBedrooms = null;
      _pricePreset = null;
    });
  }

  int get _activeFilterCount {
    var count = 0;
    if (_purpose != null) count++;
    if (_type != null) count++;
    if (_region != null) count++;
    if (_city != null) count++;
    if (_woreda != null) count++;
    if (_minBedrooms != null) count++;
    if (_pricePreset != null ||
        _minPriceController.text.trim().isNotEmpty ||
        _maxPriceController.text.trim().isNotEmpty) {
      count++;
    }
    return count;
  }
}

class _ParsedSearchQuery {
  final List<String> textTerms;
  final List<String> hashtags;

  const _ParsedSearchQuery({
    required this.textTerms,
    required this.hashtags,
  });

  factory _ParsedSearchQuery.from(String rawQuery) {
    final normalized = _normalize(rawQuery);
    if (normalized.isEmpty) {
      return const _ParsedSearchQuery(textTerms: [], hashtags: []);
    }

    final textTerms = <String>[];
    final hashtags = <String>[];
    for (final token in normalized.split(RegExp(r'\s+'))) {
      if (token.isEmpty) continue;
      if (token.startsWith('#') && token.length > 1) {
        hashtags.add(token.substring(1));
      } else {
        textTerms.add(token);
      }
    }

    return _ParsedSearchQuery(textTerms: textTerms, hashtags: hashtags);
  }

  bool matches(PropertyListing listing) {
    if (textTerms.isEmpty && hashtags.isEmpty) return true;

    final searchable = _listingSearchText(listing);
    final tags = _listingTags(listing);

    final textMatches = textTerms.every(searchable.contains);
    final hashtagMatches = hashtags.every((hashtag) {
      final clean = hashtag.replaceAll(RegExp(r'[^a-z0-9]+'), '');
      return tags.any((tag) => tag == clean || tag.contains(clean));
    });

    return textMatches && hashtagMatches;
  }

  static String _listingSearchText(PropertyListing listing) {
    return _normalize([
      listing.title,
      listing.descriptionEn,
      listing.descriptionAm,
      listing.sellerName,
      listing.locationLabel,
      listing.region,
      listing.city,
      listing.woreda,
      listing.type.label,
      listing.purpose.label,
      listing.priceEtb.toString(),
    ].join(' '));
  }

  static Set<String> _listingTags(PropertyListing listing) {
    return {
      _tag(listing.purpose.label),
      _tag(listing.type.label),
      _tag(listing.region),
      _tag(listing.city),
      _tag(listing.woreda),
      _tag(listing.sellerName),
      if (listing.bedrooms > 0) '${listing.bedrooms}bed',
      if (listing.bathrooms > 0) '${listing.bathrooms}bath',
      if (listing.isVerified) 'verified',
      if (listing.purpose == ListingPurpose.rent) 'rental',
      if (listing.type == PropertyType.apartment) 'apartment',
      if (listing.type == PropertyType.villa) 'villa',
      if (listing.type == PropertyType.office) 'office',
      if (listing.type == PropertyType.land) 'land',
    }.where((tag) => tag.isNotEmpty).toSet();
  }

  static String _tag(String value) => _normalize(value).replaceAll(' ', '');

  static String _normalize(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9#]+'), ' ').trim();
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
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _CategoryRail({
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isSelected = index == selectedIndex;
          return InkWell(
            borderRadius: BorderRadius.circular(99),
            onTap: () => onSelected(index),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: isSelected
                    ? context.colors.primary
                    : context.colors.surface2,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color:
                      isSelected ? context.colors.primary : context.colors.line,
                  width: 1.5,
                ),
              ),
              child: Text(
                labels[index],
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: isSelected
                          ? context.colors.onPrimary
                          : context.colors.ink,
                      fontWeight: FontWeight.w700,
                    ),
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
  final Set<String> favoriteIds;
  final ValueChanged<PropertyListing> onFavoriteToggle;
  final VoidCallback onSeeAll;

  const _HorizontalSection({
    required this.title,
    required this.listings,
    required this.favoriteIds,
    required this.onFavoriteToggle,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        children: [
          _SectionHeader(
              title: title, actionLabel: l10n.homeSeeAll, onAction: onSeeAll),
          const SizedBox(height: 12),
          SizedBox(
            height: 356,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: listings.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) => PropertyCard(
                listing: listings[index],
                isFavorite: favoriteIds.contains(listings[index].id),
                onTap: () => context
                    .push(AppRoutePaths.propertyDetail(listings[index].id)),
                onFavoriteTap: () => onFavoriteToggle(listings[index]),
              ),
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
  final Set<String> favoriteIds;
  final ValueChanged<PropertyListing> onFavoriteToggle;
  final VoidCallback onSeeAll;

  const _VerticalSection({
    required this.title,
    required this.listings,
    required this.favoriteIds,
    required this.onFavoriteToggle,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          _SectionHeader(
              title: title, actionLabel: l10n.homeSeeAll, onAction: onSeeAll),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 1120
                  ? 4
                  : constraints.maxWidth >= 980
                      ? 3
                      : constraints.maxWidth >= 700
                          ? 2
                          : 1;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: listings.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 20,
                  crossAxisSpacing: 20,
                  mainAxisExtent: 360,
                ),
                itemBuilder: (context, index) {
                  final listing = listings[index];
                  return PropertyCard(
                    listing: listing,
                    fillWidth: true,
                    isFavorite: favoriteIds.contains(listing.id),
                    onTap: () =>
                        context.push(AppRoutePaths.propertyDetail(listing.id)),
                    onFavoriteTap: () => onFavoriteToggle(listing),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontSize: 18)),
        TextButton(
          onPressed: onAction,
          style: ButtonStyle(
            foregroundColor: WidgetStatePropertyAll(context.colors.primary),
            textStyle: WidgetStateProperty.resolveWith((states) {
              return TextStyle(
                fontWeight: FontWeight.w600,
                decoration: states.contains(WidgetState.hovered)
                    ? TextDecoration.underline
                    : TextDecoration.none,
              );
            }),
          ),
          child: Text(
            actionLabel,
          ),
        ),
      ],
    );
  }
}

class _FavoritesTab extends StatelessWidget {
  final List<PropertyListing> listings;
  final Set<String> favoriteIds;
  final ValueChanged<PropertyListing> onFavoriteToggle;
  final VoidCallback onExplore;

  const _FavoritesTab({
    required this.listings,
    required this.favoriteIds,
    required this.onFavoriteToggle,
    required this.onExplore,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final favorites =
        listings.where((listing) => favoriteIds.contains(listing.id)).toList();

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.navFavorites,
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 6),
                Text(
                  l10n.favoritesSavedSession,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
        if (favorites.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border,
                      size: 42, color: context.colors.inkFaint),
                  const SizedBox(height: 12),
                  Text(l10n.favoritesEmptyTitle,
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    l10n.favoritesEmptySubtitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: onExplore,
                    icon: const Icon(Icons.search),
                    label: Text(l10n.favoritesExplore),
                  ),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            sliver: SliverList.separated(
              itemCount: favorites.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final listing = favorites[index];
                return PropertyCard(
                  listing: listing,
                  wide: true,
                  isFavorite: true,
                  onTap: () =>
                      context.push(AppRoutePaths.propertyDetail(listing.id)),
                  onFavoriteTap: () => onFavoriteToggle(listing),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _OwnerPostsCard extends StatelessWidget {
  final List<PropertyListing> listings;
  final VoidCallback onPostProperty;

  const _OwnerPostsCard({
    required this.listings,
    required this.onPostProperty,
  });

  @override
  Widget build(BuildContext context) {
    return _SettingsCard(
      title: context.tx('My posts'),
      icon: Icons.home_work_outlined,
      children: [
        if (listings.isEmpty) ...[
          Text(
            context.tx('You have not posted any properties yet.'),
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: context.colors.inkSoft),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: onPostProperty,
              icon: const Icon(Icons.add_home_work_outlined),
              label: Text(context.tx('Post property')),
            ),
          ),
        ] else ...[
          Text(
            '${listings.length} ${context.tx('post(s) under your account')}',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: context.colors.inkSoft),
          ),
          const SizedBox(height: 12),
          ...listings.take(6).map(
                (listing) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: context.colors.bg,
                    borderRadius: BorderRadius.circular(AppRadius.s),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.s)),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          listing.imageUrl,
                          width: 54,
                          height: 54,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 54,
                            height: 54,
                            color: context.colors.primaryPale,
                            child: Icon(Icons.home_outlined,
                                color: context.colors.primary),
                          ),
                        ),
                      ),
                      title: Text(listing.title,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(listing.locationLabel,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context
                          .push(AppRoutePaths.propertyDetail(listing.id)),
                    ),
                  ),
                ),
              ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: onPostProperty,
              icon: const Icon(Icons.add_home_work_outlined),
              label: Text(context.tx('Post another')),
            ),
          ),
        ],
      ],
    );
  }
}

class _GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _GlassPanel({
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.m),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            color:
                context.colors.surface.withValues(alpha: isDark ? 0.62 : 0.78),
            border:
                Border.all(color: context.colors.line.withValues(alpha: 0.8)),
            borderRadius: BorderRadius.circular(AppRadius.m),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _ChatTab extends ConsumerStatefulWidget {
  final String? initialConversationId;
  final bool sellerInquiriesOnly;
  final ValueChanged<bool> onThreadChanged;

  const _ChatTab({
    required this.initialConversationId,
    required this.sellerInquiriesOnly,
    required this.onThreadChanged,
  });

  @override
  ConsumerState<_ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends ConsumerState<_ChatTab> {
  String? _selectedConversationId;
  final _messageController = TextEditingController();
  final _imagePicker = ImagePicker();
  bool _isSending = false;
  bool _showQuickActions = false;

  @override
  void initState() {
    super.initState();
    _selectedConversationId = widget.initialConversationId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onThreadChanged(_selectedConversationId != null);
    });
  }

  @override
  void didUpdateWidget(covariant _ChatTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialConversationId != widget.initialConversationId &&
        widget.initialConversationId != null) {
      setState(() => _selectedConversationId = widget.initialConversationId);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onThreadChanged(true);
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final conversationsState = ref.watch(chatConversationsProvider);
    final selectedConversationId = _selectedConversationId;

    if (selectedConversationId == null) {
      return CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                        widget.sellerInquiriesOnly
                            ? l10n.navInquiries
                            : l10n.chatTitle,
                        style: Theme.of(context).textTheme.headlineSmall),
                  ),
                  IconButton.filledTonal(
                    tooltip: l10n.chatNewTooltip,
                    onPressed: () => _showMessage(context, l10n.chatNewMessage),
                    icon: const Icon(Icons.add_comment_outlined),
                  ),
                ],
              ),
            ),
          ),
          conversationsState.when(
            loading: () => const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => SliverFillRemaining(
              hasScrollBody: false,
              child: _ChatEmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'Chat is not connected yet',
                message:
                    'Run the chat Supabase migration, then reopen this page.',
                action: OutlinedButton.icon(
                  onPressed: () => ref.invalidate(chatConversationsProvider),
                  icon: const Icon(Icons.refresh),
                  label: Text(context.tx('Retry')),
                ),
              ),
            ),
            data: (conversations) {
              final visibleConversations = widget.sellerInquiriesOnly
                  ? conversations
                      .where((conversation) => conversation.isInquiry)
                      .toList()
                  : conversations;
              if (visibleConversations.isEmpty) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: _ChatEmptyState(
                    icon: Icons.forum_outlined,
                    title: widget.sellerInquiriesOnly
                        ? l10n.navInquiries
                        : 'No conversations yet',
                    message: widget.sellerInquiriesOnly
                        ? context.tx('No inquiries yet.')
                        : l10n.chatNewMessage,
                  ),
                );
              }
              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 128),
                sliver: SliverList.separated(
                  itemCount: visibleConversations.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    return _ConversationTile(
                      conversation: visibleConversations[index],
                      onTap: () {
                        setState(() => _selectedConversationId =
                            visibleConversations[index].id);
                        widget.onThreadChanged(true);
                      },
                    );
                  },
                ),
              );
            },
          ),
        ],
      );
    }

    return conversationsState.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _ChatEmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Chat is not connected yet',
        message: 'Run the chat Supabase migration, then reopen this page.',
        action: OutlinedButton.icon(
          onPressed: () => ref.invalidate(chatConversationsProvider),
          icon: const Icon(Icons.refresh),
          label: Text(context.tx('Retry')),
        ),
      ),
      data: (conversations) {
        final visibleConversations = widget.sellerInquiriesOnly
            ? conversations
                .where((conversation) => conversation.isInquiry)
                .toList()
            : conversations;
        ChatConversation? selected;
        for (final conversation in visibleConversations) {
          if (conversation.id == selectedConversationId) {
            selected = conversation;
            break;
          }
        }
        if (selected == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() => _selectedConversationId = null);
              widget.onThreadChanged(false);
            }
          });
          return const SizedBox.shrink();
        }
        final selectedConversation = selected;
        final selectedId = selectedConversation.id;
        final messagesState = ref.watch(chatMessagesProvider(selectedId));

        return Column(
          children: [
            _ChatThreadHeader(
              conversation: selectedConversation,
              onBack: () {
                setState(() => _selectedConversationId = null);
                widget.onThreadChanged(false);
              },
              onCall: () => _callParticipant(selectedConversation),
              onViewProperty: () =>
                  _viewConversationProperty(selectedConversation),
              onCopyPhone: () => _copyParticipantPhone(selectedConversation),
              onReport: () => _showMessage(context,
                  'Report received. We will review this conversation.'),
            ),
            Expanded(
              child: messagesState.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _ChatEmptyState(
                  icon: Icons.sync_problem_outlined,
                  title: 'Could not load messages',
                  message: 'Please check your connection and try again.',
                  action: OutlinedButton.icon(
                    onPressed: () =>
                        ref.invalidate(chatMessagesProvider(selectedId)),
                    icon: const Icon(Icons.refresh),
                    label: Text(context.tx('Retry')),
                  ),
                ),
                data: (messages) {
                  if (messages.isEmpty) {
                    return const _ChatEmptyState(
                      icon: Icons.mark_unread_chat_alt_outlined,
                      title: 'Start the conversation',
                      message: 'Send your first message about this property.',
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      return _MessageBubble(message: messages[index]);
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: _showQuickActions
                      ? Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ActionChip(
                              avatar: const Icon(Icons.close, size: 16),
                              label: Text(context.tx('Close')),
                              onPressed: () =>
                                  setState(() => _showQuickActions = false),
                            ),
                            ActionChip(
                              avatar: const Icon(Icons.calendar_month_outlined,
                                  size: 16),
                              label: Text(context.tx('Schedule visit')),
                              onPressed: () =>
                                  _quickSend('Can we schedule a visit?'),
                            ),
                            ActionChip(
                              avatar:
                                  const Icon(Icons.payments_outlined, size: 16),
                              label: Text(context.tx('Ask price')),
                              onPressed: () =>
                                  _quickSend('Is the price negotiable?'),
                            ),
                            ActionChip(
                              avatar:
                                  const Icon(Icons.photo_outlined, size: 16),
                              label: Text(context.tx('Photo')),
                              onPressed: _pickAndSendPhoto,
                            ),
                          ],
                        )
                      : ActionChip(
                          avatar: const Icon(Icons.add, size: 16),
                          label: Text(context.tx('Actions')),
                          onPressed: () =>
                              setState(() => _showQuickActions = true),
                        ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: context.tx('Attach'),
                      onPressed: _pickAndSendPhoto,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        minLines: 1,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: l10n.chatInputHint,
                          prefixIcon: const Icon(Icons.message_outlined),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: l10n.chatSendTooltip,
                      onPressed: _isSending ? null : _sendMessage,
                      style: IconButton.styleFrom(
                        backgroundColor: context.colors.primary,
                        foregroundColor:
                            Theme.of(context).colorScheme.onPrimary,
                        disabledBackgroundColor:
                            context.colors.primary.withValues(alpha: 0.35),
                        disabledForegroundColor: Theme.of(context)
                            .colorScheme
                            .onPrimary
                            .withValues(alpha: 0.55),
                      ),
                      icon: _isSending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _sendMessage() async {
    final selectedConversationId = _selectedConversationId;
    if (selectedConversationId == null || _isSending) return;
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    setState(() => _isSending = true);
    try {
      await ref.read(chatRepositoryProvider).sendMessage(
            conversationId: selectedConversationId,
            text: message,
          );
      _messageController.clear();
      ref.invalidate(chatConversationsProvider);
      ref.invalidate(chatMessagesProvider(selectedConversationId));
    } catch (_) {
      if (mounted) {
        _showMessage(context, 'Could not send the message. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _pickAndSendPhoto() async {
    final selectedConversationId = _selectedConversationId;
    if (selectedConversationId == null || _isSending) return;

    final image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1800,
    );
    if (image == null) return;

    final size = await image.length();
    const maxBytes = 15 * 1024 * 1024;
    if (size > maxBytes) {
      if (mounted) _showMessage(context, 'Choose a photo smaller than 15 MB.');
      return;
    }

    setState(() => _isSending = true);
    try {
      final bytes = await image.readAsBytes();
      await ref.read(chatRepositoryProvider).sendAttachment(
            conversationId: selectedConversationId,
            fileName: image.name,
            fileSize: size,
            bytes: bytes,
          );
      ref.invalidate(chatConversationsProvider);
      ref.invalidate(chatMessagesProvider(selectedConversationId));
    } catch (_) {
      if (mounted) {
        _showMessage(context, 'Could not attach the photo. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _callParticipant(ChatConversation conversation) async {
    final phone = conversation.phoneNumber;
    if (phone == null || phone.trim().isEmpty) {
      _showMessage(context, 'No phone number is available for this contact.');
      return;
    }

    _showMessage(context, phone);
    final uri = Uri(scheme: 'tel', path: phone);
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      _showMessage(context, 'Could not open the phone dialer.');
    }
  }

  void _copyParticipantPhone(ChatConversation conversation) {
    final phone = conversation.phoneNumber;
    if (phone == null || phone.trim().isEmpty) {
      _showMessage(context, 'No phone number is available for this contact.');
      return;
    }
    Clipboard.setData(ClipboardData(text: phone));
    _showMessage(context, 'Phone number copied: $phone');
  }

  void _viewConversationProperty(ChatConversation conversation) {
    final propertyId = conversation.propertyId;
    if (propertyId == null || propertyId.isEmpty) {
      _showMessage(
          context, 'This conversation is not linked to a property page.');
      return;
    }
    context.push(AppRoutePaths.propertyDetail(propertyId));
  }

  void _quickSend(String text) {
    _messageController.text = text;
    setState(() => _showQuickActions = false);
    _sendMessage();
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ChatEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const _ChatEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: context.colors.primary),
            const SizedBox(height: 14),
            Text(title,
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: context.colors.inkSoft),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final ChatConversation conversation;
  final VoidCallback onTap;

  const _ConversationTile({
    required this.conversation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(AppRadius.m),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.m),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              _ChatAvatar(conversation: conversation),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(conversation.participantName,
                              style: Theme.of(context).textTheme.titleMedium),
                        ),
                        Text(conversation.timeLabel,
                            style: Theme.of(context).textTheme.labelSmall),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      conversation.propertyTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        if (conversation.unreadCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: context.colors.accent,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '${conversation.unreadCount}',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: Colors.black,
                                    fontWeight: FontWeight.w900,
                                  ),
                            ),
                          ),
                      ],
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

class _ChatThreadHeader extends StatelessWidget {
  final ChatConversation conversation;
  final VoidCallback onBack;
  final VoidCallback onCall;
  final VoidCallback onViewProperty;
  final VoidCallback onCopyPhone;
  final VoidCallback onReport;

  const _ChatThreadHeader({
    required this.conversation,
    required this.onBack,
    required this.onCall,
    required this.onViewProperty,
    required this.onCopyPhone,
    required this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 12, 10),
          child: Row(
            children: [
              IconButton(onPressed: onBack, icon: const Icon(Icons.arrow_back)),
              _ChatAvatar(conversation: conversation),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(conversation.participantName,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      conversation.isOnline
                          ? 'Online'
                          : conversation.propertyTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: conversation.isOnline
                                ? context.colors.success
                                : context.colors.inkSoft,
                          ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: context.tx('Call'),
                onPressed: onCall,
                icon: const Icon(Icons.call_outlined),
              ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (value) {
                  if (value == 'property') {
                    onViewProperty();
                  } else if (value == 'copy_phone') {
                    onCopyPhone();
                  } else if (value == 'report') {
                    onReport();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'property',
                    child: Row(
                      children: [
                        const Icon(Icons.home_work_outlined, size: 18),
                        const SizedBox(width: 10),
                        Text(context.tx('View property')),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'copy_phone',
                    child: Row(
                      children: [
                        const Icon(Icons.copy, size: 18),
                        const SizedBox(width: 10),
                        Text(context.tx('Copy phone')),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'report',
                    child: Row(
                      children: [
                        const Icon(Icons.flag_outlined, size: 18),
                        const SizedBox(width: 10),
                        Text(context.tx('Report chat')),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatAvatar extends StatelessWidget {
  final ChatConversation conversation;

  const _ChatAvatar({required this.conversation});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: context.colors.primaryPale,
          foregroundColor: context.colors.primary,
          child: Text(
            conversation.participantName.isEmpty
                ? '?'
                : conversation.participantName.substring(0, 1),
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        if (conversation.isOnline)
          Positioned(
            right: 1,
            bottom: 1,
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: context.colors.success,
                shape: BoxShape.circle,
                border: Border.all(color: context.colors.surface, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isMine = message.isMine;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 304),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: isMine ? context.colors.primary : context.colors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppRadius.m),
            topRight: const Radius.circular(AppRadius.m),
            bottomLeft: Radius.circular(isMine ? AppRadius.m : 4),
            bottomRight: Radius.circular(isMine ? 4 : AppRadius.m),
          ),
          border: isMine ? null : Border.all(color: context.colors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.attachmentBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.s),
                child: Image.memory(
                  message.attachmentBytes!,
                  width: 220,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (message.attachmentName != null) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.image_outlined,
                    size: 16,
                    color: isMine
                        ? Theme.of(context).colorScheme.onPrimary
                        : context.colors.primary,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      message.attachmentName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: isMine
                                ? Theme.of(context).colorScheme.onPrimary
                                : context.colors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
            Text(
              message.text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isMine
                        ? Theme.of(context).colorScheme.onPrimary
                        : context.colors.ink,
                    fontWeight: isMine ? FontWeight.w600 : null,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              message.time,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: isMine
                        ? Theme.of(context)
                            .colorScheme
                            .onPrimary
                            .withValues(alpha: 0.68)
                        : context.colors.inkFaint,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTab extends ConsumerStatefulWidget {
  final List<PropertyListing> listings;
  final int savedHomesCount;
  final VoidCallback onOpenFavorites;
  final VoidCallback onSignOut;

  const _ProfileTab({
    required this.listings,
    required this.savedHomesCount,
    required this.onOpenFavorites,
    required this.onSignOut,
  });

  @override
  ConsumerState<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<_ProfileTab> {
  bool _isDeletingAccount = false;
  bool _isEditingProfile = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(locationControllerProvider.notifier).loadSavedLocation(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = ref.watch(appSettingsControllerProvider);
    final profileState = ref.watch(profileDetailsControllerProvider);
    final profile = profileState.details;
    final roleState = ref.watch(roleStateControllerProvider);
    final conversationsState = ref.watch(chatConversationsProvider);
    final currentUserId = ref.watch(authControllerProvider).valueOrNull?.id;
    final inquiryCount = conversationsState.valueOrNull
            ?.where((conversation) => conversation.isInquiry)
            .length
            .toString() ??
        '—';
    final locationState = ref.watch(locationControllerProvider);
    final locationController = ref.read(locationControllerProvider.notifier);
    final regionOptions =
        ref.watch(ethiopiaRegionOptionsProvider).valueOrNull ?? ethiopiaRegions;
    final selectedLocation = locationState.selectedLocation;
    final editableLocation = selectedLocation ?? ethiopiaLocationOptions.first;
    final locationError =
        locationFailureText(l10n, locationState.failureReason);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _wideContentMaxWidth),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final profileName = profile.fullName.isEmpty
                  ? l10n.profileDefaultName
                  : profile.fullName;
              final profileEmail = profile.email.isEmpty
                  ? l10n.profileCompleteDetails
                  : profile.email;
              final isOwnerProfile = roleState.activeRole == AppRole.seller &&
                  roleState.sellerEnabled;
              final ownerPosts = currentUserId == null
                  ? <PropertyListing>[]
                  : widget.listings
                      .where((listing) => listing.ownerId == currentUserId)
                      .toList();
              final ownerRole =
                  isOwnerProfile ? l10n.profileSeller : l10n.profileRenter;
              final ownerLocation = selectedLocation == null
                  ? l10n.locationPendingText
                  : '${selectedLocation.city}, ${selectedLocation.region}';
              final phoneText = profile.phoneNumber.isEmpty
                  ? l10n.profilePhoneHint
                  : profile.phoneNumber;

              final hasAvatar =
                  profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty;
              final publicProfile = GlassPanel(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                radius: AppRadius.m,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            CircleAvatar(
                              radius: 48,
                              backgroundColor: context.colors.primaryPale,
                              backgroundImage: hasAvatar
                                  ? NetworkImage(profile.avatarUrl!)
                                  : null,
                              child: hasAvatar
                                  ? null
                                  : Icon(Icons.person,
                                      size: 42, color: context.colors.primary),
                            ),
                            Positioned(
                              right: -4,
                              bottom: -4,
                              child: PopupMenuButton<String>(
                                enabled: !profileState.isSaving,
                                tooltip: l10n.profileChangePhotoTooltip,
                                onSelected: (action) {
                                  final controller = ref.read(
                                      profileDetailsControllerProvider
                                          .notifier);
                                  if (action == 'change') {
                                    controller.pickAndUploadPhoto();
                                  } else {
                                    controller.removeProfilePhoto();
                                  }
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: 'change',
                                    child: Text(l10n.profileChangePhotoTooltip),
                                  ),
                                  if (hasAvatar)
                                    PopupMenuItem(
                                      value: 'remove',
                                      child:
                                          Text(l10n.profileRemovePhotoTooltip),
                                    ),
                                ],
                                child: CircleAvatar(
                                  radius: 17,
                                  backgroundColor: context.colors.primary,
                                  foregroundColor: context.colors.onPrimary,
                                  child: profileState.isSaving
                                      ? const Padding(
                                          padding: EdgeInsets.all(9),
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      : const Icon(Icons.camera_alt_outlined,
                                          size: 17),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(profileName,
                                  style:
                                      Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 3),
                              Text(ownerRole,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(
                                          color: context.colors.primary)),
                              const SizedBox(height: 8),
                              _VerifiedContactBadge(
                                  label: context.tx('Verified contact')),
                              const SizedBox(height: 10),
                              const RoleSwitch(compact: true),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (profileState.errorMessage != null) ...[
                      const SizedBox(height: 12),
                      _InlineError(message: profileState.errorMessage!),
                    ],
                    const SizedBox(height: 16),
                    _ProfileInfoGrid(
                      items: [
                        _ProfileInfoItem(
                            l10n.profilePhoneNumberLabel, phoneText),
                        _ProfileInfoItem(l10n.commonEmail, profileEmail),
                        _ProfileInfoItem(
                            l10n.profileLocationTitle, ownerLocation),
                        if (isOwnerProfile) ...[
                          _ProfileInfoItem(
                            l10n.profileSavedHomesLabel,
                            widget.savedHomesCount.toString(),
                          ),
                          _ProfileInfoItem(
                            l10n.profileActiveListingsLabel,
                            ownerPosts.length.toString(),
                          ),
                          _ProfileInfoItem(
                            l10n.profileInquiriesLabel,
                            inquiryCount,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (!isOwnerProfile)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: widget.onOpenFavorites,
                          icon: const Icon(Icons.favorite_border),
                          label: Text(
                              l10n.profileSavedHomes(widget.savedHomesCount)),
                        ),
                      ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: profileState.isSaving
                          ? null
                          : () => setState(() => _isEditingProfile = true),
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(l10n.profileEditButton),
                    ),
                  ],
                ),
              );

              final settingsPanel = _SettingsCard(
                title: l10n.profilePreferencesTitle,
                icon: Icons.tune,
                children: [
                  _PreferenceMenuBar(
                    settings: settings,
                    l10n: l10n,
                    onThemeChanged: (mode) => ref
                        .read(appSettingsControllerProvider.notifier)
                        .setThemeMode(mode),
                    onLanguageChanged: (language) => ref
                        .read(appSettingsControllerProvider.notifier)
                        .setLanguage(language),
                  ),
                ],
              );

              final actionPanel = Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (isOwnerProfile) ...[
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: _SellerToolsCard(
                        isSeller: true,
                        l10n: l10n,
                        onPostProperty: () =>
                            context.push(AppRoutePaths.postProperty),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  OutlinedButton.icon(
                    onPressed: widget.onSignOut,
                    icon: const Icon(Icons.logout),
                    label: Text(l10n.profileSignOut),
                  ),
                ],
              );

              final dangerPanel = _SettingsCard(
                title: l10n.profileDangerZone,
                icon: Icons.warning_amber_outlined,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed:
                          _isDeletingAccount ? null : _confirmDeleteAccount,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.colors.danger,
                        side: BorderSide(color: context.colors.danger),
                      ),
                      icon: _isDeletingAccount
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.delete_forever_outlined),
                      label: Text(context.tx('Delete account')),
                    ),
                  ),
                ],
              );

              final editPanel = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SettingsCard(
                    title: l10n.profileDetailsTitle,
                    icon: Icons.badge_outlined,
                    children: [
                      ProfileDetailsForm(
                        title: l10n.profileDetailsTitle,
                        subtitle: l10n.profileDetailsSubtitle,
                        showHeader: false,
                        onSaved: () =>
                            setState(() => _isEditingProfile = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _SettingsCard(
                    title: l10n.profileLocationTitle,
                    icon: Icons.location_on_outlined,
                    children: [
                      _LocationSummary(location: selectedLocation),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          OutlinedButton.icon(
                            onPressed: locationState.isDetecting
                                ? null
                                : locationController.detectLocation,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: context.colors.ink,
                            ),
                            icon: const Icon(Icons.my_location),
                            label: Text(locationState.isDetecting
                                ? l10n.locationDetectingButton
                                : l10n.locationDetectButton),
                          ),
                          OutlinedButton.icon(
                            onPressed: locationController.chooseManualEntry,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 13),
                            ),
                            icon: const Icon(Icons.edit_location_alt_outlined),
                            label: Text(l10n.locationManualButton),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                context.push(AppRoutePaths.locationMap),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 13),
                            ),
                            icon: const Icon(Icons.map_outlined),
                            label: Text(context.tx('Pick on map')),
                          ),
                        ],
                      ),
                      if (locationState.isDetecting ||
                          locationState.isSaving ||
                          locationState.isLoadingSavedLocation) ...[
                        const SizedBox(height: 12),
                        LinearProgressIndicator(color: context.colors.accent),
                      ],
                      if (locationError != null) ...[
                        const SizedBox(height: 12),
                        _InlineError(message: locationError),
                      ],
                      if (locationState.isManualEntry) ...[
                        const SizedBox(height: 14),
                        ManualLocationPicker(
                          selected: editableLocation,
                          regionOptions: regionOptions,
                          onChanged: locationController.selectManualLocation,
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            onPressed: locationState.isSaving
                                ? null
                                : locationController.confirmLocation,
                            style: FilledButton.styleFrom(
                              backgroundColor: isDark
                                  ? context.colors.accent
                                  : context.colors.primary,
                              foregroundColor: context.colors.onPrimary,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 13),
                            ),
                            icon: const Icon(Icons.check_circle_outline),
                            label: Text(locationState.isSaving
                                ? l10n.profileSavingLocation
                                : l10n.profileSaveLocation),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (isOwnerProfile) ...[
                    const SizedBox(height: 10),
                    _OwnerPostsCard(
                      listings: ownerPosts,
                      onPostProperty: () =>
                          context.push(AppRoutePaths.postProperty),
                    ),
                  ],
                ],
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: _isEditingProfile ? editPanel : publicProfile,
                    ),
                  ),
                  if (_isEditingProfile)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () =>
                            setState(() => _isEditingProfile = false),
                        child: Text(context.tx('Cancel')),
                      ),
                    ),
                  const SizedBox(height: 12),
                  settingsPanel,
                  const SizedBox(height: 16),
                  actionPanel,
                  const SizedBox(height: 16),
                  dangerPanel,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDeleteAccount() async {
    final password = await showDialog<String>(
      context: context,
      builder: (context) => const _DeleteAccountDialog(),
    );
    if (password == null || password.isEmpty) return;

    setState(() => _isDeletingAccount = true);
    final error = await ref
        .read(authControllerProvider.notifier)
        .deleteAccount(password: password);
    if (!mounted) return;
    setState(() => _isDeletingAccount = false);
    if (error != null) {
      _showSnack(context, error);
    } else {
      _showSnack(context, 'Your account has been deleted.');
    }
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _confirmationController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _confirmationController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: Icon(Icons.warning_amber_rounded, color: context.colors.danger),
      title: Text(context.tx('Delete account permanently?')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.tx(
                'This permanently deletes your account. Type DELETE and enter your password to continue.'),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _confirmationController,
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context).profileDeleteTypeConfirm,
              prefixIcon: const Icon(Icons.warning_amber_outlined),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: context.tx('Password'),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(_obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
              ),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.tx('Cancel')),
        ),
        FilledButton.icon(
          onPressed: _confirmationController.text == 'DELETE' &&
                  _passwordController.text.trim().isNotEmpty
              ? _submit
              : null,
          style: FilledButton.styleFrom(
            backgroundColor: context.colors.danger,
            foregroundColor: Colors.white,
          ),
          icon: const Icon(Icons.delete_forever_outlined),
          label: Text(context.tx('Delete permanently')),
        ),
      ],
    );
  }

  void _submit() {
    final password = _passwordController.text.trim();
    if (password.isEmpty || _confirmationController.text != 'DELETE') return;
    Navigator.of(context).pop(password);
  }
}

class _VerifiedContactBadge extends StatelessWidget {
  final String label;

  const _VerifiedContactBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.successPale,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: context.colors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 15, color: context.colors.primary),
            const SizedBox(width: 5),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}

class _ProfileInfoItem {
  final String label;
  final String value;

  const _ProfileInfoItem(this.label, this.value);
}

class _ProfileInfoGrid extends StatelessWidget {
  final List<_ProfileInfoItem> items;

  const _ProfileInfoGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= 520;
        final itemWidth =
            twoColumns ? (constraints.maxWidth - 10) / 2 : constraints.maxWidth;

        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final item in items)
              SizedBox(
                width: itemWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.colors.surface2,
                    borderRadius: BorderRadius.circular(AppRadius.s),
                    border: Border.all(color: context.colors.line),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.label.toUpperCase(),
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: context.colors.inkSoft,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.value,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: context.colors.ink,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SettingsCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      radius: AppRadius.m,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: context.colors.primaryPale,
                  borderRadius: BorderRadius.circular(AppRadius.s),
                  border: Border.all(
                      color: context.colors.primary.withValues(alpha: 0.18)),
                ),
                child: Icon(icon, color: context.colors.primary, size: 18),
              ),
              const SizedBox(width: 10),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _PreferenceMenuBar extends StatelessWidget {
  final AppSettingsState settings;
  final AppLocalizations l10n;
  final ValueChanged<ThemeMode> onThemeChanged;
  final ValueChanged<AppLanguage> onLanguageChanged;

  const _PreferenceMenuBar({
    required this.settings,
    required this.l10n,
    required this.onThemeChanged,
    required this.onLanguageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _PreferencePopupButton<ThemeMode>(
            icon: Icons.palette_outlined,
            label: l10n.profileThemeLabel,
            valueLabel: _themeLabel(settings.themeMode),
            items: [
              _PreferenceMenuOption(
                  value: ThemeMode.system,
                  label: l10n.commonSystem,
                  icon: Icons.brightness_auto),
              _PreferenceMenuOption(
                  value: ThemeMode.light,
                  label: l10n.commonLight,
                  icon: Icons.light_mode_outlined),
              _PreferenceMenuOption(
                  value: ThemeMode.dark,
                  label: l10n.commonDark,
                  icon: Icons.dark_mode_outlined),
            ],
            onSelected: onThemeChanged,
          ),
          const SizedBox(width: 8),
          _PreferencePopupButton<AppLanguage>(
            icon: Icons.language,
            label: l10n.profileLanguageLabel,
            valueLabel: _languageLabel(settings.language),
            items: [
              _PreferenceMenuOption(
                  value: AppLanguage.system,
                  label: l10n.commonSystem,
                  icon: Icons.language),
              _PreferenceMenuOption(
                  value: AppLanguage.english,
                  label: l10n.commonEnglish,
                  icon: Icons.translate),
              _PreferenceMenuOption(
                  value: AppLanguage.amharic,
                  label: l10n.commonAmharic,
                  icon: Icons.translate),
            ],
            onSelected: onLanguageChanged,
          ),
        ],
      ),
    );
  }

  String _themeLabel(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => l10n.commonSystem,
      ThemeMode.light => l10n.commonLight,
      ThemeMode.dark => l10n.commonDark,
    };
  }

  String _languageLabel(AppLanguage language) {
    return switch (language) {
      AppLanguage.system => l10n.commonSystem,
      AppLanguage.english => l10n.commonEnglish,
      AppLanguage.amharic => l10n.commonAmharic,
    };
  }
}

class _PreferencePopupButton<T> extends StatelessWidget {
  final IconData icon;
  final String label;
  final String valueLabel;
  final List<_PreferenceMenuOption<T>> items;
  final ValueChanged<T> onSelected;

  const _PreferencePopupButton({
    required this.icon,
    required this.label,
    required this.valueLabel,
    required this.items,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      onSelected: onSelected,
      itemBuilder: (context) {
        return [
          for (final item in items)
            PopupMenuItem<T>(
              value: item.value,
              child: Row(
                children: [
                  Icon(item.icon, size: 18),
                  const SizedBox(width: 10),
                  Flexible(child: Text(item.label)),
                ],
              ),
            ),
        ];
      },
      child: GlassPanel(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        radius: AppRadius.s,
        color: context.colors.glassBg,
        border: Border.all(color: context.colors.glassBorder),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: context.colors.primary),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.colors.inkSoft,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Text(
                  valueLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: context.colors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
            const SizedBox(width: 6),
            Icon(Icons.keyboard_arrow_down,
                size: 18, color: context.colors.inkSoft),
          ],
        ),
      ),
    );
  }
}

class _PreferenceMenuOption<T> {
  final T value;
  final String label;
  final IconData icon;

  const _PreferenceMenuOption({
    required this.value,
    required this.label,
    required this.icon,
  });
}

class _SellerToolsCard extends StatelessWidget {
  final bool isSeller;
  final AppLocalizations l10n;
  final VoidCallback onPostProperty;

  const _SellerToolsCard({
    required this.isSeller,
    required this.l10n,
    required this.onPostProperty,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      radius: AppRadius.m,
      color: isSeller
          ? context.colors.primaryPale.withValues(
              alpha:
                  Theme.of(context).brightness == Brightness.dark ? 0.42 : 0.62)
          : null,
      border: Border.all(
        color: Theme.of(context).brightness == Brightness.dark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.white.withValues(alpha: 0.78),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: context.colors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.s),
                  border: Border.all(
                      color: context.colors.primary.withValues(alpha: 0.18)),
                ),
                child: Icon(Icons.add_home_work_outlined,
                    color: context.colors.primary, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.profileSellerToolsTitle,
                        style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      isSeller
                          ? l10n.profileSellerToolsSellerSubtitle
                          : l10n.profileSellerToolsBuyerSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: onPostProperty,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.s)),
            ),
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(l10n.profilePostPropertyWithPhotos),
          ),
        ],
      ),
    );
  }
}

class _LocationSummary extends StatelessWidget {
  final EthiopianLocation? location;

  const _LocationSummary({required this.location});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = location;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassPanel(
      padding: const EdgeInsets.all(12),
      radius: AppRadius.m,
      color: isDark
          ? context.colors.surface.withValues(alpha: 0.50)
          : context.colors.primaryPale.withValues(alpha: 0.66),
      border: Border.all(
        color: isDark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.white.withValues(alpha: 0.76),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: context.colors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.s),
            ),
            child: Icon(Icons.location_on_outlined,
                color: context.colors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  current?.region ?? l10n.locationDetectedLabel,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  current == null
                      ? l10n.locationPendingText
                      : '${current.city} - ${current.woreda}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;

  const _InlineError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: context.colors.danger,
            fontWeight: FontWeight.w700,
          ),
    );
  }
}

class _FilterSectionTitle extends StatelessWidget {
  final String label;

  const _FilterSectionTitle({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(label, style: Theme.of(context).textTheme.titleSmall);
  }
}

class _NotificationsSheet extends StatelessWidget {
  const _NotificationsSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.notificationsTitle,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.verified_outlined),
            title: Text(l10n.notificationsVerifiedTitle),
            subtitle: Text(l10n.notificationsVerifiedSubtitle),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.s)),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.commonDone),
            ),
          ),
        ],
      ),
    );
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

enum _PricePreset {
  under15k(null, 15000, 'Under 15k'),
  from15To30k(15000, 30000, '15k-30k'),
  from30To60k(30000, 60000, '30k-60k'),
  over60k(60000, null, '60k+');

  final int? min;
  final int? max;
  final String label;

  const _PricePreset(this.min, this.max, this.label);
}

void _showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
