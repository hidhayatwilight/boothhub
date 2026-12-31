import 'package:flutter/painting.dart';

/// Token warna BoothHub, disalin dari konfigurasi Tailwind desain Stitch.
/// Aplikasi hanya memakai tampilan terang.
abstract final class AppColors {
  // Brand
  static const brandIndigo = Color(0xFF3C38B8);
  static const brandPeriwinkle = Color(0xFF6360E8);
  static const brandLavender = Color(0xFF9C9AF4);
  static const brandMist = Color(0xFFE9EAFF);

  // Aksen
  static const accentYellow = Color(0xFFF59E0B);
  static const accentYellowContainer = Color(0xFFFEF3C7);
  static const onAccentYellowContainer = Color(0xFF78350F);
  static const accentPink = Color(0xFFEC4899);
  static const accentPinkContainer = Color(0xFFFCE7F3);
  static const onAccentPinkContainer = Color(0xFF831843);

  // Status
  static const success = Color(0xFF1B6E3A);
  static const onSuccess = Color(0xFFFFFFFF);
  static const successContainer = Color(0xFFE6F4EA);
  static const onSuccessContainer = Color(0xFF0F4D26);
  static const warning = Color(0xFF9A5B00);
  static const onWarning = Color(0xFFFFFFFF);
  static const warningContainer = Color(0xFFFEF3C7);
  static const onWarningContainer = Color(0xFF78350F);

  // Skema utama
  static const primary = Color(0xFF4A47D5);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primaryContainer = Color(0xFFE9EAFF);
  static const onPrimaryContainer = Color(0xFF1E1B6B);
  static const secondary = Color(0xFF6360E8);
  static const onSecondary = Color(0xFFFFFFFF);
  static const secondaryContainer = Color(0xFFDFE0FF);
  static const onSecondaryContainer = Color(0xFF24227A);
  static const tertiary = Color(0xFFEC4899);
  static const onTertiary = Color(0xFF222222);
  static const tertiaryContainer = Color(0xFFFCE7F3);
  static const onTertiaryContainer = Color(0xFF831843);
  static const error = Color(0xFFBA1A1A);
  static const onError = Color(0xFFFFFFFF);
  static const errorContainer = Color(0xFFFFDAD6);
  static const onErrorContainer = Color(0xFF93000A);
  static const background = Color(0xFFF7F8FF);
  static const onBackground = Color(0xFF1A1936);
  static const surface = Color(0xFFF7F8FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F2FF);
  static const surfaceContainer = Color(0xFFE9EAFF);
  static const surfaceContainerHigh = Color(0xFFDFE2F5);
  static const surfaceContainerHighest = Color(0xFFD5D9EE);
  static const onSurface = Color(0xFF1A1936);
  static const surfaceVariant = Color(0xFFE4E6F6);
  static const onSurfaceVariant = Color(0xFF2B2A4C);
  static const outline = Color(0xFF4A4969);
  static const outlineVariant = Color(0xFFDFE2F2);

  /// Garis kolom isian: cukup terlihat di atas kartu, tetap lembut.
  static const fieldBorder = Color(0xFFDFE2F2);

  /// Putih/hitam tetap (untuk teks di atas foto atau tombol berwarna).
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);
}
