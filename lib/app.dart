/// The MaterialApp: theme, the phone-sized frame on wide screens, and the first
/// screen, which depends on who is logged in.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config/theme.dart';
import 'navigation.dart';
import 'screens/auth/reset_password_screen.dart';
import 'screens/dashboard/dashboard_page.dart';
import 'screens/landing_page.dart';
import 'state/auth_controller.dart';

class KoderzApp extends StatelessWidget {
  const KoderzApp({super.key, required this.theme, this.home = const _Root()});

  final ThemeData theme;
  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Koderz',
    debugShowCheckedModeBanner: false,
    navigatorKey: home is _Root ? navigatorKey : null,
    navigatorObservers: [if (home is _Root) routeObserver],
    theme: theme,
    builder: (context, child) => _PhoneFrame(child: child!),
    home: home,
  );
}

class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  late final AuthController _auth;
  late bool _wasLoggedIn;
  late bool _wasRecovering;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthController>()..addListener(_authChanged);
    _wasLoggedIn = _auth.isLoggedIn;
    _wasRecovering = _auth.isRecovering;
    // The saved session was refused before this screen was ready.
    if (!_auth.isLoggedIn && _auth.notice != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => openTab(AppTab.login),
      );
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_authChanged);
    super.dispose();
  }

  /// After a login, logout or reset link, close everything that was open.
  void _authChanged() {
    if (_auth.isLoggedIn == _wasLoggedIn &&
        _auth.isRecovering == _wasRecovering) {
      return;
    }
    final loggedOut = _wasLoggedIn && !_auth.isLoggedIn;
    _wasLoggedIn = _auth.isLoggedIn;
    _wasRecovering = _auth.isRecovering;
    openTab(loggedOut ? AppTab.login : AppTab.home);
  }

  @override
  Widget build(BuildContext context) {
    final (isLoggedIn, isRecovering) = context.select(
      (AuthController c) => (c.isLoggedIn, c.isRecovering),
    );
    if (isLoggedIn && isRecovering) return const ResetPasswordScreen();
    return isLoggedIn ? const DashboardPage() : const LandingPage();
  }
}

/// In Chrome the window is much wider than a phone. Like the website, show a
/// cream window on a mint page. On a real phone the app fills the screen.
class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child});

  static const _maxWidth = 460.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isWide = media.size.width > _maxWidth + 60;
    final size = isWide ? Size(_maxWidth, media.size.height - 48) : media.size;
    // The widget tree stays the same for both sizes, so that resizing the
    // window does not restart the app.
    return ColoredBox(
      color: AppColors.page,
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(isWide ? AppRadius.large : 0),
            boxShadow: const [
              BoxShadow(
                color: Color(0x29266E50),
                blurRadius: 60,
                offset: Offset(0, 24),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(isWide ? AppRadius.large : 0),
            child: SizedBox.fromSize(
              size: size,
              // Screens ask for the size of the phone, not of the window.
              child: MediaQuery(
                data: media.copyWith(size: size),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
