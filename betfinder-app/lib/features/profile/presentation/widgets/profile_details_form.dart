import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/profile_details_controller.dart';

class ProfileDetailsForm extends ConsumerStatefulWidget {
  final String title;
  final String subtitle;
  final bool showHeader;
  final VoidCallback? onSaved;

  const ProfileDetailsForm({
    super.key,
    required this.title,
    required this.subtitle,
    this.showHeader = true,
    this.onSaved,
  });

  @override
  ConsumerState<ProfileDetailsForm> createState() => _ProfileDetailsFormState();
}

class _ProfileDetailsFormState extends ConsumerState<ProfileDetailsForm> {
  final _nameController = TextEditingController();
  final _fatherNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  bool _didHydrate = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(profileDetailsControllerProvider.notifier).loadProfile(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _fatherNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileDetailsControllerProvider);
    final details = state.details;
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final actionBackground = context.colors.primary;
    final actionForeground = isDark ? const Color(0xFF1E1506) : Colors.white;
    final optionalLabel = Localizations.localeOf(context).languageCode == 'am'
        ? 'አማራጭ'
        : 'optional';

    if (!_didHydrate && state.hasLoaded) {
      _nameController.text = details.fullName;
      _fatherNameController.text = details.fatherName;
      _phoneController.text = details.phoneNumber;
      _emailController.text = details.email;
      _didHydrate = true;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showHeader) ...[
          Text(widget.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 10),
          Text(widget.subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 22),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: context.colors.primary.withValues(alpha: 0.28),
                      width: 2),
                  boxShadow: [
                    BoxShadow(
                      color:
                          Colors.black.withValues(alpha: isDark ? 0.30 : 0.12),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: 39,
                  backgroundColor: context.colors.primaryPale,
                  foregroundImage:
                      details.avatarUrl == null || details.avatarUrl!.isEmpty
                          ? null
                          : NetworkImage(details.avatarUrl!),
                  child: details.avatarUrl == null || details.avatarUrl!.isEmpty
                      ? Icon(Icons.person,
                          size: 38, color: context.colors.primary)
                      : null,
                ),
              ),
              Positioned(
                right: -4,
                bottom: -4,
                child: IconButton(
                  tooltip: l10n.profileChangePhotoTooltip,
                  onPressed: state.isSaving
                      ? null
                      : ref
                          .read(profileDetailsControllerProvider.notifier)
                          .pickAndUploadPhoto,
                  style: IconButton.styleFrom(
                    backgroundColor: context.colors.primary,
                    foregroundColor: actionForeground,
                    side:
                        BorderSide(color: Colors.white.withValues(alpha: 0.18)),
                    fixedSize: const Size(34, 34),
                    minimumSize: const Size(34, 34),
                    padding: EdgeInsets.zero,
                  ),
                  icon: const Icon(Icons.camera_alt_outlined, size: 17),
                ),
              ),
              if (details.avatarUrl != null && details.avatarUrl!.isNotEmpty)
                Positioned(
                  right: -4,
                  top: -4,
                  child: IconButton(
                    tooltip: l10n.profileRemovePhotoTooltip,
                    onPressed: state.isSaving
                        ? null
                        : ref
                            .read(profileDetailsControllerProvider.notifier)
                            .removeProfilePhoto,
                    style: IconButton.styleFrom(
                      backgroundColor: context.colors.primary,
                      foregroundColor: actionForeground,
                      side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.18)),
                      fixedSize: const Size(34, 34),
                      minimumSize: const Size(34, 34),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 17),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= 680;
            final fieldWidth = twoColumns
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: fieldWidth,
                  child: TextField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: context.colors.surface
                          .withValues(alpha: isDark ? 0.50 : 0.72),
                      labelText: l10n.profileNameLabel,
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                  ),
                ),
                SizedBox(
                  width: fieldWidth,
                  child: TextField(
                    controller: _fatherNameController,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: context.colors.surface
                          .withValues(alpha: isDark ? 0.50 : 0.72),
                      labelText:
                          '${l10n.profileFatherNameLabel} ($optionalLabel)',
                      prefixIcon: const Icon(Icons.family_restroom_outlined),
                    ),
                  ),
                ),
                SizedBox(
                  width: fieldWidth,
                  child: TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: context.colors.surface
                          .withValues(alpha: isDark ? 0.50 : 0.72),
                      labelText: l10n.profilePhoneNumberLabel,
                      hintText: l10n.profilePhoneHint,
                      prefixIcon: const Icon(Icons.phone_outlined),
                    ),
                  ),
                ),
                SizedBox(
                  width: fieldWidth,
                  child: TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: context.colors.surface
                          .withValues(alpha: isDark ? 0.50 : 0.72),
                      labelText: l10n.commonEmail,
                      prefixIcon: const Icon(Icons.email_outlined),
                    ),
                    onSubmitted: (_) => _save(),
                  ),
                ),
              ],
            );
          },
        ),
        if (state.errorMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            state.errorMessage!,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 180),
            child: FilledButton.icon(
              onPressed: state.isSaving || state.isLoading ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: actionBackground,
                foregroundColor: actionForeground,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.s)),
              ),
              icon: state.isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(l10n.profileSaveButton),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _save() async {
    await ref.read(profileDetailsControllerProvider.notifier).saveProfile(
          fullName: _nameController.text,
          fatherName: _fatherNameController.text,
          phoneNumber: _phoneController.text,
          email: _emailController.text,
        );
    final state = ref.read(profileDetailsControllerProvider);
    if (state.errorMessage == null && state.isComplete) {
      widget.onSaved?.call();
    }
  }
}
