import 'package:flutter/semantics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/application/auth_providers.dart';
import '../../application/role_state_controller.dart';

class RoleSwitch extends ConsumerStatefulWidget {
  final bool compact;
  final bool showBadges;
  final VoidCallback? onSellerEnabled;

  const RoleSwitch({
    super.key,
    this.compact = false,
    this.showBadges = true,
    this.onSellerEnabled,
  });

  @override
  ConsumerState<RoleSwitch> createState() => _RoleSwitchState();
}

class _RoleSwitchState extends ConsumerState<RoleSwitch> {
  AppRole? _retryRole;
  bool _lastOperationWasDisable = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(roleStateControllerProvider.notifier).load(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final roleState = ref.watch(roleStateControllerProvider);
    final controller = ref.read(roleStateControllerProvider.notifier);

    if (roleState.isLoading && !roleState.hasLoaded) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!roleState.sellerEnabled) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showBadges) ...[
            RoleBadge(label: l10n.profileRenter, active: true),
            const SizedBox(height: 10),
          ],
          OutlinedButton.icon(
            onPressed: roleState.isSaving ? null : _openBecomeSellerDialog,
            icon: roleState.isSaving
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.storefront_outlined),
            label: Text(l10n.becomeSellerButton),
          ),
          if (roleState.errorMessage != null) ...[
            const SizedBox(height: 6),
            _RoleError(
              message: l10n.roleSwitchFailed,
              onRetry: _openBecomeSellerDialog,
            ),
          ],
        ],
      );
    }

    final roles = roleState.roles.toList()
      ..sort((left, right) => left.index.compareTo(right.index));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showBadges) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final role in roles)
                RoleBadge(
                  label: role == AppRole.renter
                      ? l10n.profileRenter
                      : l10n.profileSeller,
                  active: role == roleState.activeRole,
                ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        RoleSegmentedControl(
          activeRole: roleState.activeRole,
          isSaving: roleState.isSaving,
          compact: widget.compact,
          onChanged: (role) async {
            _lastOperationWasDisable = false;
            _retryRole = role;
            final view = View.of(context);
            final textDirection = Directionality.of(context);
            final messenger = ScaffoldMessenger.of(context);
            final changed = await controller.switchActiveRole(role);
            if (changed && mounted) {
              final label = role == AppRole.seller
                  ? l10n.roleSwitchedToSeller
                  : l10n.roleSwitchedToRenter;
              SemanticsService.sendAnnouncement(view, label, textDirection);
            } else if (mounted) {
              messenger.showSnackBar(
                SnackBar(
                  content: Text(l10n.roleSwitchFailed),
                  action: SnackBarAction(
                    label: l10n.commonRetry,
                    onPressed: () => controller.switchActiveRole(role),
                  ),
                ),
              );
            }
          },
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: roleState.isSaving ? null : _confirmDisableSellerMode,
            icon: const Icon(Icons.storefront_outlined),
            label: Text(l10n.disableSellerModeButton),
          ),
        ),
        if (roleState.errorMessage != null) ...[
          const SizedBox(height: 6),
          _RoleError(
            message: _roleErrorMessage(l10n, roleState.errorMessage!),
            onRetry: () {
              if (_lastOperationWasDisable) {
                _confirmDisableSellerMode();
                return;
              }
              final role = _retryRole;
              if (role != null) {
                controller.switchActiveRole(role);
              }
            },
          ),
        ],
      ],
    );
  }

  String _roleErrorMessage(AppLocalizations l10n, String message) {
    if (message.contains('ARCHIVE_OR_TRANSFER_LISTINGS_FIRST')) {
      return l10n.disableSellerModeBlocked;
    }
    return l10n.roleSwitchFailed;
  }

  Future<void> _confirmDisableSellerMode() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.disableSellerModeTitle),
        content: Text(l10n.disableSellerModeExplanation),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.disableSellerModeButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    _lastOperationWasDisable = true;
    final view = View.of(context);
    final textDirection = Directionality.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final disabled = await ref
        .read(roleStateControllerProvider.notifier)
        .disableSellerMode();
    if (disabled && mounted) {
      SemanticsService.sendAnnouncement(
          view, l10n.roleSellerDisabled, textDirection);
    } else if (mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            ref.read(roleStateControllerProvider).errorMessage?.contains(
                          'ARCHIVE_OR_TRANSFER_LISTINGS_FIRST',
                        ) ==
                    true
                ? l10n.disableSellerModeBlocked
                : l10n.roleSwitchFailed,
          ),
          action: SnackBarAction(
            label: l10n.commonRetry,
            onPressed: _confirmDisableSellerMode,
          ),
        ),
      );
    }
  }

  Future<void> _openBecomeSellerDialog() async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => const BecomeSellerDialog(),
    );
    if (accepted != true || !mounted) return;
    SemanticsService.sendAnnouncement(
      View.of(context),
      AppLocalizations.of(context).roleSwitchedToSeller,
      Directionality.of(context),
    );
    widget.onSellerEnabled?.call();
  }
}

class RoleSegmentedControl extends StatelessWidget {
  final AppRole activeRole;
  final bool isSaving;
  final bool compact;
  final ValueChanged<AppRole> onChanged;

  const RoleSegmentedControl({
    super.key,
    required this.activeRole,
    required this.isSaving,
    required this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      label: l10n.roleModeLabel,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: context.colors.surface2,
          border: Border.all(color: context.colors.line),
          borderRadius: BorderRadius.circular(AppRadius.s),
        ),
        child: Row(
          children: [
            Expanded(
              child: _RoleSegment(
                label: l10n.profileRenter,
                selected: activeRole == AppRole.renter,
                isSaving: isSaving && activeRole == AppRole.renter,
                onTap: isSaving || activeRole == AppRole.renter
                    ? null
                    : () => onChanged(AppRole.renter),
              ),
            ),
            Expanded(
              child: _RoleSegment(
                label: l10n.profileSeller,
                selected: activeRole == AppRole.seller,
                isSaving: isSaving && activeRole == AppRole.seller,
                onTap: isSaving || activeRole == AppRole.seller
                    ? null
                    : () => onChanged(AppRole.seller),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleSegment extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isSaving;
  final VoidCallback? onTap;

  const _RoleSegment({
    required this.label,
    required this.selected,
    required this.isSaving,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 150),
            constraints: const BoxConstraints(minHeight: 42),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: selected ? context.colors.primaryPale : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: isSaving
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.colors.primary,
                    ),
                  )
                : Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: selected
                              ? context.colors.primary
                              : context.colors.ink,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                  ),
          ),
        ),
      ),
    );
  }
}

class RoleBadge extends StatelessWidget {
  final String label;
  final bool active;

  const RoleBadge({super.key, required this.label, this.active = false});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: active ? context.colors.primaryPale : context.colors.surface2,
        border: Border.all(color: context.colors.line),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: active ? context.colors.primary : context.colors.inkSoft,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}

class BecomeSellerDialog extends ConsumerStatefulWidget {
  const BecomeSellerDialog({super.key});

  @override
  ConsumerState<BecomeSellerDialog> createState() => _BecomeSellerDialogState();
}

class _BecomeSellerDialogState extends ConsumerState<BecomeSellerDialog> {
  bool _acceptedTerms = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final roleState = ref.watch(roleStateControllerProvider);
    final user = ref.watch(authControllerProvider).valueOrNull;
    final phoneVerified = user?.isPhoneVerified ?? false;

    return AlertDialog(
      title: Text(l10n.becomeSellerTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.becomeSellerExplanation),
          const SizedBox(height: 14),
          RoleBadge(
            label: phoneVerified
                ? l10n.becomeSellerPhoneVerified
                : l10n.becomeSellerPhoneRequired,
            active: phoneVerified,
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _acceptedTerms,
            onChanged: roleState.isSaving
                ? null
                : (value) => setState(() => _acceptedTerms = value ?? false),
            title: Text(l10n.becomeSellerTerms),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          if (roleState.errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              roleState.errorMessage!.contains('VERIFIED_PHONE_REQUIRED')
                  ? l10n.becomeSellerPhoneRequired
                  : roleState.errorMessage!.contains('SELLER_TERMS_REQUIRED')
                      ? l10n.becomeSellerAcceptTerms
                      : l10n.roleSwitchFailed,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.colors.danger,
                  ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: roleState.isSaving
              ? null
              : () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: !phoneVerified || !_acceptedTerms || roleState.isSaving
              ? null
              : _enableSeller,
          child: roleState.isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.becomeSellerButton),
        ),
      ],
    );
  }

  Future<void> _enableSeller() async {
    final enabled = await ref
        .read(roleStateControllerProvider.notifier)
        .enableSellerMode(termsAccepted: _acceptedTerms);
    if (enabled && mounted) Navigator.of(context).pop(true);
  }
}

class _RoleError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _RoleError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Text(message,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.colors.danger,
                )),
        TextButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
      ],
    );
  }
}
