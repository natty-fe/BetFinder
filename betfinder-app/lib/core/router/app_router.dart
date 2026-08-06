import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/auth_providers.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/location/application/location_providers.dart';
import '../../features/location/presentation/screens/location_onboarding_screen.dart';
import '../../features/onboarding/application/usage_intent_providers.dart';
import '../../features/onboarding/presentation/screens/usage_intent_screen.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';

class AppRoutePaths {
  const AppRoutePaths._();

  static const splash = '/splash';
  static const auth = '/auth';
  static const usageIntent = '/usage-intent';
  static const location = '/location';
  static const home = '/home';
}

class _RouteChangeNotifier extends ChangeNotifier {
  _RouteChangeNotifier(Ref ref) {
    ref.listen(authControllerProvider, (_, __) => notifyListeners());
    ref.listen(usageIntentControllerProvider, (_, __) => notifyListeners());
    ref.listen(locationControllerProvider, (_, __) => notifyListeners());
  }
}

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
        path: AppRoutePaths.usageIntent,
        builder: (context, state) => const UsageIntentScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.location,
        builder: (context, state) => const LocationOnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.home,
        builder: (context, state) => const HomeScreen(),
      ),
    ],
  );
});

String? _redirect(Ref ref, GoRouterState state) {
  final authState = ref.read(authControllerProvider);
  final currentPath = state.matchedLocation;

  if (authState.isLoading) {
    return currentPath == AppRoutePaths.splash ? null : AppRoutePaths.splash;
  }

  final isSignedIn = !authState.hasError && authState.value != null;
  final usageIntentState = ref.read(usageIntentControllerProvider);
  final locationState = ref.read(locationControllerProvider);

  if (!isSignedIn) {
    return currentPath == AppRoutePaths.auth ? null : AppRoutePaths.auth;
  }

  if (!usageIntentState.hasLoaded) {
    ref.read(usageIntentControllerProvider.notifier).loadSavedIntent();
    return currentPath == AppRoutePaths.splash ? null : AppRoutePaths.splash;
  }

  if (!usageIntentState.isConfirmed) {
    return currentPath == AppRoutePaths.usageIntent ? null : AppRoutePaths.usageIntent;
  }

  if (!locationState.isConfirmed) {
    return currentPath == AppRoutePaths.location ? null : AppRoutePaths.location;
  }

  final onEntryScreen = currentPath == AppRoutePaths.splash ||
      currentPath == AppRoutePaths.auth ||
      currentPath == AppRoutePaths.usageIntent;
  return onEntryScreen ? AppRoutePaths.home : null;
}
