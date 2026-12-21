/// Log in with email and password.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../navigation.dart';
import '../../state/auth_controller.dart';
import '../../utils/validators.dart';
import '../../widgets/app_button.dart';
import '../../widgets/form.dart';
import 'auth_layout.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with FormSender {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Why the user is back here, if they did not log out.
    final notice = context.read<AuthController>().notice;
    if (notice != null) message = FormMessage.error(notice);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() => send(
    checkEmail(_email.text) ??
        (_password.text.isEmpty ? 'Please enter your password.' : null),
    () async {
      // The dashboard opens by itself when this works, see app.dart.
      await context.read<AuthController>().logIn(
        email: _email.text.trim(),
        password: _password.text,
      );
      TextInput.finishAutofillContext(); // offer to save the password
      return null;
    },
  );

  @override
  Widget build(BuildContext context) => AuthLayout(
    title: 'Welcome back',
    subtitle: 'Log in to pick up where you left off.',
    fields: [
      LabeledField(
        label: 'Email address',
        controller: _email,
        hint: 'you@example.com',
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
      ),
      LabeledField(
        label: 'Password',
        labelEnd: TextLink(
          'Forgot password?',
          size: 14,
          onTap: () =>
              openPage(ForgotPasswordScreen(email: _email.text.trim())),
        ),
        controller: _password,
        hint: 'Enter your password',
        isPassword: true,
        autofillHints: const [AutofillHints.password],
        onSubmitted: _submit,
      ),
    ],
    button: AppButton(
      isBusy ? 'Logging in...' : 'Log in',
      block: true,
      onPressed: isBusy ? null : _submit,
    ),
    message: message,
    switchText: 'New to Koderz?',
    switchLabel: 'Create an account',
    onSwitch: () => openTab(AppTab.signup),
  );
}
