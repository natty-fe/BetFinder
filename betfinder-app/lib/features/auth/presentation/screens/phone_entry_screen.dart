import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../application/auth_providers.dart';
import '../../application/auth_state.dart';
import '../auth_error_text.dart';

/// First screen of the auth flow: collect the phone number, request an
/// OTP, then hand off to OtpEntryScreen (built the same way — omitted
/// here since it would just repeat this pattern).
///
/// Note on styling: this widget uses `Theme.of(context)` and named text
/// styles rather than hardcoded hex colors/font sizes, so it picks up
/// AppTheme automatically.
class PhoneEntryScreen extends ConsumerStatefulWidget {
  const PhoneEntryScreen({super.key});

  @override
  ConsumerState<PhoneEntryScreen> createState() => _PhoneEntryScreenState();
}

class _PhoneEntryScreenState extends ConsumerState<PhoneEntryScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final flowState = ref.watch(otpFlowControllerProvider);
    // AuthScreen (see auth_screen.dart) only builds this widget when
    // flowState is PhoneEntry, but the type system doesn't know that —
    // this default satisfies it without a throw.
    final state = flowState is PhoneEntry ? flowState : const PhoneEntry();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(l10n.authPhoneEntryTitle, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(l10n.authPhoneEntrySubtitle, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 24),
              TextField(
                controller: _controller,
                keyboardType: TextInputType.phone,
                autofocus: true,
                decoration: InputDecoration(
                  prefixText: '${l10n.authPhoneEntryCountryCode} ',
                  hintText: l10n.authPhoneEntryHint,
                  errorText: authFailureReasonText(l10n, state.errorReason),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: state.isSubmitting ? null : _submit,
                child: state.isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.authPhoneEntrySendCodeButton),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    ref.read(otpFlowControllerProvider.notifier).submitPhoneNumber(_controller.text);
  }
}
