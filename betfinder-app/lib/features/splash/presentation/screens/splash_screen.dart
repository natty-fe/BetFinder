import 'package:flutter/material.dart';

/// Shown only for the brief moment [AuthController] is resolving whether
/// a session already exists (its `build()` is async). The router's
/// redirect guard sends everyone here first and away from here as soon
/// as that resolves — this screen never has any interaction of its own.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
