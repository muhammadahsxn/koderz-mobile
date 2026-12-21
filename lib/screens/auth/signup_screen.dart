/// Make a new account.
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

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> with FormSender {
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() => send(
    checkFullName(_fullName.text) ??
        checkEmail(_email.text) ??
        checkPassword(_password.text) ??
        (_password.text == _confirm.text ? null : 'Passwords do not match.'),
    () async {
      // The dashboard opens by itself when the user is logged in right away.
      final isLoggedIn = await context.read<AuthController>().signUp(
        fullName: _fullName.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
      );
      TextInput.finishAutofillContext();
      if (isLoggedIn || !mounted) return null;
      for (final field in [_fullName, _email, _password, _confirm]) {
        field.clear();
      }
      return const FormMessage(
        'Account created! Check your email to confirm your address, then log in.',
      );
    },
  );

  @override
  Widget build(BuildContext context) => AuthLayout(
    title: 'Create your account',
    subtitle: "It's free, and your progress is saved as you learn.",
    fields: [
      LabeledField(
        label: 'Full name',
        controller: _fullName,
        hint: 'Enter your name',
        keyboardType: TextInputType.name,
        autofillHints: const [AutofillHints.name],
        maxLength: 100,
      ),
      LabeledField(
        label: 'Email address',
        controller: _email,
        hint: 'you@example.com',
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
      ),
      LabeledField(
        label: 'Password',
        controller: _password,
        hint: 'Create a password',
        isPassword: true,
        autofillHints: const [AutofillHints.newPassword],
        onChanged: (_) => setState(() {}),
      ),
      PasswordHint(_password.text),
      LabeledField(
        label: 'Confirm password',
        controller: _confirm,
        hint: 'Repeat your password',
        isPassword: true,
        autofillHints: const [AutofillHints.newPassword],
        onSubmitted: _submit,
      ),
    ],
    button: AppButton(
      isBusy ? 'Creating account...' : 'Create account',
      block: true,
      onPressed: isBusy ? null : _submit,
    ),
    message: message,
    switchText: 'Already have an account?',
    switchLabel: 'Log in',
    onSwitch: () => openTab(AppTab.login),
  );
}
