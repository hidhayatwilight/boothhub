import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// Bayangan Tailwind (shadow-sm ... shadow-2xl) dan gaya neumorfik
/// yang dipakai di layar login/daftar.
abstract final class AppShadows {
  // Gaya A: bayangan sangat lembut dan menyebar, tanpa garis gelap.
  static const _a = Color(0x0A1B1C2E); // 4%
  static const _b = Color(0x0F1B1C2E); // 6%
  static const _c = Color(0x141B1C2E); // 8%

  static const sm = [BoxShadow(color: _a, offset: Offset(0, 2), blurRadius: 8)];
  static const md = [BoxShadow(color: _b, offset: Offset(0, 4), blurRadius: 16)];
  static const lg = [BoxShadow(color: _b, offset: Offset(0, 8), blurRadius: 24)];
  static const xl = [BoxShadow(color: _c, offset: Offset(0, 12), blurRadius: 32)];
  static const xxl = [BoxShadow(color: _c, offset: Offset(0, 16), blurRadius: 40)];

  // Gaya neumorfik lembut di layar masuk/daftar (sesuai desain Stitch).
  static const _neuDark = Color(0x73A3B1D6);
  static const _neuLight = Color(0xEBFFFFFF);
  static const _neuDarkSoft = Color(0x61AAB8DB);
  static const neuCard = [
    BoxShadow(color: _neuDark, offset: Offset(10, 10), blurRadius: 24),
    BoxShadow(color: _neuLight, offset: Offset(-8, -8), blurRadius: 20),
  ];
  static const neuInput = [
    BoxShadow(color: _neuDarkSoft, offset: Offset(6, 6), blurRadius: 14),
    BoxShadow(color: _neuLight, offset: Offset(-6, -6), blurRadius: 14),
  ];
  static const neuBtnPrimary = [BoxShadow(color: Color(0x7A2D5CEB), offset: Offset(0, 12), blurRadius: 24, spreadRadius: -6)];
  static const neuOrb = [
    BoxShadow(color: Color(0x599BAEE0), offset: Offset(12, 14), blurRadius: 28),
    BoxShadow(color: Color(0xCCFFFFFF), offset: Offset(-8, -8), blurRadius: 20),
  ];
}

/// Gradasi permukaan dari desain.
abstract final class AppGradients {
  static const neuSurface = LinearGradient(begin: Alignment(-0.6, -1), end: Alignment(0.6, 1), colors: [Color(0xFFF6F9FF), Color(0xFFE7EEFB)]);
  static const neuCard = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF8FAFF), Color(0xFFE6ECF8)]);
  static const neuInput = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF4F7FE), Color(0xFFE9EFFB)]);
  static const neuBtnPrimary = LinearGradient(colors: [Color(0xFF1E78FF), Color(0xFF3B52E8), Color(0xFF4A47D5)], stops: [0, 0.55, 1]);
  static const neuOrb = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xD9FFFFFF), Color(0x7AA8C0FF)]);

  /// Latar halaman UMKM/Pemilik: brand-mist di atas memudar ke surface.
  static const page = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE9EAFF), Color(0xFFF0F2FF), AppColors.surface]);
}
