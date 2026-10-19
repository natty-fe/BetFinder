import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_panel.dart';
import '../../../../l10n/hardcoded_localizations.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tx('About የኔ ቤት'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            GlassPanel(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tx('What የኔ ቤት does'),
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'የኔ ቤት helps people in Ethiopia find homes, apartments, villas, land, offices, and rental properties by location, price, property type, furnishing, and key home details.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  Text(context.tx('Developer'),
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  const _ContactRow(
                      icon: Icons.person_outline, label: 'Nathan Feyisa'),
                  const _ContactRow(
                      icon: Icons.email_outlined,
                      label: 'nathanfeyisa6@gmail.com'),
                  const _ContactRow(
                      icon: Icons.send_outlined, label: 'Telegram: @abiinatt'),
                  const _ContactRow(
                      icon: Icons.phone_outlined, label: '+251921990808'),
                  const _ContactRow(
                      icon: Icons.camera_alt_outlined,
                      label: 'Instagram: _nathan_feyisa'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ContactRow({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: context.colors.primary),
          const SizedBox(width: 10),
          Expanded(
              child:
                  Text(label, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
