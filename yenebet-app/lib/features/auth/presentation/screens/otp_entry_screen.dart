import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../application/auth_providers.dart';
import '../../application/auth_state.dart';
import '../auth_error_text.dart';

/// Second step of the auth flow: enter the OTP just sent to the number
/// confirmed on PhoneEntryScreen. Mirrors that screen's structure
/// exactly — same controller, same error-mapping pattern — which is the
/// point: once you've read one of these, you've read the shape every
/// simple form screen in this app will take.
class OtpEntryScreen extends ConsumerStatefulWidget {
  const OtpEntryScreen({super.key});

  @override
  ConsumerState<OtpEntryScreen> createState() => _OtpEntryScreenState();
}

class _OtpEntryScreenState extends ConsumerState<OtpEntryScreen> {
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

    // AuthScreen only builds this widget when flowState is OtpEntry, but
    // the type system doesn't know that — this satisfies it without a
    // throw, and just re-renders once the parent switches screens.
    if (flowState is! OtpEntry) return const SizedBox.shrink();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () =>
                    ref.read(otpFlowControllerProvider.notifier).backToPhoneEntry(),
                padding: EdgeInsets.zero,
              ),
              const SizedBox(height: 8),
              Text(l10n.authOtpEntryTitle, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                l10n.authOtpEntrySubtitle(flowState.phoneNumber),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _controller,
                keyboardType: TextInputType.number,
                autofocus: true,
                maxLength: 6,
                decoration: InputDecoration(
                  hintText: l10n.authOtpEntryHint,
                  errorText: authFailureReasonText(l10n, flowState.errorReason),
                  border: const OutlineInputBorder(),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: flowState.isSubmitting ? null : _submit,
                child: flowState.isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.authOtpEntryVerifyButton),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    ref.read(otpFlowControllerProvider.notifier).submitOtp(_controller.text);
  }
}
