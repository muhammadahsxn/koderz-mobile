/// Asks Supabase to email a link for a new password.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../navigation.dart';
import '../../services/auth_service.dart';
import '../../state/auth_controller.dart';
import '../../utils/validators.dart';
import '../../widgets/app_button.dart';
import '../../widgets/form.dart';
import 'auth_layout.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.email = ''});

  final String email;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with FormSender {
  late final _email = TextEditingController(text: widget.email);
  Timer? _timer;
  int? _secondsLeft;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  void _submit() => send(checkEmail(_email.text), () async {
    try {
      await context.read<AuthController>().sendResetLink(_email.text.trim());
    } on AuthFailure catch (error) {
      return FormMessage.error(
        error.isTooMany
            ? 'Too many emails were sent. Please wait a while and try again.'
            : 'The email could not be sent. Please try again later.',
      );
    }
    _waitToResend();
    // The same message whether or not the account exists, so that nobody can
    // test emails here.
    return const FormMessage(
      'If that email has an account, a reset link is on its way. '
      'Check your spam folder too.',
    );
  });

  /// Supabase allows one email per minute.
  void _waitToResend() {
    if (!mounted) return;
    _secondsLeft = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _secondsLeft = _secondsLeft! - 1);
      if (_secondsLeft == 0) timer.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    final seconds = _secondsLeft;
    final label = isBusy
        ? 'Sending...'
        : seconds == null
        ? 'Send reset link'
        : seconds > 0
        ? 'Send again in ${seconds}s'
        : 'Send again';
    final canSend = !isBusy && (seconds ?? 0) == 0;
    return AuthLayout(
      title: 'Forgot your password?',
      subtitle:
          "Enter your email and we'll send you a link to choose a new one.",
      fields: [
        LabeledField(
          label: 'Email address',
          controller: _email,
          hint: 'you@example.com',
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          onSubmitted: canSend ? _submit : () {},
        ),
      ],
      button: AppButton(
        label,
        block: true,
        onPressed: canSend ? _submit : null,
      ),
      message: message,
      switchText: 'Remembered it?',
      switchLabel: 'Log in',
      onSwitch: () => openTab(AppTab.login),
    );
  }
}
