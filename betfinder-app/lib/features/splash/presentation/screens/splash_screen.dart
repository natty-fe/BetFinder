import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_logo.dart';
import '../../../../l10n/app_localizations.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              context.colors.primaryPale,
              context.colors.bg,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              AnimatedBetFinderLogo(animation: _controller, size: 118),
              const SizedBox(height: 26),
              Text(
                'BetFinder',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: context.colors.ink,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.splashTagline,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.colors.inkSoft,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: 118,
                child: LinearProgressIndicator(
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(99),
                  backgroundColor: context.colors.line,
                  color: context.colors.accent,
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 22),
                child: Text(
                  l10n.splashFooter,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: context.colors.inkFaint,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
