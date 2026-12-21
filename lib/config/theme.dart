/// Colours, corner sizes and fonts. They match frontend/css/base/tokens.css of
/// the website. Change the look of the whole app here.
library;

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const page = Color(0xFFC1F0DB);
  static const window = Color(0xFFFDF8F5);
  static const sand = Color(0xFFF4EBE7);
  static const sandDeep = Color(0xFFE8DBD5);
  static const white = Color(0xFFFFFFFF);

  static const ink = Color(0xFF14121A);
  static const text = Color(0xFF37323C);
  static const muted = Color(0xFF6B636B);
  static const placeholder = Color(0xFF776E76);

  // One pastel per course: base colour and a deeper shade for progress.
  static const pink = Color(0xFFF5C8C9);
  static const pinkDeep = Color(0xFFF0A0AB);
  static const lavender = Color(0xFFD6D1FE);
  static const lavenderDeep = Color(0xFFB4ABFB);
  static const peach = Color(0xFFFCDEB8);
  static const peachDeep = Color(0xFFF7BD7C);
  static const mint = Color(0xFFBDF0DA);
  static const mintDeep = Color(0xFF8BE0BD);

  // Chart series
  static const lessons = Color(0xFF8371F0);
  static const quizzes = Color(0xFFD9702C);
  static const practice = Color(0xFF1A9A6C);
  static const focus = lessons;

  static const codeBackground = Color(0xFF17141F);
  static const codePanel = Color(0xFF221E2D);
  static const codeBorder = Color(0xFF373145);
  static const codeText = Color(0xFFECE8F4);
  static const codeMuted = Color(0xFFA79FB8);

  static const success = Color(0xFF0F6B4A);
  static const successSoft = Color(0xFFD3F5E6);
  static const danger = Color(0xFFB3273C);
  static const dangerSoft = Color(0xFFFDE1E3);
  static const warning = Color(0xFF85510A);
  static const warningSoft = Color(0xFFFDEBD0);
}

abstract final class AppRadius {
  static const large = 28.0;
  static const normal = 20.0;
  static const small = 12.0;
}

/// The font of code. The tests have no internet, so they use a plain one.
TextStyle codeStyle({
  double size = 14,
  double height = 1.6,
  Color color = AppColors.codeText,
  FontWeight weight = FontWeight.w400,
}) {
  final style = TextStyle(
    fontWeight: weight,
    fontSize: size,
    height: height,
    color: color,
    letterSpacing: 0,
    // Show != and => exactly as typed.
    fontFeatures: const [
      FontFeature.disable('liga'),
      FontFeature.disable('calt'),
    ],
  );
  return _downloadFonts
      ? GoogleFonts.jetBrainsMono(textStyle: style)
      : style.copyWith(fontFamily: 'monospace');
}

/// The font family for one weight. Google Fonts has a family for each weight,
/// so a TextStyle with a weight of its own needs this too. Without it the
/// browser only smears the normal letters to make them look bold.
String? fontOf(FontWeight weight) =>
    _downloadFonts ? GoogleFonts.dmSans(fontWeight: weight).fontFamily : null;

bool _downloadFonts = true;

/// [downloadFonts] loads the fonts from Google Fonts. The tests turn it off.
ThemeData buildTheme({bool downloadFonts = true}) {
  _downloadFonts = downloadFonts;

  TextStyle font(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.text,
    double height = 1.55,
    double spacing = 0,
  }) {
    final style = TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );
    return downloadFonts ? GoogleFonts.dmSans(textStyle: style) : style;
  }

  const medium = FontWeight.w500;
  const ink = AppColors.ink;
  // The names of Material, the sizes of the website on a phone.
  final text = TextTheme(
    displayLarge: font(
      40,
      weight: medium,
      color: ink,
      height: 1.03,
      spacing: -1.4,
    ),
    displayMedium: font(
      38,
      weight: medium,
      color: ink,
      height: 1.1,
      spacing: -0.76,
    ),
    displaySmall: font(32, weight: medium, color: ink, height: 1.15),
    headlineLarge: font(
      32,
      weight: medium,
      color: ink,
      height: 1.1,
      spacing: -0.64,
    ),
    headlineMedium: font(
      26,
      weight: medium,
      color: ink,
      height: 1.1,
      spacing: -0.5,
    ),
    headlineSmall: font(23, weight: medium, color: ink, height: 1.2),
    titleLarge: font(20, weight: medium, color: ink, height: 1.2),
    titleMedium: font(16, weight: FontWeight.w600, color: ink, height: 1.2),
    titleSmall: font(14, weight: FontWeight.w600, color: ink),
    bodyLarge: font(16),
    bodyMedium: font(16),
    bodySmall: font(14, color: AppColors.muted),
    labelLarge: font(15, weight: FontWeight.w600, color: ink, height: 1.4),
    labelMedium: font(14, weight: FontWeight.w600, color: ink, height: 1.4),
    labelSmall: font(13, weight: FontWeight.w600, color: ink, height: 1.4),
  );

  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.small),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    visualDensity: VisualDensity.standard, // the same size in every browser
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.focus).copyWith(
      primary: ink,
      onPrimary: AppColors.white,
      surface: AppColors.window,
      onSurface: ink,
      error: AppColors.danger,
    ),
    scaffoldBackgroundColor: AppColors.window,
    canvasColor: AppColors.white,
    textTheme: text,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: ink,
      selectionColor: AppColors.lavenderDeep.withValues(alpha: 0.45),
      selectionHandleColor: AppColors.lessons,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      textStyle: font(13, weight: medium, color: AppColors.white, height: 1.4),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      isDense: true,
      fillColor: AppColors.white,
      hoverColor: Colors.transparent,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
      hintStyle: font(16, color: AppColors.placeholder),
      border: border(AppColors.sandDeep),
      enabledBorder: border(AppColors.sandDeep),
      disabledBorder: border(AppColors.sandDeep),
      focusedBorder: border(AppColors.focus, 2),
    ),
  );
}
