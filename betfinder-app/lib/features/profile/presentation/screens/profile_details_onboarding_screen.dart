import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../widgets/profile_details_form.dart';

class ProfileDetailsOnboardingScreen extends StatelessWidget {
  const ProfileDetailsOnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 32, 22, 24),
          children: [
            Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: context.colors.primaryPale,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.account_circle_outlined, color: context.colors.primary, size: 38),
              ),
            ),
            const SizedBox(height: 20),
            ProfileDetailsForm(
              title: l10n.profileDetailsTitle,
              subtitle: l10n.profileDetailsSubtitle,
              onSaved: () => context.go(AppRoutePaths.location),
            ),
          ],
        ),
      ),
    );
  }
}
