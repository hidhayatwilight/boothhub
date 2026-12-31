import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// Gaya teks dari token tipografi desain Stitch: judul Red Hat Text, isi dan
/// label Instrument Sans, kode Source Code Pro.
abstract final class AppText {
  static const family = 'InstrumentSans';
  static const headFamily = 'RedHatText';
  static const monoFamily = 'SourceCodePro';

  static TextStyle _p(double size, double lineHeight, FontWeight w, [double ls = 0, String f = family]) => TextStyle(
        fontFamily: f,
        fontFamilyFallback: const [monoFamily],
        fontFeatures: f == family ? const [FontFeature.tabularFigures()] : null,
        fontSize: size,
        height: lineHeight / size,
        fontWeight: w,
        letterSpacing: ls,
        color: AppColors.onSurface,
        leadingDistribution: TextLeadingDistribution.even,
      );

  static final display = _p(28, 34, FontWeight.w700, -0.25, headFamily);
  static final headlineLg = _p(24, 30, FontWeight.w600, -0.2, headFamily);
  static final headlineMd = _p(20, 26, FontWeight.w600, -0.1, headFamily);
  static final titleMd = _p(16, 22, FontWeight.w600, 0, headFamily);

  /// `font-title text-label-lg`.
  static final titleSm = _p(14, 20, FontWeight.w600, 0.1, headFamily);
  static final bodyMd = _p(16, 24, FontWeight.w400);
  static final labelLg = _p(14, 20, FontWeight.w600, 0.1);
  static final labelSm = _p(13, 18, FontWeight.w500, 0.1);
  static final mono = _p(14, 20, FontWeight.w500, 0, monoFamily);

  static TextStyle px(double size, {double? lineHeight, FontWeight weight = FontWeight.w400, double letterSpacing = 0}) =>
      _p(size, lineHeight ?? size * 1.5, weight, letterSpacing);
}

extension TextStyleX on TextStyle {
  TextStyle c(Color color) => copyWith(color: color);
  TextStyle w(FontWeight weight) => copyWith(fontWeight: weight);
  TextStyle get mono => copyWith(fontFamily: AppText.monoFamily, letterSpacing: 0);
  TextStyle get head => copyWith(fontFamily: AppText.headFamily);
  TextStyle get medium => copyWith(fontWeight: FontWeight.w500);
  TextStyle get semibold => copyWith(fontWeight: FontWeight.w600);
  TextStyle get bold => copyWith(fontWeight: FontWeight.w700);
  TextStyle get extrabold => copyWith(fontWeight: FontWeight.w800);

  /// `tracking-tight` (-0.025em), `tracking-wide` (0.025em), `tracking-wider` (0.05em), `tracking-widest` (0.1em)
  TextStyle get trackingTight => copyWith(letterSpacing: -0.025 * (fontSize ?? 14));
  TextStyle get trackingWide => copyWith(letterSpacing: 0.025 * (fontSize ?? 14));
  TextStyle get trackingWider => copyWith(letterSpacing: 0.05 * (fontSize ?? 14));
  TextStyle get trackingWidest => copyWith(letterSpacing: 0.1 * (fontSize ?? 14));

  /// `leading-tight` (1.25), `leading-snug` (1.375), `leading-relaxed` (1.625)
  TextStyle get leadingTight => copyWith(height: 1.25);
  TextStyle get leadingSnug => copyWith(height: 1.375);
  TextStyle get leadingRelaxed => copyWith(height: 1.625);
  TextStyle lh(double px) => copyWith(height: px / (fontSize ?? 14));
}
