import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'screens/email_auth_screen.dart';

/// Single route (`/auth`) for the whole login flow. Which of the two
/// screens shows is decided by [OtpFlowState] — screen-local state, as
/// decided when we built the application layer — rather than by two
/// separate routes. This keeps the router's redirect logic simple (it
/// only ever needs to ask "is this user authenticated", not "which auth
/// sub-step are they on") and means back-navigation within the flow
/// (OTP screen's back button) doesn't touch the navigation stack at all.
class AuthScreen extends ConsumerWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const EmailAuthScreen();
  }
}
