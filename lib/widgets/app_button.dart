/// The round buttons of the website (.btn in css/components/forms.css).
library;

import 'package:material_ui/material_ui.dart';

import '../config/theme.dart';

enum ButtonKind {
  primary(AppColors.ink, AppColors.white, AppColors.ink),
  outline(AppColors.white, AppColors.ink, AppColors.sandDeep),
  mint(AppColors.mint, AppColors.ink, AppColors.mint),
  ghostDark(Colors.transparent, AppColors.codeText, AppColors.codeBorder),
  danger(AppColors.dangerSoft, AppColors.danger, AppColors.dangerSoft),
  success(AppColors.successSoft, AppColors.success, AppColors.successSoft);

  const ButtonKind(this.background, this.foreground, this.border);

  final Color background;
  final Color foreground;
  final Color border;
}

class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.kind = ButtonKind.primary,
    this.small = false,
    this.block = false,
  });

  final String label;

  /// Null makes the button grey and inactive.
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final bool small;

  /// As wide as the space allows.
  final bool block;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Opacity(
      opacity: onPressed == null ? 0.55 : 1,
      child: TextButton(
        onPressed: onPressed,
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(
            Size(block ? double.infinity : 0, small ? 38 : 46),
          ),
          padding: WidgetStatePropertyAll(
            EdgeInsets.symmetric(
              horizontal: small ? 16 : 22,
              vertical: small ? 6 : 10,
            ),
          ),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          side: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? const BorderSide(color: AppColors.focus, width: 3)
                : BorderSide(color: kind.border),
          ),
          backgroundColor: WidgetStatePropertyAll(kind.background),
          foregroundColor: WidgetStatePropertyAll(kind.foreground),
          overlayColor: WidgetStatePropertyAll(
            kind.foreground.withValues(alpha: 0.08),
          ),
          textStyle: WidgetStatePropertyAll(
            small ? text.labelMedium : text.labelLarge,
          ),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

/// Buttons next to each other, on a new line when there is no space.
class ButtonRow extends StatelessWidget {
  const ButtonRow(this.children, {super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 8, runSpacing: 8, children: children);
}

/// Bold text that opens something, such as "Create an account".
class TextLink extends StatelessWidget {
  const TextLink(this.label, {super.key, required this.onTap, this.size = 15});

  final String label;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Text(
        label,
        style: TextStyle(
          color: AppColors.ink,
          fontSize: size,
          fontFamily: fontOf(FontWeight.w600),
          fontWeight: FontWeight.w600,
          decoration: TextDecoration.underline,
        ),
      ),
    ),
  );
}
