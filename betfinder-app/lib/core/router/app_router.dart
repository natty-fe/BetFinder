import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/about/presentation/screens/about_screen.dart';
import '../../features/auth/application/auth_providers.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/design_preview/presentation/yenebet_preview.dart'
    hide HomeScreen;
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/location/application/location_providers.dart';
import '../../features/location/presentation/screens/location_map_picker_screen.dart';
import '../../features/location/presentation/screens/location_onboarding_screen.dart';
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

  return GoRouter(
    initialLocation: AppRoutePaths.splash,
    refreshListenable: routeNotifier,
    redirect: (context, state) => _redirect(ref, state),
    routes: [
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
        builder: (context, state) {
          final chatId = state.uri.queryParameters['chat'];
          return HomeScreen(
            initialTabIndex: chatId == null ? 0 : 3,
            initialChatConversationId: chatId,
            requestSellerMode:
                state.uri.queryParameters['enableSeller'] == 'true',
            sellerDestination: {
              AppRoutePaths.postProperty,
              AppRoutePaths.myListings,
              AppRoutePaths.inquiries,
            }.contains(state.uri.queryParameters['destination'])
                ? state.uri.queryParameters['destination']!
                : AppRoutePaths.postProperty,
            showSellerInquiriesOnly: false,
          );
        },
      ),
      GoRoute(
        path: AppRoutePaths.myListings,
        builder: (context, state) => const HomeScreen(initialTabIndex: 6),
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
        builder: (context, state) => const YenebetPreviewScreen(),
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
});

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
  return path == AppRoutePaths.home ||
      path == AppRoutePaths.about ||
      path == AppRoutePaths.yenebetPreview ||
      path.startsWith('${AppRoutePaths.ownerProfile}/') ||
      path.startsWith('${AppRoutePaths.property}/');
}
