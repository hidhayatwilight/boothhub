import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text.dart';

export 'package:material_symbols_icons/symbols.dart';

/// Lebar maksimum konten (`max-w-md` = 448px). Di web, layar dibatasi
/// selebar ini dan diletakkan di tengah; di HP lebarnya penuh.
const double kMaxContentWidth = 600;

/// Radius sesuai konfigurasi Tailwind desain (bukan bawaan Tailwind!):
/// rounded-sm 6, rounded 8, rounded-md 12, rounded-lg 16, rounded-xl 24,
/// rounded-2xl 16, rounded-3xl 24.
abstract final class Rad {
  static const double sm = 6, base = 8, md = 12, lg = 16, xl = 24, x2l = 16, x3l = 24, full = 9999;
}

abstract final class Img {
  static const logo = 'assets/images/logo.png';
  static const malam = 'assets/images/event_bazar_malam.jpg';
  static const kuliner = 'assets/images/event_kuliner.jpg';
  static const ramadan = 'assets/images/event_pasar_ramadan.jpg';
  static const bukti = 'assets/images/bukti_qris.jpg';
  static const eo = 'assets/images/logo_eo.jpg';
}

/// Ikon Material Symbols Outlined, sama dengan font ikon di desain.
/// Default desain: weight 400, FILL 0.
class Ic extends StatelessWidget {
  const Ic(this.icon, {super.key, this.size = 24, this.color, this.fill = false, this.weight = 400});

  final IconData icon;
  final double size;
  final Color? color;
  final bool fill;
  final double weight;

  @override
  Widget build(BuildContext context) => Icon(
        icon,
        size: size,
        color: color ?? DefaultTextStyle.of(context).style.color,
        fill: fill ? 1 : 0,
        weight: weight,
        opticalSize: 24,
      );
}

/// Area yang bisa diklik (kursor tangan di web). Tanpa efek riak Material;
/// saat ditekan elemen sedikit memudar dan mengecil agar terasa responsif.
class Tap extends StatefulWidget {
  const Tap({super.key, required this.child, this.onTap, this.behavior = HitTestBehavior.opaque});

  final Widget child;
  final VoidCallback? onTap;
  final HitTestBehavior behavior;

  @override
  State<Tap> createState() => _TapState();
}

class _TapState extends State<Tap> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: widget.behavior,
        onTap: widget.onTap,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        child: AnimatedOpacity(
          opacity: _down ? 0.72 : 1,
          duration: const Duration(milliseconds: 120),
          child: AnimatedScale(
            scale: _down ? 0.98 : 1,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

enum PillVariant { primary, outline, tonal, error, errorTonal, success, ghost, successTonal, neutral, warningTonal, putih }

/// Tombol pil (`rounded-full`) — varian primer, outline, tonal, dll.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    this.onTap,
    this.variant = PillVariant.primary,
    this.leading,
    this.trailing,
    this.minHeight = 48,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    this.expand = false,
    this.iconSize = 20,
    this.textStyle,
    this.gap = 8,
    this.radius = 9999,
    this.shadow,
  });

  final String label;
  final VoidCallback? onTap;
  final PillVariant variant;
  final IconData? leading;
  final IconData? trailing;
  final double minHeight;
  final EdgeInsets padding;
  final bool expand;
  final double iconSize;
  final TextStyle? textStyle;
  final double gap;
  final double radius;
  final List<BoxShadow>? shadow;

  @override
  Widget build(BuildContext context) {
    final (bg, fg0, border) = switch (variant) {
      PillVariant.primary => (AppColors.primary, AppColors.onPrimary, null),
      PillVariant.outline => (AppColors.surfaceContainerLowest, AppColors.onSurface, AppColors.outline),
      PillVariant.putih => (AppColors.surfaceContainerLowest, AppColors.onSurface, AppColors.outlineVariant),
      PillVariant.tonal => (AppColors.primaryContainer, AppColors.onPrimaryContainer, AppColors.outlineVariant),
      PillVariant.error => (AppColors.error, AppColors.onError, null),
      PillVariant.errorTonal => (AppColors.errorContainer, AppColors.onErrorContainer, AppColors.error.withValues(alpha: .25)),
      PillVariant.success => (AppColors.success, AppColors.onSuccess, null),
      PillVariant.ghost => (Colors.transparent, AppColors.primary, null),
      PillVariant.successTonal => (AppColors.successContainer, AppColors.onSuccessContainer, null),
      PillVariant.neutral => (AppColors.surfaceContainerLow, AppColors.onSurface, AppColors.outlineVariant),
      PillVariant.warningTonal => (AppColors.warningContainer, AppColors.onWarningContainer, null),
    };
    // Warna khusus pada [textStyle] ikut dipakai ikon.
    final khusus = textStyle?.color;
    final fg = khusus == null || khusus == AppColors.onSurface ? fg0 : khusus;
    final style = (textStyle ?? AppText.labelLg.semibold).c(fg);
    final row = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leading != null) ...[Ic(leading!, size: iconSize, color: fg), SizedBox(width: gap)],
        Flexible(child: Text(label, style: style, textAlign: TextAlign.center)),
        if (trailing != null) ...[SizedBox(width: gap), Ic(trailing!, size: iconSize, color: fg)],
      ],
    );
    return Tap(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: minHeight),
        width: expand ? double.infinity : null,
        padding: padding,
        alignment: expand ? Alignment.center : null,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(radius),
          border: border == null ? null : Border.all(color: border),
          boxShadow: shadow,
        ),
        child: row,
      ),
    );
  }
}

/// Badge status kecil (`px-2.5 py-1 rounded-md ... text-label-sm font-semibold`).
class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key, required this.bg, required this.fg, this.radius = Rad.md, this.icon, this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4), this.style, this.border});

  final String label;
  final Color bg;
  final Color fg;
  final double radius;
  final IconData? icon;
  final EdgeInsets padding;
  final TextStyle? style;
  final Color? border;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(radius),
          border: border == null ? null : Border.all(color: border!),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Ic(icon!, size: 14, color: fg), const SizedBox(width: 4)],
          Flexible(child: Text(label, style: (style ?? AppText.labelSm.semibold).c(fg))),
        ]),
      );
}

/// Kotak dengan latar, garis tepi, sudut, dan bayangan (pengganti `div` bergaya Tailwind).
class Box extends StatelessWidget {
  const Box({
    super.key,
    this.child,
    this.color,
    this.gradient,
    this.radius = 0,
    this.borderRadius,
    this.border,
    this.borderWidth = 1,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.shadow,
    this.clip = false,
    this.alignment,
    this.constraints,
    this.customBorder,
  });

  final Widget? child;
  final Color? color;
  final Gradient? gradient;
  final double radius;
  final BorderRadius? borderRadius;
  final Color? border;
  final double borderWidth;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final List<BoxShadow>? shadow;
  final bool clip;
  final AlignmentGeometry? alignment;
  final BoxConstraints? constraints;
  final BoxBorder? customBorder;

  @override
  Widget build(BuildContext context) {
    final br = borderRadius ?? BorderRadius.circular(radius);
    final garis = customBorder ?? (border == null ? null : Border.all(color: border!, width: borderWidth));
    return Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      alignment: alignment,
      constraints: constraints,
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: color,
        gradient: gradient,
        borderRadius: br,
        border: clip ? null : garis,
        boxShadow: shadow,
      ),
      // Isi yang dipotong tidak boleh menutupi garis tepinya.
      foregroundDecoration: clip && garis != null ? BoxDecoration(borderRadius: br, border: garis) : null,
      child: child,
    );
  }
}

/// Gambar dari aset dengan sudut membulat (`object-cover`).
class RoundedImage extends StatelessWidget {
  const RoundedImage(this.asset, {super.key, this.width, this.height, this.radius = 0, this.borderRadius, this.fit = BoxFit.cover});

  final String asset;
  final double? width;
  final double? height;
  final double radius;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: borderRadius ?? BorderRadius.circular(radius),
        child: AppImage(asset, width: width, height: height, fit: fit),
      );
}

/// Foto dari pengguna (belum atau sudah terkirim), bukan gambar bawaan.
bool berkasAsli(String s) => s.startsWith('data:') || s.startsWith('https:') || s.startsWith('berkas:');

/// Gambar dari aset bawaan, foto pilihan pengguna (`data:` base64), foto di
/// server (`https:`), atau berkas pribadi di server (`berkas:`).
class AppImage extends StatelessWidget {
  const AppImage(this.src, {super.key, this.width, this.height, this.fit = BoxFit.cover, this.alignment = Alignment.center});
  final String src;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;

  static final _cache = <String, Uint8List>{};

  /// Pengambil berkas pribadi, diisi saat aplikasi tersambung ke server.
  static Future<Uint8List> Function(String alamat)? pengunduh;
  static final _unduhan = <String, Future<Uint8List>>{};

  Widget _kotak(IconData? i) => Container(width: width, height: height, color: AppColors.surfaceContainer, alignment: Alignment.center, child: i == null ? null : Icon(i, size: 20, color: AppColors.outline));

  @override
  Widget build(BuildContext context) {
    if (src.startsWith('data:')) {
      final bytes = _cache.putIfAbsent(src, () => base64Decode(src.substring(src.indexOf(',') + 1)));
      return Image.memory(bytes, width: width, height: height, fit: fit, alignment: alignment, gaplessPlayback: true);
    }
    if (src.startsWith('https:')) {
      return Image.network(src, width: width, height: height, fit: fit, alignment: alignment, gaplessPlayback: true, filterQuality: FilterQuality.medium, errorBuilder: (_, _, _) => _kotak(Icons.image_not_supported_outlined), frameBuilder: (_, x, n, langsung) => langsung || n != null ? x : _kotak(null));
    }
    if (src.startsWith('berkas:')) {
      return FutureBuilder(
        future: _unduhan[src] ??= pengunduh!(src).catchError((Object e) {
          _unduhan.remove(src);
          throw e;
        }),
        builder: (_, s) => s.hasData ? Image.memory(s.data!, width: width, height: height, fit: fit, alignment: alignment, gaplessPlayback: true) : _kotak(s.hasError ? Icons.image_not_supported_outlined : null),
      );
    }
    return Image.asset(src, width: width, height: height, fit: fit, alignment: alignment, filterQuality: FilterQuality.medium);
  }
}

/// Garis pemisah horizontal 1px.
class Hairline extends StatelessWidget {
  const Hairline({super.key, this.color = AppColors.outlineVariant, this.thickness = 1});
  final Color color;
  final double thickness;
  @override
  Widget build(BuildContext context) => Container(height: thickness, color: color);
}

/// Garis putus-putus horizontal (`border-dashed`).
class DashedLine extends StatelessWidget {
  const DashedLine({super.key, this.color = AppColors.outlineVariant, this.dash = 4, this.gap = 3, this.thickness = 1});
  final Color color;
  final double dash;
  final double gap;
  final double thickness;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: thickness,
        width: double.infinity,
        child: CustomPaint(painter: _DashPainter(color, dash, gap, thickness)),
      );
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color, this.dash, this.gap, this.t);
  final Color color;
  final double dash, gap, t;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = t;
    for (double x = 0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, t / 2), Offset((x + dash).clamp(0, size.width), t / 2), p);
    }
  }

  @override
  bool shouldRepaint(covariant _DashPainter old) => old.color != color;
}

/// Kotak dengan garis tepi putus-putus dan sudut membulat.
class DashedBox extends StatelessWidget {
  const DashedBox({super.key, required this.child, this.color = AppColors.outlineVariant, this.radius = 12, this.fill, this.padding, this.strokeWidth = 1, this.dash = 6, this.gap = 4});
  final Widget child;
  final Color color;
  final double radius;
  final Color? fill;
  final EdgeInsetsGeometry? padding;
  final double strokeWidth;
  final double dash;
  final double gap;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _DashedRRectPainter(color, radius, fill, strokeWidth, dash, gap),
        child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
      );
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter(this.color, this.radius, this.fill, this.sw, this.dash, this.gap);
  final Color color;
  final double radius;
  final Color? fill;
  final double sw, dash, gap;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)).deflate(sw / 2);
    if (fill != null) canvas.drawRRect(rr, Paint()..color = fill!);
    final path = Path()..addRRect(rr);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw;
    for (final m in path.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + dash), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter old) => false;
}

/// Bola dekoratif neumorfik (`.neu-orb`).
class NeuOrb extends StatelessWidget {
  const NeuOrb({super.key, required this.size, this.opacity = 1});
  final double size;
  final double opacity;
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: opacity,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppGradients.neuOrb, boxShadow: AppShadows.neuOrb),
        ),
      );
}

/// Kartu neumorfik (`.neu-card`).
class NeuCard extends StatelessWidget {
  const NeuCard({super.key, required this.child, this.size, this.radius = 16, this.padding, this.onTap});
  final Widget child;
  final double? size;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          padding: padding,
          alignment: size == null ? null : Alignment.center,
          decoration: BoxDecoration(
            gradient: AppGradients.neuCard,
            borderRadius: BorderRadius.circular(radius),
            boxShadow: AppShadows.neuCard,
          ),
          child: child,
        ),
      );
}

/// Ikon SVG dari string (logo Google, Facebook, QR contoh).
class Svg extends StatelessWidget {
  const Svg(this.data, {super.key, this.width, this.height});
  final String data;
  final double? width;
  final double? height;
  @override
  Widget build(BuildContext context) => SvgPicture.string(data, width: width, height: height);
}

abstract final class BrandSvg {
  static const google =
      '<svg viewBox="0 0 24 24"><path fill="#EA4335" d="M12 5c1.6 0 3 .6 4.1 1.6l3.1-3.1C17.3 1.7 14.8 1 12 1 7.4 1 3.5 3.6 1.6 7.4l3.7 2.8C6.2 7.2 8.9 5 12 5z"/><path fill="#4285F4" d="M23.5 12.3c0-.8-.1-1.6-.2-2.3H12v4.5h6.5c-.3 1.5-1.1 2.8-2.4 3.6l3.7 2.9c2.2-2 3.7-5 3.7-8.7z"/><path fill="#FBBC05" d="M5.3 14.8c-.2-.8-.4-1.8-.4-2.8s.2-2 .4-2.8L1.6 6.4C.6 8.1 0 10 0 12s.6 3.9 1.6 5.6l3.7-2.8z"/><path fill="#34A853" d="M12 23c3.2 0 6-1.1 8-3l-3.7-2.9c-1.1.7-2.5 1.2-4.3 1.2-3.1 0-5.8-2.1-6.7-5l-3.7 2.9C3.5 20.4 7.4 23 12 23z"/></svg>';
  static const facebook =
      '<svg viewBox="0 0 24 24"><path fill="#1877F2" d="M24 12.1C24 5.4 18.6 0 12 0S0 5.4 0 12.1C0 18.1 4.4 23.1 10.1 24v-8.4H7.1v-3.5h3V9.4c0-3 1.8-4.7 4.5-4.7 1.3 0 2.7.2 2.7.2v3h-1.5c-1.5 0-2 .9-2 1.9v2.3h3.4l-.5 3.5h-2.9V24C19.6 23.1 24 18.1 24 12.1z"/></svg>';
}

/// Pesan singkat di bawah layar: hasil sebuah aksi atau galatnya.
void showInfo(BuildContext context, String message) {
  final width = MediaQuery.sizeOf(context).width;
  final side = width > 432 ? (width - 400) / 2 : 16.0;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message, textAlign: TextAlign.center, style: AppText.labelLg.c(Colors.white)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF1A1936),
      // Di atas navigasi bawah, supaya tombolnya tetap bisa dipencet.
      margin: EdgeInsets.fromLTRB(side, 0, side, 96),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rad.lg)),
    ));
}
