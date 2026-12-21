/// Choose a new password. Only opens after the link in the email, see app.dart.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/auth_controller.dart';
import '../../utils/validators.dart';
import '../../widgets/app_button.dart';
import '../../widgets/form.dart';
import '../../widgets/toast.dart';
import 'auth_layout.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen>
    with FormSender {
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() => send(
    checkPassword(_password.text) ??
        (_password.text == _confirm.text ? null : 'Passwords do not match.'),
    () async {
      final auth = context.read<AuthController>();
      await auth.changePassword(_password.text);
      showToast('Password changed!');
      auth.finishRecovery();
      return null;
    },
  );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return AuthLayout(
      title: 'Choose a new password',
      subtitle: 'For ${auth.profile?.email ?? 'your account'}',
      fields: [
        LabeledField(
          label: 'New password',
          controller: _password,
          hint: 'Create a password',
          isPassword: true,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: (_) => setState(() {}),
        ),
        PasswordHint(_password.text),
        LabeledField(
          label: 'Confirm new password',
          controller: _confirm,
          hint: 'Repeat your password',
          isPassword: true,
          autofillHints: const [AutofillHints.newPassword],
          onSubmitted: _submit,
        ),
      ],
      button: AppButton(
        isBusy ? 'Saving...' : 'Save new password',
        block: true,
        onPressed: isBusy ? null : _submit,
      ),
      message: message,
      switchText: 'Back to',
      switchLabel: 'Log in',
      onSwitch: auth.logOut,
    );
  }
}
