import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../application/usage_intent_providers.dart';

class UsageIntentScreen extends ConsumerStatefulWidget {
  const UsageIntentScreen({super.key});

  @override
  ConsumerState<UsageIntentScreen> createState() => _UsageIntentScreenState();
}

class _UsageIntentScreenState extends ConsumerState<UsageIntentScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(usageIntentControllerProvider.notifier).loadSavedIntent(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(usageIntentControllerProvider);
    final controller = ref.read(usageIntentControllerProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 34, 22, 24),
          children: [
            Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: context.colors.primaryPale,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.real_estate_agent, color: context.colors.primary, size: 36),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'How do you want to use BetFinder?',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 10),
            Text(
              'Choose one for now. You can still browse either way; seller tools and paid upgrades will come later.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (state.isLoading) ...[
              const SizedBox(height: 18),
              LinearProgressIndicator(color: context.colors.accent),
            ],
            if (state.errorMessage != null) ...[
              const SizedBox(height: 18),
              _ErrorBanner(message: state.errorMessage!),
            ],
            const SizedBox(height: 24),
            _IntentCard(
              icon: Icons.search,
              title: 'I am a buyer / renter',
              subtitle: 'Find houses, apartments, villas, land, and offices around Ethiopia.',
              isLoading: state.isSaving,
              onTap: () => controller.chooseIntent(UsageIntent.buyer),
            ),
            const SizedBox(height: 12),
            _IntentCard(
              icon: Icons.add_business_outlined,
              title: 'I am a seller / owner',
              subtitle: 'Prepare to post properties and manage leads when seller tools are enabled.',
              isLoading: state.isSaving,
              onTap: () => controller.chooseIntent(UsageIntent.seller),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntentCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isLoading;
  final VoidCallback onTap;

  const _IntentCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.m),
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.m),
          border: Border.all(color: context.colors.line, width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: context.colors.primaryPale,
                borderRadius: BorderRadius.circular(AppRadius.s),
              ),
              child: Icon(icon, color: context.colors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.colors.dangerPale,
        borderRadius: BorderRadius.circular(AppRadius.s),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.colors.danger,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
