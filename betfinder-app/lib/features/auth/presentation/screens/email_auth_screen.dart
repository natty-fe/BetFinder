import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/settings/app_settings_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/brand_logo.dart';
import '../../../../core/widgets/glass_panel.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/auth_providers.dart';

class EmailAuthScreen extends ConsumerStatefulWidget {
  const EmailAuthScreen({super.key});

  @override
  ConsumerState<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends ConsumerState<EmailAuthScreen> {
  final _nameController = TextEditingController();
  final _fatherNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _fatherNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(emailAuthControllerProvider);
    final settings = ref.watch(appSettingsControllerProvider);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final optionalLabel = Localizations.localeOf(context).languageCode == 'am'
        ? 'አማራጭ'
        : 'optional';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlassPanel(
                    padding: const EdgeInsets.all(18),
                    radius: AppRadius.l,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: DropdownButton<AppLanguage>(
                            value: settings.language,
                            underline: const SizedBox.shrink(),
                            icon: const Icon(Icons.language),
                            items: [
                              DropdownMenuItem(
                                  value: AppLanguage.system,
                                  child: Text(l10n.commonSystem)),
                              DropdownMenuItem(
                                  value: AppLanguage.english,
                                  child: Text(l10n.commonEnglish)),
                              DropdownMenuItem(
                                  value: AppLanguage.amharic,
                                  child: Text(l10n.commonAmharic)),
                            ],
                            onChanged: (language) {
                              if (language == null) return;
                              ref
                                  .read(appSettingsControllerProvider.notifier)
                                  .setLanguage(language);
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        const BetFinderWordmark(markSize: 118),
                        const SizedBox(height: 12),
                        Text(
                          state.isSignUp
                              ? l10n.authCreateAccountTitle
                              : l10n.authWelcomeBack,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          state.isSignUp
                              ? l10n.authCreateAccountSubtitle
                              : l10n.authSignInSubtitle,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 24),
                        if (state.isSignUp) ...[
                          TextField(
                            controller: _nameController,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.name],
                            decoration: InputDecoration(
                              labelText: l10n.profileNameLabel,
                              prefixIcon: const Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _fatherNameController,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText:
                                  '${l10n.profileFatherNameLabel} ($optionalLabel)',
                              prefixIcon:
                                  const Icon(Icons.family_restroom_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [
                              AutofillHints.telephoneNumber
                            ],
                            decoration: InputDecoration(
                              labelText: l10n.profilePhoneNumberLabel,
                              hintText: l10n.profilePhoneHint,
                              prefixIcon: const Icon(Icons.phone_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(
                            labelText: l10n.commonEmail,
                            hintText: l10n.authEmailHint,
                            prefixIcon: const Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: l10n.commonPassword,
                            hintText: l10n.authPasswordHint,
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(_obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                        ),
                        if (state.errorMessage != null) ...[
                          const SizedBox(height: 12),
                          _AuthMessage(
                            message: state.errorMessage!,
                            icon: Icons.error_outline,
                            color: context.colors.danger,
                            backgroundColor: context.colors.dangerPale,
                          ),
                        ],
                        if (state.successMessage != null) ...[
                          const SizedBox(height: 12),
                          _AuthMessage(
                            message: state.successMessage!,
                            icon: Icons.check_circle_outline,
                            color: context.colors.success,
                            backgroundColor: context.colors.successPale,
                          ),
                        ],
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: state.isSubmitting ? null : _submit,
                          child: state.isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(state.isSignUp
                                  ? l10n.authCreateAccountButton
                                  : l10n.authSignInButton),
                        ),
                        if (!state.isSignUp) ...[
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: state.isSendingReset
                                ? null
                                : () => ref
                                    .read(emailAuthControllerProvider.notifier)
                                    .sendPasswordResetEmail(
                                        _emailController.text),
                            icon: state.isSendingReset
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.mark_email_read_outlined),
                            label: Text(
                              state.isSendingReset
                                  ? l10n.authSendingResetEmail
                                  : l10n.authForgotPassword,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        TextButton(
                          onPressed: state.isSubmitting
                              ? null
                              : () => ref
                                  .read(emailAuthControllerProvider.notifier)
                                  .toggleMode(),
                          child: Text(
                            state.isSignUp
                                ? l10n.authAlreadyHaveAccount
                                : l10n.authNewHere,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    ref.read(emailAuthControllerProvider.notifier).submit(
          email: _emailController.text,
          password: _passwordController.text,
          fullName: _nameController.text,
          fatherName: _fatherNameController.text,
          phoneNumber: _phoneController.text,
        );
  }
}

class _AuthMessage extends StatelessWidget {
  final String message;
  final IconData icon;
  final Color color;
  final Color backgroundColor;

  const _AuthMessage({
    required this.message,
    required this.icon,
    required this.color,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.s),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
