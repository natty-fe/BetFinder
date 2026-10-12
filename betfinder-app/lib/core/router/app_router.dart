import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../nav.dart' as yenebet_nav;
import '../../features/about/presentation/screens/about_screen.dart';
import '../settings/app_settings_controller.dart';
import '../../features/auth/application/auth_providers.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/chat/application/chat_providers.dart';
import '../../features/chat/data/chat_repository.dart';
import '../../features/favorites/application/favorite_ids_provider.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/location/application/location_providers.dart';
import '../../features/location/presentation/screens/location_map_picker_screen.dart';
import '../../features/location/presentation/screens/location_onboarding_screen.dart';
import '../../features/notifications/application/notification_dashboard_provider.dart';
import '../../features/onboarding/application/usage_intent_providers.dart';
import '../../features/onboarding/presentation/screens/usage_intent_screen.dart';
import '../../features/profile/application/profile_details_controller.dart';
import '../../features/profile/application/role_state_controller.dart';
import '../../features/profile/presentation/screens/profile_details_onboarding_screen.dart';
import '../../features/profile/presentation/screens/public_owner_profile_screen.dart';
import '../../features/properties/application/property_listings_provider.dart';
import '../../features/properties/data/mock_property_listings.dart';
import '../../features/properties/domain/entities/property_listing.dart';
import '../../features/properties/presentation/screens/post_property_screen.dart';
import '../../features/properties/presentation/screens/property_detail_screen.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../../l10n/hardcoded_localizations.dart';
import '../../screens/home_screen.dart' as yenebet_home;
import '../../screens/landing_screen.dart' as yenebet_landing;
import '../../screens/listing_screen.dart' as yenebet_listing;
import '../../screens/notifications_screen.dart' as yenebet_notifications;
import '../../screens/profile_screen.dart' as yenebet_profile;

class AppRoutePaths {
  const AppRoutePaths._();

  static const splash = '/splash';
  static const auth = '/auth';
  static const resetPassword = '/reset-password';
  static const usageIntent = '/usage-intent';
  static const profileDetails = '/profile-details';
  static const location = '/location';
  static const locationMap = '/location/map';
  static const home = '/home';
  static const landing = '/landing';
  static const listing = '/listing';
  static const profile = '/profile';
  static const notifications = '/notif';
  static const chat = '/chat';
  static const property = '/property';
  static const ownerProfile = '/owner';
  static const postProperty = '/post-property';
  static const myListings = '/my-listings';
  static const inquiries = '/inquiries';
  static const about = '/about';
  static const yenebetPreview = '/yenebet-preview';

  static String propertyDetail(String id) => '$property/$id';
  static String ownerProfileDetail(String id) => '$ownerProfile/$id';
}

class _RouteChangeNotifier extends ChangeNotifier {
  static const _minimumSplashDuration = Duration(milliseconds: 1700);
  static const _maximumSplashAuthWait = Duration(seconds: 5);

  late final Timer _splashTimer;
  late final Timer _splashFallbackTimer;

  _RouteChangeNotifier(Ref ref) {
    ref.listen(authControllerProvider, (_, __) => notifyListeners());
    ref.listen(usageIntentControllerProvider, (_, __) => notifyListeners());
    ref.listen(profileDetailsControllerProvider, (_, __) => notifyListeners());
    ref.listen(roleStateControllerProvider, (_, __) => notifyListeners());
    ref.listen(locationControllerProvider, (_, __) => notifyListeners());
    _splashTimer = Timer(_minimumSplashDuration, notifyListeners);
    _splashFallbackTimer = Timer(_maximumSplashAuthWait, notifyListeners);
  }

  @override
  void dispose() {
    _splashTimer.cancel();
    _splashFallbackTimer.cancel();
    super.dispose();
  }
}

final _appLaunchTime = DateTime.now();
const _minimumSplashDuration = Duration(milliseconds: 1700);
const _maximumSplashAuthWait = Duration(seconds: 5);

final appRouterProvider = Provider<GoRouter>((ref) {
  final routeNotifier = _RouteChangeNotifier(ref);
  ref.onDispose(routeNotifier.dispose);

  final router = GoRouter(
    initialLocation: AppRoutePaths.splash,
    refreshListenable: routeNotifier,
    redirect: (context, state) => _redirect(ref, state),
    routes: [
      GoRoute(
        path: AppRoutePaths.landing,
        builder: (context, state) => const _YenebetLandingRoute(),
      ),
      GoRoute(
        path: AppRoutePaths.listing,
        builder: (context, state) => const _YenebetListingRoute(),
      ),
      GoRoute(
        path: AppRoutePaths.profile,
        builder: (context, state) => const _YenebetProfileRoute(),
      ),
      GoRoute(
        path: AppRoutePaths.notifications,
        builder: (context, state) => const _YenebetNotificationsRoute(),
      ),
      GoRoute(
        path: AppRoutePaths.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.auth,
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.resetPassword,
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.usageIntent,
        builder: (context, state) => const UsageIntentScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.profileDetails,
        builder: (context, state) => const ProfileDetailsOnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.location,
        builder: (context, state) => const LocationOnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.locationMap,
        builder: (context, state) => const LocationMapPickerScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.home,
        builder: (context, state) => _YenebetHomeRoute(
          favoritesOnly: state.uri.queryParameters['favorites'] == 'true',
          initialQuery: state.uri.queryParameters['query'] ?? '',
          initialLocation: state.uri.queryParameters['location'] ?? '',
          initialPropertyType: state.uri.queryParameters['type'] ??
              'All property types',
          initialRent: state.uri.queryParameters['rent'] != 'false',
          focusSearch: state.uri.queryParameters['focusSearch'] == 'true',
          initialMaxBudget:
              int.tryParse(state.uri.queryParameters['maxBudget'] ?? ''),
        ),
      ),
      GoRoute(
        path: AppRoutePaths.myListings,
        builder: (context, state) => const HomeScreen(initialTabIndex: 6),
      ),
      GoRoute(
        path: AppRoutePaths.chat,
        builder: (context, state) => HomeScreen(
          initialTabIndex: 3,
          initialChatConversationId:
              state.uri.queryParameters['conversation'],
        ),
      ),
      GoRoute(
        path: AppRoutePaths.inquiries,
        builder: (context, state) => const HomeScreen(
          initialTabIndex: 3,
          showSellerInquiriesOnly: true,
        ),
      ),
      GoRoute(
        path: AppRoutePaths.postProperty,
        builder: (context, state) => const PostPropertyScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.about,
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.yenebetPreview,
        redirect: (context, state) => AppRoutePaths.home,
      ),
      GoRoute(
        path: '${AppRoutePaths.ownerProfile}/:id',
        builder: (context, state) => PublicOwnerProfileScreen(
          ownerId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '${AppRoutePaths.property}/:id',
        builder: (context, state) =>
            _PropertyDetailRoute(id: state.pathParameters['id'] ?? ''),
      ),
    ],
  );

  void navigateToYenebetRoute(String route) {
    if (route == 'location') {
      router.push(AppRoutePaths.locationMap);
      return;
    }
    if (route == 'search') {
      router.go('${AppRoutePaths.home}?focusSearch=true');
      return;
    }
    if (route == 'favorites') {
      router.go('${AppRoutePaths.home}?favorites=true');
      return;
    }
    final location = switch (route) {
      'landing' => AppRoutePaths.landing,
      'home' => AppRoutePaths.home,
      'listing' => AppRoutePaths.listing,
      'profile' => AppRoutePaths.profile,
      'notif' => AppRoutePaths.notifications,
      'chat' => AppRoutePaths.chat,
      _ => null,
    };
    if (location != null) router.go(location);
  }

  yenebet_nav.onNavigate = navigateToYenebetRoute;
  ref.onDispose(() {
    if (identical(yenebet_nav.onNavigate, navigateToYenebetRoute)) {
      yenebet_nav.onNavigate = null;
    }
    router.dispose();
  });

  return router;
});

class _YenebetHomeRoute extends ConsumerWidget {
  final bool favoritesOnly;
  final String initialQuery;
  final String initialLocation;
  final String initialPropertyType;
  final bool initialRent;
  final bool focusSearch;
  final int? initialMaxBudget;

  const _YenebetHomeRoute({
    this.favoritesOnly = false,
    this.initialQuery = '',
    this.initialLocation = '',
    this.initialPropertyType = 'All property types',
    this.initialRent = true,
    this.focusSearch = false,
    this.initialMaxBudget,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(propertyListingsProvider);
    final favorites = ref.watch(favoriteIdsProvider);
    final profile = ref.watch(profileDetailsControllerProvider).details;
    final location = ref.watch(locationControllerProvider).selectedLocation;
    final user = ref.watch(authControllerProvider).valueOrNull;
    final role = ref.watch(roleStateControllerProvider).activeRole;

    if (listings.isLoading || favorites.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (listings.hasError) {
      return _YenebetRouteError(error: listings.error!);
    }
    if (favorites.hasError) {
      return _YenebetRouteError(error: favorites.error!);
    }

    final propertyListings = listings.requireValue;
    return yenebet_home.HomeScreen(
      userName: profile.fullName.isEmpty ? 'Nathan' : profile.fullName,
      userRole: role.name[0].toUpperCase() + role.name.substring(1),
      location: location?.shortLabel ?? 'Bole, Addis Ababa',
      listings: propertyListings,
      favoritesOnly: favoritesOnly,
      favoriteIds: favorites.requireValue,
      initialQuery: initialQuery,
      initialLocation: initialLocation,
      initialPropertyType: initialPropertyType,
      initialRent: initialRent,
      focusSearch: focusSearch,
      initialMaxBudget: initialMaxBudget,
      onOpenListing: (listing) {
        ref.read(selectedPropertyProvider.notifier).select(listing);
        context.go(AppRoutePaths.listing);
      },
      onFavorite: (listing) async {
        if (!_requireYenebetAuth(
          context,
          ref,
          'Sign in to save favorite properties.',
        )) {
          return;
        }
        try {
          await ref.read(favoriteIdsProvider.notifier).toggle(listing.id);
        } catch (error) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error.toString())),
          );
        }
      },
      onMessage: (listing) async {
        try {
          final conversationId =
              await ref.read(chatRepositoryProvider).startConversation(
                    propertyId: listing.id,
                    ownerId: listing.ownerId,
                    propertyTitle: listing.title,
                  );
          ref.invalidate(chatConversationsProvider);
          if (!context.mounted) return;
          context.go(Uri(
            path: AppRoutePaths.chat,
            queryParameters: {'conversation': conversationId},
          ).toString());
        } catch (error) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error.toString())),
          );
        }
      },
      onBookViewing: (listing) {
        ref.read(selectedPropertyProvider.notifier).select(listing);
        context.go(AppRoutePaths.listing);
      },
      onBecomeSeller: () => _enableSellerMode(context, ref, user != null),
    );
  }

  Future<void> _enableSellerMode(
    BuildContext context,
    WidgetRef ref,
    bool isSignedIn,
  ) async {
    if (!isSignedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to list a property.')),
      );
      return;
    }

    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enable seller mode'),
        content: const Text('Accept the seller terms to continue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Accept'),
          ),
        ],
      ),
    );
    if (accepted != true || !context.mounted) return;

    final controller = ref.read(roleStateControllerProvider.notifier);
    final enabled = await controller.enableSellerMode(termsAccepted: true);
    if (!context.mounted) return;
    if (!enabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ref.read(roleStateControllerProvider).errorMessage ??
                "Couldn't enable Seller mode. Try again.",
          ),
        ),
      );
      return;
    }
    context.go(AppRoutePaths.postProperty);
  }
}

class _YenebetLandingRoute extends ConsumerWidget {
  const _YenebetLandingRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(propertyListingsProvider);
    if (listings.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (listings.hasError) {
      return _YenebetRouteError(error: listings.error!);
    }
    return yenebet_landing.LandingScreen(
      featuredListings: listings.requireValue,
      onOpenListing: (listing) {
        ref.read(selectedPropertyProvider.notifier).select(listing);
        context.go(AppRoutePaths.listing);
      },
      onSearch: ({
        required bool rent,
        required String location,
        required String propertyType,
        required int? maxBudget,
      }) {
        final query = <String, String>{
          'rent': rent.toString(),
          if (location.isNotEmpty) 'location': location,
          if (propertyType != 'All property types') 'type': propertyType,
          if (maxBudget != null) 'maxBudget': maxBudget.toString(),
        };
        context.go(Uri(
          path: AppRoutePaths.home,
          queryParameters: query,
        ).toString());
      },
    );
  }
}

class _YenebetListingRoute extends ConsumerWidget {
  const _YenebetListingRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedPropertyProvider);
    final listings = ref.watch(propertyListingsProvider);
    final favorites = ref.watch(favoriteIdsProvider);
    final listing = selected ??
        (listings.valueOrNull?.isNotEmpty == true
            ? listings.valueOrNull!.first
            : mockPropertyListings.first);

    if (selected == null && listings.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (selected == null && listings.hasError) {
      return _YenebetRouteError(error: listings.error!);
    }
    if (favorites.hasError) {
      return _YenebetRouteError(error: favorites.error!);
    }

    return yenebet_listing.ListingScreen(
      listing: listing,
      isFavorite: favorites.valueOrNull?.contains(listing.id) ?? false,
      onToggleFavorite: () async {
        if (!_requireYenebetAuth(
          context,
          ref,
          'Sign in to save favorite properties.',
        )) {
          return;
        }
        try {
          await ref.read(favoriteIdsProvider.notifier).toggle(listing.id);
          if (!context.mounted) return;
          final saved =
              ref.read(favoriteIdsProvider).valueOrNull?.contains(listing.id) ??
                  false;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text(saved ? 'Saved to favorites' : 'Removed from favorites'),
            ),
          );
        } catch (error) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error.toString())),
          );
        }
      },
      onShare: () async {
        await Clipboard.setData(
          ClipboardData(
            text: '${listing.title} · ${listing.locationLabel}',
          ),
        );
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Listing details copied.')),
        );
      },
      onMessage: () => _startYenebetConversation(context, ref, listing),
      onBookViewing: (date, time) async {
        if (!_requireYenebetAuth(
          context,
          ref,
          'Sign in to book a viewing.',
        )) {
          return;
        }
        try {
          final repository = ref.read(chatRepositoryProvider);
          final conversationId = await repository.startConversation(
            propertyId: listing.id,
            ownerId: listing.ownerId,
            propertyTitle: listing.title,
          );
          await repository.sendMessage(
            conversationId: conversationId,
            text:
                'I would like to book a viewing for ${listing.title} on ${DateFormat('EEE, d MMM').format(date)} at $time.',
          );
          ref.invalidate(chatConversationsProvider);
          ref.invalidate(chatMessagesProvider(conversationId));
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Viewing request sent to the owner.')),
          );
          context.go(Uri(
            path: AppRoutePaths.chat,
            queryParameters: {'conversation': conversationId},
          ).toString());
        } on ChatUnavailableException catch (error) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error.message)),
          );
        } catch (error) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not book the viewing: $error')),
          );
        }
      },
      onCall: () async {
        if (listing.ownerPhoneNumber.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('The owner has not shared a phone number.')),
          );
          return;
        }
        try {
          final launched = await launchUrl(
            Uri(scheme: 'tel', path: listing.ownerPhoneNumber),
          );
          if (!launched && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not open the phone app.')),
            );
          }
        } catch (error) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not open the phone app: $error')),
          );
        }
      },
      onShowPhotos: () {
        if (listing.imageUrl.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('No photos are available for this listing.')),
          );
          return;
        }
        showDialog<void>(
          context: context,
          builder: (context) => Dialog(
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Image.network(
                listing.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Center(
                  child: Text('Could not load the listing photo.'),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _YenebetProfileRoute extends ConsumerWidget {
  const _YenebetProfileRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileState = ref.watch(profileDetailsControllerProvider);
    final favoriteState = ref.watch(favoriteIdsProvider);
    final listingsState = ref.watch(propertyListingsProvider);
    final roleState = ref.watch(roleStateControllerProvider);
    final authState = ref.watch(authControllerProvider);
    final location = ref.watch(locationControllerProvider).selectedLocation;
    final settings = ref.watch(appSettingsControllerProvider);

    if (!roleState.hasLoaded && !roleState.isLoading) {
      Future.microtask(
        () => ref.read(roleStateControllerProvider.notifier).load(),
      );
    }
    if (favoriteState.isLoading || listingsState.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (favoriteState.hasError) {
      return _YenebetRouteError(error: favoriteState.error!);
    }
    if (listingsState.hasError) {
      return _YenebetRouteError(error: listingsState.error!);
    }

    final details = profileState.details;
    final listings = listingsState.requireValue;
    final favorites = favoriteState.requireValue;
    final savedListings = listings
        .where((listing) => favorites.contains(listing.id))
        .toList(growable: false);
    final recentActivities = savedListings
        .take(3)
        .map((listing) => ('Saved ${listing.title}', 'Saved'))
        .toList(growable: false);
    final completion = ([
              details.fullName.isNotEmpty,
              details.phoneNumber.isNotEmpty,
              details.email.isNotEmpty,
              details.avatarUrl?.isNotEmpty ?? false,
            ].where((complete) => complete).length /
            4)
        .toDouble();
    final locationLabel = location?.shortLabel ?? 'Bole, Addis Ababa';

    return yenebet_profile.ProfileScreen(
      details: details,
      userRole: roleState.activeRole.name[0].toUpperCase() +
          roleState.activeRole.name.substring(1),
      location: locationLabel,
      themeName: _themeLabel(settings.themeMode),
      languageName: _languageLabel(settings.language),
      errorMessage: profileState.errorMessage,
      isVerifiedContact: authState.valueOrNull?.isPhoneVerified ?? false,
      isSaving: profileState.isSaving,
      sellerEnabled: roleState.sellerEnabled,
      hasUpcomingViewing: false,
      completion: completion,
      savedHomesCount: favorites.length,
      recentActivities: recentActivities,
      upcomingTitle: 'No upcoming viewing',
      upcomingLocation: 'Choose a property to book a viewing.',
      upcomingDay: '',
      upcomingMonth: '',
      upcomingTime: '',
      onSaveProfile: (details) async {
        await ref.read(profileDetailsControllerProvider.notifier).saveProfile(
              fullName: details.fullName,
              fatherName: details.fatherName,
              phoneNumber: details.phoneNumber,
              email: details.email,
            );
        final error = ref.read(profileDetailsControllerProvider).errorMessage;
        if (error != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error)),
          );
          return false;
        }
        return true;
      },
      onPickPhoto: () async {
        await ref
            .read(profileDetailsControllerProvider.notifier)
            .pickAndUploadPhoto();
        final error = ref.read(profileDetailsControllerProvider).errorMessage;
        if (error != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error)),
          );
        }
      },
      onRemovePhoto: () async {
        await ref
            .read(profileDetailsControllerProvider.notifier)
            .removeProfilePhoto();
        final error = ref.read(profileDetailsControllerProvider).errorMessage;
        if (error != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error)),
          );
        }
      },
      onViewFavorites: () => context.go('${AppRoutePaths.home}?favorites=true'),
      onSwitchAccount: () async {
        final controller = ref.read(roleStateControllerProvider.notifier);
        final success = roleState.sellerEnabled
            ? await controller.switchActiveRole(AppRole.seller)
            : await controller.enableSellerMode(termsAccepted: true);
        if (!context.mounted) return;
        if (!success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                ref.read(roleStateControllerProvider).errorMessage ??
                    'Could not switch to seller mode.',
              ),
            ),
          );
          return;
        }
        context.go(AppRoutePaths.postProperty);
      },
      onSignOut: () async {
        try {
          await ref.read(authControllerProvider.notifier).signOut();
          if (context.mounted) context.go(AppRoutePaths.auth);
        } catch (error) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not sign out: $error')),
          );
        }
      },
      onDeleteAccount: (password) async {
        final error = await ref
            .read(authControllerProvider.notifier)
            .deleteAccount(password: password);
        if (error == null && context.mounted) {
          context.go(AppRoutePaths.auth);
        }
        return error;
      },
      onReschedule: () {
        final selected = ref.read(selectedPropertyProvider) ??
            (listings.isNotEmpty ? listings.first : null);
        if (selected == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No property is available to book.')),
          );
          return;
        }
        ref.read(selectedPropertyProvider.notifier).select(selected);
        context.go(AppRoutePaths.listing);
      },
      onDirections: () async {
        final query = Uri.encodeComponent(locationLabel);
        try {
          final launched = await launchUrl(
            Uri.parse('https://www.google.com/maps/search/?api=1&query=$query'),
            mode: LaunchMode.externalApplication,
          );
          if (!launched && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not open maps.')),
            );
          }
        } catch (error) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not open maps: $error')),
          );
        }
      },
      onThemeTap: () async {
        final mode = await showDialog<ThemeMode>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('Choose theme'),
            children: [
              for (final mode in ThemeMode.values)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, mode),
                  child: Text(_themeLabel(mode)),
                ),
            ],
          ),
        );
        if (mode != null) {
          ref.read(appSettingsControllerProvider.notifier).setThemeMode(mode);
        }
      },
      onLanguageTap: () async {
        final language = await showDialog<AppLanguage>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('Choose language'),
            children: [
              for (final language in AppLanguage.values)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, language),
                  child: Text(_languageLabel(language)),
                ),
            ],
          ),
        );
        if (language != null) {
          ref
              .read(appSettingsControllerProvider.notifier)
              .setLanguage(language);
        }
      },
    );
  }
}

String _themeLabel(ThemeMode mode) => switch (mode) {
      ThemeMode.system => 'System',
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
    };

String _languageLabel(AppLanguage language) => switch (language) {
      AppLanguage.system => 'System',
      AppLanguage.english => 'English',
      AppLanguage.amharic => 'አማርኛ',
    };

Future<void> _startYenebetConversation(
  BuildContext context,
  WidgetRef ref,
  PropertyListing listing,
) async {
  if (!_requireYenebetAuth(
    context,
    ref,
    'Sign in to message the owner.',
  )) {
    return;
  }
  try {
    final conversationId =
        await ref.read(chatRepositoryProvider).startConversation(
          propertyId: listing.id,
          ownerId: listing.ownerId,
          propertyTitle: listing.title,
        );
    ref.invalidate(chatConversationsProvider);
    if (!context.mounted) return;
    context.go(Uri(
      path: AppRoutePaths.chat,
      queryParameters: {'conversation': conversationId},
    ).toString());
  } on ChatUnavailableException catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.message)),
    );
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not start the conversation: $error')),
    );
  }
}

bool _requireYenebetAuth(
  BuildContext context,
  WidgetRef ref,
  String message,
) {
  final authState = ref.read(authControllerProvider);
  if (!authState.hasError && authState.valueOrNull != null) return true;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
  context.go(AppRoutePaths.auth);
  return false;
}

class _YenebetNotificationsRoute extends ConsumerWidget {
  const _YenebetNotificationsRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(notificationDashboardProvider);
    if (dashboard.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (dashboard.hasError) {
      return _YenebetRouteError(error: dashboard.error!);
    }
    final api = ref.watch(notificationApiProvider);
    return yenebet_notifications.NotifScreen(
      dashboard: dashboard.requireValue,
      onSaveSchedule: (preferences) async {
        await api.putRow(
          '/api/contracts/preferences',
          preferences.toJson(),
        );
        ref.invalidate(notificationDashboardProvider);
      },
      onStopWarnings: (contractId) async {
        await api.post('/api/contracts/$contractId/done');
        ref.invalidate(notificationDashboardProvider);
      },
      onMarkNotificationRead: (notificationId) async {
        await api.patch('/api/contracts/notifications/$notificationId/read');
        ref.invalidate(notificationDashboardProvider);
      },
    );
  }
}

class _YenebetRouteError extends StatelessWidget {
  final Object error;

  const _YenebetRouteError({required this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Could not load this screen: $error'),
        ),
      ),
    );
  }
}

class _PropertyDetailRoute extends ConsumerWidget {
  final String id;

  const _PropertyDetailRoute({required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listing =
        _findListing(id, ref.watch(propertyListingsProvider).valueOrNull) ??
            _findListing(id, mockPropertyListings);
    if (listing != null) return PropertyDetailScreen(listing: listing);

    return const _PropertyUnavailableScreen();
  }

  PropertyListing? _findListing(String id, List<PropertyListing>? listings) {
    if (listings == null) return null;
    for (final listing in listings) {
      if (listing.id == id) return listing;
    }
    return null;
  }
}

class _PropertyUnavailableScreen extends StatelessWidget {
  const _PropertyUnavailableScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tx('Property unavailable'))),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(context.tx('This property is no longer available.')),
        ),
      ),
    );
  }
}

String? _redirect(Ref ref, GoRouterState state) {
  final authState = ref.read(authControllerProvider);
  final currentPath = state.matchedLocation;
  final isPublicPath = _isPublicPath(currentPath);

  final shouldHoldSplash = currentPath == AppRoutePaths.splash &&
      DateTime.now().difference(_appLaunchTime) < _minimumSplashDuration;
  if (shouldHoldSplash) {
    return null;
  }

  if (currentPath == AppRoutePaths.resetPassword) {
    return null;
  }

  if (authState.isLoading) {
    if (isPublicPath) {
      return null;
    }
    final waitedTooLong =
        DateTime.now().difference(_appLaunchTime) > _maximumSplashAuthWait;
    if (currentPath == AppRoutePaths.splash && waitedTooLong) {
      return AppRoutePaths.home;
    }
    return currentPath == AppRoutePaths.splash ? null : AppRoutePaths.splash;
  }

  final isSignedIn = !authState.hasError && authState.value != null;
  final usageIntentState = ref.read(usageIntentControllerProvider);
  final profileDetailsState = ref.read(profileDetailsControllerProvider);
  final locationState = ref.read(locationControllerProvider);

  if (!isSignedIn) {
    return isPublicPath ? null : AppRoutePaths.auth;
  }

  if (currentPath == AppRoutePaths.postProperty ||
      currentPath == AppRoutePaths.myListings ||
      currentPath == AppRoutePaths.inquiries) {
    final roleState = ref.read(roleStateControllerProvider);
    if (!roleState.hasLoaded) {
      ref.read(roleStateControllerProvider.notifier).load();
      return Uri(
        path: AppRoutePaths.home,
        queryParameters: {
          'enableSeller': 'true',
          'destination': currentPath,
        },
      ).toString();
    }
    if (!roleState.sellerEnabled || roleState.activeRole != AppRole.seller) {
      return Uri(
        path: AppRoutePaths.home,
        queryParameters: {
          'enableSeller': 'true',
          'destination': currentPath,
        },
      ).toString();
    }
  }

  if (_isPublicBrowsePath(currentPath)) {
    return null;
  }

  if (!usageIntentState.hasLoaded) {
    ref.read(usageIntentControllerProvider.notifier).loadSavedIntent();
    return currentPath == AppRoutePaths.splash ? null : AppRoutePaths.splash;
  }

  if (!usageIntentState.isConfirmed) {
    return currentPath == AppRoutePaths.usageIntent
        ? null
        : AppRoutePaths.usageIntent;
  }

  if (!profileDetailsState.hasLoaded) {
    ref.read(profileDetailsControllerProvider.notifier).loadProfile();
    return currentPath == AppRoutePaths.splash ? null : AppRoutePaths.splash;
  }

  if (!profileDetailsState.isComplete) {
    return currentPath == AppRoutePaths.profileDetails
        ? null
        : AppRoutePaths.profileDetails;
  }

  if (!locationState.isConfirmed) {
    final onLocationFlow = currentPath == AppRoutePaths.location ||
        currentPath == AppRoutePaths.locationMap;
    return onLocationFlow ? null : AppRoutePaths.location;
  }

  final onEntryScreen = currentPath == AppRoutePaths.splash ||
      currentPath == AppRoutePaths.auth ||
      currentPath == AppRoutePaths.usageIntent ||
      currentPath == AppRoutePaths.profileDetails ||
      currentPath == AppRoutePaths.locationMap;
  return onEntryScreen ? AppRoutePaths.home : null;
}

bool _isPublicPath(String path) {
  return path == AppRoutePaths.splash ||
      path == AppRoutePaths.auth ||
      path == AppRoutePaths.resetPassword ||
      _isPublicBrowsePath(path);
}

bool _isPublicBrowsePath(String path) {
  return path == AppRoutePaths.landing ||
      path == AppRoutePaths.home ||
      path == AppRoutePaths.listing ||
      path == AppRoutePaths.about ||
      path == AppRoutePaths.yenebetPreview ||
      path.startsWith('${AppRoutePaths.ownerProfile}/') ||
      path.startsWith('${AppRoutePaths.property}/');
}
