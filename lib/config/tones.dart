/// The colours of a course, like the "tone-" classes of the website. HTML is
/// pink, CSS lavender, JavaScript peach, and anything else mint.
library;

import 'package:flutter/painting.dart';

import 'theme.dart';

enum Tone {
  html(AppColors.pink, AppColors.pinkDeep),
  css(AppColors.lavender, AppColors.lavenderDeep),
  javascript(AppColors.peach, AppColors.peachDeep),
  other(AppColors.mint, AppColors.mintDeep);

  const Tone(this.color, this.deep);

  final Color color;
  final Color deep;

  static Tone of(String? slug) => switch (slug) {
    'html' => html,
    'css' => css,
    'javascript' => javascript,
    _ => other,
  };
}

/// The icon of a course. The names are in widgets/app_icon.dart.
String courseIcon(String? slug) =>
    Tone.of(slug) == Tone.other ? 'courses' : slug!;
