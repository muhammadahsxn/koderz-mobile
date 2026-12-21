/// Opens screens. The buttons of the bottom bar are "tabs": they replace what
/// is open. Everything else opens on top, so the back button returns.
library;

import 'package:material_ui/material_ui.dart';

import 'screens/admin/admin_page.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/challenges/challenges_page.dart';
import 'screens/courses/courses_page.dart';
import 'screens/play/play_page.dart';
import 'screens/playground/playground_page.dart';
import 'screens/profile_page.dart';
import 'screens/quizzes/quizzes_page.dart';

enum AppTab {
  /// The first screen: the dashboard, or the landing page without a login.
  home,
  courses,
  play,
  challenges,
  playground,
  quizzes,
  admin,
  profile,
  login,
  signup,
}

final navigatorKey = GlobalKey<NavigatorState>();

/// Tells a screen when the one on top of it was closed, see PageLoader.
final routeObserver = RouteObserver<PageRoute<dynamic>>();

void openTab(AppTab tab) {
  final navigator = navigatorKey.currentState!;
  final page = switch (tab) {
    AppTab.home => null,
    AppTab.courses => const CoursesPage(),
    AppTab.play => const PlayPage(),
    AppTab.challenges => const ChallengesPage(),
    AppTab.playground => const PlaygroundPage(),
    AppTab.quizzes => const QuizzesPage(),
    AppTab.admin => const AdminPage(),
    AppTab.profile => const ProfilePage(),
    AppTab.login => const LoginScreen(),
    AppTab.signup => const SignupScreen(),
  };
  if (page == null) {
    navigator.popUntil((route) => route.isFirst);
  } else {
    // No animation, like switching between pages of the website.
    navigator.pushAndRemoveUntil(_instant(page), (route) => route.isFirst);
  }
}

Future<void> openPage(Widget page) => navigatorKey.currentState!.push<void>(
  MaterialPageRoute(builder: (_) => page),
);

/// For "next lesson" and "try again": back then skips the page that was open.
void replacePage(Widget page) =>
    navigatorKey.currentState!.pushReplacement<void, void>(_instant(page));

PageRoute<void> _instant(Widget page) => PageRouteBuilder(
  pageBuilder: (_, _, _) => page,
  transitionDuration: Duration.zero,
  reverseTransitionDuration: Duration.zero,
);
