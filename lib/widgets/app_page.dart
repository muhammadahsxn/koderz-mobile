/// The frame of every page after the landing page: the scrolling content and
/// the bar at the bottom. The website turns its side bar into this bar on a
/// phone (css/responsive.css), with the same buttons in the same order.
library;

import 'package:material_ui/material_ui.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../navigation.dart';
import '../state/auth_controller.dart';
import 'app_icon.dart';
import 'user_avatar.dart';

class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.active, required this.children})
    : body = null,
      pinned = null,
      belowPinned = null;

  /// [pinned] stays at the top while [belowPinned] scrolls under it.
  const AppPage.pinned({
    super.key,
    required this.active,
    required this.children,
    required Widget this.pinned,
    required Widget this.belowPinned,
  }) : body = null;

  /// A page that fills the screen and does not scroll, such as the playground.
  const AppPage.fixed({super.key, required this.active, required this.body})
    : children = const [],
      pinned = null,
      belowPinned = null;

  final AppTab active;
  final List<Widget> children;
  final Widget? body;
  final Widget? pinned;
  final Widget? belowPinned;

  @override
  Widget build(BuildContext context) {
    final hasKeyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (body != null)
              Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, hasKeyboard ? 8 : 84),
                child: body,
              )
            else if (pinned != null)
              CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 28, 16, 0),
                    sliver: SliverList.list(children: children),
                  ),
                  PinnedHeaderSliver(
                    child: ColoredBox(
                      color: AppColors.window,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: pinned,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 116),
                    sliver: SliverToBoxAdapter(child: belowPinned),
                  ),
                ],
              )
            else
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 116),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            if (!hasKeyboard)
              Positioned(
                left: 10,
                right: 10,
                bottom: 10 + MediaQuery.paddingOf(context).bottom,
                // The output of student code is a web page inside the app.
                // Without this, it would take the taps on the bar.
                child: PointerInterceptor(child: _BottomBar(active: active)),
              ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.active});

  final AppTab active;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final profile = auth.profile;
    final size = ((MediaQuery.sizeOf(context).width - 36) / 8 - 3).clamp(
      26.0,
      42.0,
    );

    Widget button(AppTab tab, String label, Widget child) => Semantics(
      label: label,
      button: true,
      selected: tab == active,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Material(
          color: tab == active ? AppColors.ink : AppColors.white,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => openTab(tab),
            hoverColor: tab == active
                ? Colors.transparent
                : AppColors.sandDeep.withValues(alpha: 0.5),
            child: SizedBox.square(
              dimension: size,
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
    Widget iconButton(AppTab tab, String label, String icon) => button(
      tab,
      label,
      AppIcon(icon, color: tab == active ? AppColors.white : AppColors.ink),
    );

    final isMember = auth.isLoggedIn;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: const ShapeDecoration(
        color: AppColors.sand,
        shape: StadiumBorder(),
        shadows: [
          BoxShadow(
            color: Color(0x3814121A),
            blurRadius: 28,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        spacing: 3,
        children: [
          iconButton(AppTab.home, isMember ? 'Dashboard' : 'Home', 'home'),
          if (isMember) iconButton(AppTab.courses, 'Courses', 'courses'),
          iconButton(AppTab.play, 'Beeline game', 'play'),
          iconButton(AppTab.challenges, 'Challenges', 'challenges'),
          iconButton(AppTab.playground, 'Playground', 'playground'),
          if (isMember) iconButton(AppTab.quizzes, 'Quizzes', 'quizzes'),
          if (profile?.isAdmin ?? false)
            iconButton(AppTab.admin, 'Admin', 'admin'),
          const Spacer(),
          if (isMember && profile != null)
            Container(
              // The ring around the picture on the profile page
              decoration: active == AppTab.profile
                  ? const ShapeDecoration(
                      shape: CircleBorder(
                        side: BorderSide(
                          width: 2,
                          strokeAlign: BorderSide.strokeAlignOutside,
                        ),
                      ),
                    )
                  : null,
              child: button(
                AppTab.profile,
                'My profile',
                UserAvatar(profile: profile, size: size),
              ),
            )
          else ...[
            iconButton(AppTab.login, 'Log in', 'login'),
            iconButton(AppTab.signup, 'Sign up', 'signup'),
          ],
        ],
      ),
    );
  }
}

/// Large heading, with a grey line of text under it.
class PageHead extends StatelessWidget {
  const PageHead(this.title, {super.key, this.text, this.end});

  final String title;
  final String? text;

  /// Under the text, such as the number of stars.
  final Widget? end;

  @override
  Widget build(BuildContext context) {
    final text = this.text;
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
          ),
          if (text != null) ...[
            const SizedBox(height: 10),
            Text(text, style: const TextStyle(color: AppColors.muted)),
          ],
          if (end != null) ...[const SizedBox(height: 20), end!],
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.top = 32, this.bottom = 14});

  final String title;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: bottom),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

/// "Courses / HTML / Lists": the first parts can be tapped.
class Breadcrumb extends StatelessWidget {
  const Breadcrumb({super.key, required this.links, required this.current});

  final List<(String, VoidCallback)> links;
  final String current;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Text.rich(
      TextSpan(
        children: [
          for (final (label, onTap) in links) ...[
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: Semantics(
                link: true,
                child: InkWell(
                  onTap: onTap,
                  child: Text(
                    label,
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 14,
                      fontFamily: fontOf(FontWeight.w600),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            const TextSpan(text: ' / '),
          ],
          TextSpan(text: current),
        ],
      ),
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}

/// A white panel that says why there is nothing here.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.text,
    this.action,
  });

  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 56),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.normal),
    ),
    child: Column(
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          text,
          style: const TextStyle(color: AppColors.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 22),
        ?action,
      ],
    ),
  );
}
