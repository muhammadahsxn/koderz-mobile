/// What the login, signup and password screens share.
library;

import 'package:material_ui/material_ui.dart';

import '../../config/theme.dart';
import '../../navigation.dart';
import '../../services/auth_service.dart';
import '../../utils/validators.dart';
import '../../widgets/app_button.dart';
import '../../widgets/form.dart';

class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.fields,
    required this.button,
    required this.message,
    required this.switchText,
    required this.switchLabel,
    required this.onSwitch,
  });

  final String title;
  final String subtitle;
  final List<Widget> fields;
  final Widget button;
  final FormMessage? message;
  final String switchText;
  final String switchLabel;
  final VoidCallback onSwitch;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, space) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: space.maxHeight - 56),
              child: Column(
                // The logo at the top, the form in the middle.
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: () => openTab(AppTab.home),
                      child: const Logo(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.displayMedium,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          subtitle,
                          style: const TextStyle(color: AppColors.muted),
                        ),
                        const SizedBox(height: 24),
                        AutofillGroup(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 10,
                            children: fields,
                          ),
                        ),
                        const SizedBox(height: 18),
                        button,
                        const SizedBox(height: 12),
                        FormStatus(message),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 5,
                          children: [
                            Text(
                              switchText,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 15,
                              ),
                            ),
                            TextLink(switchLabel, onTap: onSwitch),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox.shrink(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sends a form, and remembers whether it is busy and what it has to say.
mixin FormSender<T extends StatefulWidget> on State<T> {
  bool isBusy = false;
  FormMessage? message;

  /// [problem] is what is wrong with the form, or null. [action] does the work
  /// and may return a message.
  Future<void> send(
    String? problem,
    Future<FormMessage?> Function() action,
  ) async {
    if (isBusy) return;
    if (problem != null) {
      setState(() => message = FormMessage.error(problem));
      return;
    }
    setState(() {
      isBusy = true;
      message = null;
    });
    FormMessage? result;
    try {
      result = await action();
    } on AuthFailure catch (error) {
      result = FormMessage.error(error.message);
    } catch (error) {
      debugPrint('The form could not be sent: $error');
      result = const FormMessage.error(
        'Something went wrong. Please try again.',
      );
    }
    if (!mounted) return;
    setState(() {
      isBusy = false;
      message = result;
    });
  }
}

/// The rule for a new password, which turns green when the password follows it.
class PasswordHint extends StatelessWidget {
  const PasswordHint(this.password, {super.key});

  final String password;

  @override
  Widget build(BuildContext context) {
    final problem = checkPassword(password);
    final isOk = password.isNotEmpty && problem == null;
    return Text(
      password.isEmpty
          ? 'At least 8 characters, with a letter and a number.'
          : problem ?? 'Strong enough ✓',
      style: TextStyle(
        color: isOk ? AppColors.success : AppColors.muted,
        fontSize: 13,
      ),
    );
  }
}
