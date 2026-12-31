import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../theme/app_colors.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text.dart';
import 'common.dart';

export '../data/models.dart';
export '../data/store.dart';
export '../theme/app_colors.dart';
export '../theme/app_shadows.dart';
export '../theme/app_text.dart';
export 'common.dart';
export 'form.dart';
export 'motion.dart';
export 'page.dart';

/// Kolom dan baris dengan jarak, padanan `flex flex-col gap-n` / `flex gap-n`.
Widget col(List<Widget> c, {double g = 8, bool stretch = true, bool center = false, bool min = false}) => Column(
      spacing: g,
      mainAxisSize: min ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: center ? CrossAxisAlignment.center : (stretch ? CrossAxisAlignment.stretch : CrossAxisAlignment.start),
      children: c,
    );
Widget row(List<Widget> c, {double g = 8, bool jb = false, bool top = false, bool min = false, bool tengah = false}) => Row(
      spacing: g,
      mainAxisSize: min ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: jb ? MainAxisAlignment.spaceBetween : (tengah ? MainAxisAlignment.center : MainAxisAlignment.start),
      crossAxisAlignment: top ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: _lentur(c, jb, min),
    );

/// Agar baris tidak meluber di layar sempit atau huruf besar, satu isi boleh
/// menyusut: yang pertama pada baris renggang, teks terakhir pada baris rapat.
List<Widget> _lentur(List<Widget> c, bool jb, bool min) {
  if (!(jb || min) || c.isEmpty || c.any((w) => w is Flexible || w is Spacer)) return c;
  final i = jb ? 0 : c.lastIndexWhere((w) => w is Text);
  return i < 0 ? c : [...c.take(i), Flexible(child: c[i]), ...c.skip(i + 1)];
}

/// Warna teks sekunder.
const redup = AppColors.onSurfaceVariant;
Text teks(String s, TextStyle st, {Color? c, TextAlign? a, int? max}) => Text(s, style: c == null ? st : st.c(c), textAlign: a, maxLines: max, overflow: max == null ? null : TextOverflow.ellipsis);

/// Teks campuran: bagian di antara tanda * ditebalkan.
Widget teksTebal(String s, TextStyle st, {TextAlign? a, Color? tebal}) {
  final b = s.split('*');
  return Text.rich(TextSpan(style: st, children: [for (var i = 0; i < b.length; i++) TextSpan(text: b[i], style: i.isOdd ? AppText.labelLg.copyWith(fontSize: st.fontSize, color: tebal ?? st.color) : null)]), textAlign: a);
}

class Kartu extends StatelessWidget {
  const Kartu(this.children, {super.key, this.gap = 12, this.padding = const EdgeInsets.all(16), this.radius = Rad.lg, this.color = AppColors.surfaceContainerLowest, this.border = AppColors.outlineVariant, this.borderWidth = 1, this.shadow, this.onTap});
  final List<Widget> children;
  final double gap, radius, borderWidth;
  final EdgeInsets padding;
  final Color color, border;
  final List<BoxShadow>? shadow;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Tap(onTap: onTap, child: Box(radius: radius, color: color, border: border, borderWidth: borderWidth, shadow: shadow, padding: padding, child: col(children, g: gap, min: true)));
}

/// Tombol ikon bulat 40px.
class IkonBulat extends StatelessWidget {
  const IkonBulat(this.icon, {super.key, this.onTap, this.bg = AppColors.surfaceContainerLow, this.fg = AppColors.onSurface, this.size = 40, this.icon2 = 20, this.border, this.radius = 999, this.shadow, this.titik = false, this.isi = false, this.titikWarna = AppColors.primary, this.label});
  final IconData icon;
  final VoidCallback? onTap;
  final Color bg, fg;
  final double size, icon2, radius;
  final Color? border;
  final List<BoxShadow>? shadow;
  final bool titik, isi;
  final Color titikWarna;
  final String? label;
  @override
  Widget build(BuildContext context) => Semantics(
        button: onTap != null,
        label: label,
        child: Tap(
          onTap: onTap,
          child: Stack(clipBehavior: Clip.none, children: [
            Box(width: size, height: size, radius: radius, color: bg, border: border, shadow: shadow, alignment: Alignment.center, child: Ic(icon, size: icon2, color: fg, fill: isi)),
            if (titik) Positioned(top: 8, right: 8, child: Box(width: 12, height: 12, radius: 9, color: titikWarna, border: AppColors.surfaceContainerLowest, borderWidth: 2)),
          ]),
        ),
      );
}

/// Chip kecil (`px-2.5 py-0.5 rounded-full text-label-sm`).
class Chipi extends StatelessWidget {
  const Chipi(this.t, {super.key, this.bg = AppColors.primaryContainer, this.fg = AppColors.onPrimaryContainer, this.icon, this.border, this.px = 10, this.py = 2, this.iconSize = 14, this.isi = false, this.style, this.dot});
  final String t;
  final Color bg, fg;
  final IconData? icon;
  final Color? border, dot;
  final double px, py, iconSize;
  final bool isi;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => Box(
        color: bg,
        border: border,
        radius: 999,
        padding: EdgeInsets.symmetric(horizontal: px, vertical: py),
        child: row([
          if (dot != null) Box(width: 8, height: 8, radius: 9, color: dot),
          if (icon != null) Ic(icon!, size: iconSize, color: fg, fill: isi),
          Flexible(child: teks(t, (style ?? AppText.labelSm), c: fg)),
        ], g: 4, min: true),
      );

  factory Chipi.sukses(String t, {IconData? icon}) => Chipi(t, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer, icon: icon);
  factory Chipi.awas(String t, {IconData? icon}) => Chipi(t, bg: AppColors.warningContainer, fg: AppColors.onWarningContainer, icon: icon);
  factory Chipi.salah(String t, {IconData? icon}) => Chipi(t, bg: AppColors.errorContainer, fg: AppColors.onErrorContainer, icon: icon);
  factory Chipi.netral(String t, {IconData? icon}) => Chipi(t, bg: AppColors.surfaceContainerHigh, fg: AppColors.onSurfaceVariant, icon: icon);
}

/// Pil penyaring 36px yang berubah warna halus saat dipilih.
class Saring extends StatelessWidget {
  const Saring(this.t, this.aktif, this.onTap, {super.key, this.icon, this.bg = AppColors.surfaceContainerLow, this.minHeight = 36, this.px = 16});
  final String t;
  final bool aktif;
  final VoidCallback onTap;
  final IconData? icon;
  final Color bg;
  final double minHeight, px;
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          constraints: BoxConstraints(minHeight: minHeight),
          padding: EdgeInsets.symmetric(horizontal: px, vertical: 6),
          decoration: BoxDecoration(color: aktif ? AppColors.primary : bg, borderRadius: BorderRadius.circular(99), border: Border.all(color: aktif ? AppColors.primary : AppColors.outlineVariant)),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: row([
              if (icon != null) Ic(icon!, size: 16, color: aktif ? AppColors.onPrimary : AppColors.onSurface),
              Flexible(child: teks(t, AppText.labelSm, c: aktif ? AppColors.onPrimary : AppColors.onSurface, a: TextAlign.center)),
            ], g: 6, min: true),
          ),
        ),
      );
}

/// Baris pil penyaring yang bisa digeser.
Widget barisSaring(List<String> isi, int aktif, ValueChanged<int> pilih, {double pad = 16, Color bg = AppColors.surfaceContainerLow}) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: pad),
      child: row([for (var i = 0; i < isi.length; i++) Saring(isi[i], i == aktif, () => pilih(i), bg: bg)], g: 6, min: true),
    );

/// Baris label – nilai.
Widget info(String k, String v, {TextStyle? ks, TextStyle? vs, Color? warna}) => row([
      Text(k, style: ks ?? AppText.bodyMd.c(redup)),
      Flexible(child: Text(v, textAlign: TextAlign.right, style: (vs ?? AppText.labelLg).c(warna ?? (vs?.color ?? AppColors.onSurface)))),
    ], jb: true, top: true, g: 12);

/// Kepala halaman. [putih] untuk layar formulir, selain itu brand mist.
class Kepala extends StatelessWidget {
  const Kepala(this.judul, {super.key, this.sub, this.kembali, this.aksi, this.putih = false, this.kotak = false, this.bawah, this.gayaJudul});
  final String judul;
  final String? sub;
  final VoidCallback? kembali;
  final Widget? aksi;
  final bool putih, kotak;
  final Widget? bawah;
  final TextStyle? gayaJudul;
  @override
  Widget build(BuildContext context) => Box(
        color: putih ? AppColors.surfaceContainerLowest : AppColors.brandMist,
        customBorder: const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
        child: col([
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: row([
              if (kembali != null) IkonBulat(Symbols.arrow_back, onTap: kembali, label: 'Kembali', bg: putih ? AppColors.surfaceContainerLow : AppColors.surfaceContainerLowest, border: putih ? null : AppColors.outlineVariant, radius: kotak ? 24 : 99),
              Expanded(child: col([teks(judul, gayaJudul ?? AppText.titleMd, max: 1), if (sub != null) teks(sub!, AppText.labelSm, c: redup, max: 1)], g: 0, min: true)),
              ?aksi,
            ]),
          ),
          ?bawah,
        ], g: 0, min: true),
      );
}

/// Buka/tutup halus dengan tombol "Lihat selengkapnya".
class Lipat extends StatefulWidget {
  const Lipat({super.key, required this.child, this.buka = 'Tutup', this.tutup = 'Lihat selengkapnya', this.garis = AppColors.outlineVariant, this.kepala, this.awal = false});
  final Widget child;
  final String buka, tutup;
  final Color garis;
  final Widget Function(bool terbuka)? kepala;
  final bool awal;
  @override
  State<Lipat> createState() => _LipatState();
}

class _LipatState extends State<Lipat> {
  late bool _b = widget.awal;
  @override
  Widget build(BuildContext context) => col([
        Tap(
          onTap: () => setState(() => _b = !_b),
          child: Box(
            customBorder: widget.kepala != null ? null : Border(top: BorderSide(color: widget.garis)),
            padding: widget.kepala != null ? null : const EdgeInsets.only(top: 8),
            child: row([
              Expanded(child: widget.kepala?.call(_b) ?? teks(_b ? widget.buka : widget.tutup, AppText.labelSm, c: AppColors.primary)),
              AnimatedRotation(turns: _b ? .5 : 0, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic, child: const Ic(Symbols.keyboard_arrow_down, size: 20, color: AppColors.primary)),
            ]),
          ),
        ),
        Buka(_b, widget.child),
      ], g: 0, min: true);
}

/// Tampil/sembunyi halus (tinggi + pudar).
class Buka extends StatelessWidget {
  const Buka(this.tampil, this.child, {super.key});
  final bool tampil;
  final Widget child;
  @override
  Widget build(BuildContext context) => ClipRect(
        child: AnimatedAlign(
          alignment: Alignment.topCenter,
          heightFactor: tampil ? 1 : 0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(opacity: tampil ? 1 : 0, duration: const Duration(milliseconds: 220), child: IgnorePointer(ignoring: !tampil, child: child)),
        ),
      );
}

/// Lembar bawah bergaya desain (`rounded-t-2xl`).
Future<T?> bukaLembar<T>(BuildContext context, {String? judul, IconData? ikon, required List<Widget> Function(BuildContext, StateSetter) isi, double gap = 16}) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .42),
      constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
          child: Box(
            color: AppColors.surfaceContainerLowest,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            clip: true,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              child: SafeArea(
                top: false,
                child: col([
                  Center(child: Box(width: 40, height: 4, radius: 9, color: AppColors.outlineVariant)),
                  if (judul != null)
                    Box(
                      customBorder: const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: row([
                        if (ikon != null) Ic(ikon, size: 22, color: AppColors.primary),
                        Expanded(child: teks(judul, AppText.titleMd)),
                        IkonBulat(Symbols.close, onTap: () => Navigator.pop(c), label: 'Tutup'),
                      ]),
                    ),
                  ...isi(c, set),
                ], g: gap, min: true),
              ),
            ),
          ),
        ),
      ),
    );

/// Dialog tengah dengan animasi membesar halus.
Future<T?> bukaDialog<T>(BuildContext context, {required List<Widget> Function(BuildContext, StateSetter) isi, double gap = 14, EdgeInsets padding = const EdgeInsets.all(20)}) => showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup',
      barrierColor: Colors.black.withValues(alpha: .45),
      transitionDuration: const Duration(milliseconds: 240),
      transitionBuilder: (_, a, _, child) {
        final v = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(opacity: v, child: ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(v), child: child));
      },
      pageBuilder: (c, _, _) => SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(c).bottom),
            child: Material(
              type: MaterialType.transparency,
              child: Box(
                constraints: const BoxConstraints(maxWidth: 400),
                color: AppColors.surfaceContainerLowest,
                radius: Rad.lg,
                border: AppColors.outlineVariant,
                shadow: AppShadows.xl,
                clip: true,
                child: SingleChildScrollView(padding: padding, child: StatefulBuilder(builder: (c, set) => col(isi(c, set), g: gap, min: true))),
              ),
            ),
          ),
        ),
      ),
    );

/// Tanya ya/tidak. Mengembalikan true bila disetujui.
Future<bool> tanya(BuildContext context, String judul, String isi, {String ya = 'Ya, lanjutkan', String tidak = 'Kembali', bool bahaya = false, IconData? ikon}) async =>
    await bukaDialog<bool>(context, isi: (c, _) => [
      Center(child: Box(width: 48, height: 48, radius: 99, alignment: Alignment.center, color: bahaya ? AppColors.errorContainer : AppColors.primaryContainer, child: Ic(ikon ?? (bahaya ? Symbols.warning : Symbols.help), size: 24, color: bahaya ? AppColors.onErrorContainer : AppColors.primary))),
      teks(judul, AppText.titleMd, a: TextAlign.center),
      teks(isi, AppText.bodyMd, c: redup, a: TextAlign.center),
      PillButton(label: ya, expand: true, variant: bahaya ? PillVariant.error : PillVariant.primary, onTap: () => Navigator.pop(c, true)),
      PillButton(label: tidak, expand: true, variant: PillVariant.neutral, onTap: () => Navigator.pop(c, false)),
    ]) ??
    false;

/// Meminta alasan/catatan. null bila dibatalkan.
Future<String?> mintaTeks(BuildContext context, String judul, {String ket = '', String hint = '', String ya = 'Kirim', bool bahaya = false, String awal = '', List<String> cepat = const [], bool wajib = true}) {
  final c0 = TextEditingController(text: awal);
  String? salah;
  return bukaLembar<String>(context, judul: judul, isi: (c, set) => [
        if (ket.isNotEmpty) teks(ket, AppText.bodyMd, c: redup),
        if (cepat.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: [for (final x in cepat) Saring(x, c0.text == x, () => set(() => c0.text = x))]),
        Isian(controller: c0, hint: hint, maxLines: 3),
        if (salah != null) teks(salah!, AppText.labelSm, c: AppColors.error),
        PillButton(label: ya, expand: true, variant: bahaya ? PillVariant.error : PillVariant.primary, onTap: () {
          if (wajib && c0.text.trim().isEmpty) return set(() => salah = 'Tulis dulu sebelum mengirim.');
          Navigator.pop(c, c0.text.trim());
        }),
      ]);
}

/// Kolom isian sederhana (radius 12) untuk lembar dan formulir.
class Isian extends StatelessWidget {
  const Isian({super.key, this.controller, this.hint, this.maxLines = 1, this.keyboard, this.onChanged, this.radius = Rad.md, this.obscure = false, this.awalan, this.fill = AppColors.surfaceContainerLowest, this.style, this.akhiran, this.readOnly = false, this.onTap});
  final TextEditingController? controller;
  final String? hint;
  final int maxLines;
  final TextInputType? keyboard;
  final ValueChanged<String>? onChanged;
  final double radius;
  final bool obscure, readOnly;
  final Widget? awalan, akhiran;
  final Color fill;
  final TextStyle? style;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c, double w) => OutlineInputBorder(gapPadding: 0, borderRadius: BorderRadius.circular(radius), borderSide: BorderSide(color: c, width: w));
    return TextField(
      controller: controller,
      maxLines: maxLines,
      minLines: maxLines,
      keyboardType: keyboard,
      obscureText: obscure,
      readOnly: readOnly,
      onTap: onTap,
      onChanged: onChanged,
      style: style ?? AppText.bodyMd,
      decoration: InputDecoration(
        filled: true,
        fillColor: fill,
        hoverColor: Colors.transparent,
        isDense: true,
        hintText: hint,
        hintStyle: AppText.bodyMd.c(redup),
        prefixIcon: awalan == null ? null : Padding(padding: const EdgeInsets.only(left: 14, right: 8), child: awalan),
        prefixIconConstraints: const BoxConstraints(minHeight: 20),
        suffixIcon: akhiran == null ? null : Padding(padding: const EdgeInsets.only(right: 12, left: 8), child: akhiran),
        suffixIconConstraints: const BoxConstraints(minHeight: 20),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        enabledBorder: b(AppColors.outlineVariant, 1),
        focusedBorder: b(AppColors.primary, 1.5),
      ),
    );
  }
}

/// Label + isi, jarak 6px.
Widget kolom(String label, Widget child, {bool wajib = false, Widget? kanan, String? bantu}) => col([
      row([
        Expanded(child: Text.rich(TextSpan(style: AppText.labelLg, children: [TextSpan(text: label), if (wajib) TextSpan(text: ' *', style: AppText.labelLg.c(AppColors.error))]))),
        ?kanan,
      ]),
      child,
      if (bantu != null) teks(bantu, AppText.labelSm, c: redup),
    ], g: 6, min: true);

/// Ambil foto dari kamera atau galeri. Hasilnya `data:` base64, '' bila batal.
/// [contoh]: gambar contoh yang bisa dipakai untuk mencoba tanpa berkas sendiri.
Future<String> pilihFoto(BuildContext context, {double maks = 1000, String contoh = '', String judul = 'Tambah foto'}) async {
  var pakaiContoh = false;
  final dari = await bukaLembar<ImageSource>(context, judul: judul, ikon: Symbols.add_a_photo, isi: (c, _) => [
        BarisMenu(Symbols.photo_camera, 'Ambil dengan kamera', onTap: () => Navigator.pop(c, ImageSource.camera)),
        BarisMenu(Symbols.photo_library, 'Pilih dari galeri', onTap: () => Navigator.pop(c, ImageSource.gallery)),
        if (contoh.isNotEmpty) BarisMenu(Symbols.image, 'Pakai bukti contoh', onTap: () {
          pakaiContoh = true;
          Navigator.pop(c);
        }),
      ], gap: 8);
  if (pakaiContoh) return contoh;
  if (dari == null) return '';
  try {
    final f = await ImagePicker().pickImage(source: dari, maxWidth: maks, imageQuality: 72);
    if (f == null) return '';
    final b = await f.readAsBytes();
    if (b.length > 5 * 1024 * 1024) {
      if (context.mounted) showInfo(context, 'Foto terlalu besar. Maksimal 5 MB.');
      return '';
    }
    return AppStore.keDataUri(b, f.mimeType ?? 'image/jpeg');
  } catch (_) {
    if (context.mounted) showInfo(context, 'Kamera atau galeri tidak bisa dibuka. Cek izin aplikasi.');
    return '';
  }
}

/// Lihat gambar besar, bisa dicubit untuk memperbesar.
void lihatGambar(BuildContext context, String src, {String judul = 'Foto'}) => bukaDialog<void>(context, padding: const EdgeInsets.all(14), isi: (c, _) => [
      row([Expanded(child: teks(judul, AppText.titleMd, max: 1)), IkonBulat(Symbols.close, onTap: () => Navigator.pop(c), label: 'Tutup')]),
      ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .62), child: InteractiveViewer(maxScale: 4, child: RoundedImage(src, radius: 14, fit: BoxFit.contain))),
    ]);

/// Baris menu dengan ikon dan panah.
class BarisMenu extends StatelessWidget {
  const BarisMenu(this.icon, this.judul, {super.key, this.sub, this.onTap, this.warna = AppColors.primary, this.latar = AppColors.primaryContainer, this.kanan, this.kotak = true});
  final IconData icon;
  final String judul;
  final String? sub;
  final VoidCallback? onTap;
  final Color warna, latar;
  final Widget? kanan;
  final bool kotak;
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        child: Box(
          radius: Rad.md,
          color: kotak ? AppColors.surfaceContainerLowest : null,
          border: kotak ? AppColors.outlineVariant : null,
          padding: EdgeInsets.symmetric(horizontal: kotak ? 14 : 0, vertical: 12),
          child: row([
            Box(width: 40, height: 40, radius: 99, color: latar, alignment: Alignment.center, child: Ic(icon, size: 20, color: warna)),
            Expanded(child: col([teks(judul, AppText.labelLg), if (sub != null) teks(sub!, AppText.labelSm, c: redup)], g: 0, min: true)),
            kanan ?? const Ic(Symbols.chevron_right, size: 20, color: redup),
          ], g: 12),
        ),
      );
}

/// Sakelar bergaya desain.
class Sakelar extends StatelessWidget {
  const Sakelar(this.nyala, this.onTap, {super.key});
  final bool nyala;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 44,
          height: 24,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(color: nyala ? AppColors.primary : AppColors.surfaceContainerHighest, borderRadius: BorderRadius.circular(99)),
          child: AnimatedAlign(duration: const Duration(milliseconds: 200), curve: Curves.easeOut, alignment: nyala ? Alignment.centerRight : Alignment.centerLeft, child: const Box(width: 20, height: 20, radius: 99, color: Colors.white, shadow: AppShadows.sm)),
        ),
      );
}

/// Baris menggambar ulang tiap detik sampai [batas] (milidetik).
class HitungMundur extends StatefulWidget {
  const HitungMundur({super.key, required this.batas, required this.builder, this.habis});
  final int batas;
  final Widget Function(BuildContext, Duration sisa) builder;
  final VoidCallback? habis;
  @override
  State<HitungMundur> createState() => _HitungMundurState();
}

class _HitungMundurState extends State<HitungMundur> {
  Timer? _t;
  bool _sudah = false;
  Duration get _sisa => Duration(milliseconds: math.max(0, widget.batas - AppStore.ms));
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (!_sudah && _sisa == Duration.zero) {
        _sudah = true;
        widget.habis?.call();
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _sisa);
}

String mmss(Duration d) => '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// Batang kemajuan yang bergerak halus.
class Batang extends StatelessWidget {
  const Batang(this.nilai, {super.key, this.tinggi = 8, this.warna = AppColors.primary, this.latar = AppColors.surfaceContainerHighest});
  final double nilai, tinggi;
  final Color warna, latar;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: Box(
          height: tinggi,
          color: latar,
          alignment: Alignment.centerLeft,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: nilai.isFinite ? nilai.clamp(0, 1) : 0),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => FractionallySizedBox(widthFactor: v, heightFactor: 1, child: Box(color: warna, radius: 99)),
          ),
        ),
      );
}

/// Denah booth per zona, 5 kolom, bisa diketuk.
class Denah extends StatelessWidget {
  const Denah(this.e, {super.key, this.dipilih, this.onTap, this.keterangan = true, this.ditahan = true});
  final EventB e;
  final String? dipilih;
  final void Function(Booth, StatusBooth)? onTap;
  final bool keterangan, ditahan;

  static Widget legenda(String t, Color c, [Color? b, double r = 3]) => row([Box(width: 12, height: 12, radius: r, color: c, border: b), teks(t, AppText.labelSm)], g: 6, min: true);

  static (Color, Color, Color?) warna(StatusBooth s, bool pilih) => pilih
      ? (AppColors.primary, AppColors.onPrimary, AppColors.primary)
      : switch (s) {
          StatusBooth.kosong => (AppColors.successContainer, AppColors.onSuccessContainer, AppColors.success),
          StatusBooth.ditahan => (AppColors.warningContainer, AppColors.onWarningContainer, AppColors.warning),
          StatusBooth.terisi => (AppColors.surfaceContainerHighest, AppColors.onSurfaceVariant, AppColors.outlineVariant),
          StatusBooth.nonaktif => (AppColors.surface, AppColors.outline, AppColors.outlineVariant),
        };

  @override
  Widget build(BuildContext context) => col([
        if (keterangan)
          Wrap(spacing: 16, runSpacing: 4, children: [
            legenda('Kosong', AppColors.successContainer, AppColors.success),
            legenda('Terisi', AppColors.surfaceContainerHighest, AppColors.outlineVariant),
            if (ditahan) legenda('Ditahan', AppColors.warningContainer, AppColors.warning),
            legenda('Dipilih', AppColors.primary),
          ]),
        for (final z in e.zona)
          Box(
            radius: Rad.md,
            color: AppColors.surfaceContainerLow,
            border: AppColors.outlineVariant,
            padding: const EdgeInsets.all(12),
            child: col([
              row([
                Expanded(child: teks(z, AppText.labelLg)),
                teks('${e.booth.where((b) => b.zona == z && store.statusBooth(e, b) == StatusBooth.kosong).length} kosong', AppText.labelSm, c: AppColors.success),
              ]),
              GridView.count(
                crossAxisCount: 5,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 1.45,
                padding: EdgeInsets.zero,
                children: [
                  for (final b in e.booth.where((b) => b.zona == z))
                    Builder(builder: (_) {
                      final s = store.statusBooth(e, b), p = dipilih == b.kode;
                      final (bg, fg, bd) = warna(s, p);
                      return Tap(
                        onTap: onTap == null ? null : () => onTap!(b, s),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8), border: bd == null ? null : Border.all(color: bd), boxShadow: p ? AppShadows.md : null),
                          child: teks(b.kode, AppText.labelSm.mono.semibold, c: fg),
                        ),
                      );
                    }),
                ],
              ),
            ], g: 8, min: true),
          ),
      ], g: 12, min: true);
}

/// Langkah bernomor dengan garis yang terisi halus. [ikon] mengganti angka,
/// [akhir] mewarnai langkah terakhir hijau.
class Langkah extends StatelessWidget {
  const Langkah(this.label, this.aktif, {super.key, this.ikon = const {}, this.akhirHijau = false, this.lebarAkhir = 80, this.semuaTerang = true, this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 14), this.jorok = 12});
  final List<String> label;
  final int aktif; // mulai 1
  final Map<int, IconData> ikon;
  final bool akhirHijau, semuaTerang;
  final double lebarAkhir, jorok;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: LayoutBuilder(builder: (_, c) {
          final n = label.length;
          final w0 = n > 3 ? (c.maxWidth / n - 4).clamp(44.0, 68.0) : 80.0, wn = n > 3 ? w0 : lebarAkhir;
          final celah = (c.maxWidth - w0 * (n - 1) - wn) / (n - 1);
          return Stack(children: [
            for (var i = 1; i < n; i++) Positioned(left: i * w0 + (i - 1) * celah - jorok, width: celah + jorok * 2, top: 17, child: Batang(i < aktif ? 1 : (i == aktif ? .5 : 0), tinggi: 2)),
            Row(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (var i = 1; i <= n; i++)
                SizedBox(
                  width: i == n ? wn : w0,
                  child: Builder(builder: (_) {
                    final hijau = akhirHijau && i == n && aktif == n, nyala = i <= aktif;
                    final w = hijau ? AppColors.success : AppColors.primary;
                    return col([
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: nyala ? w : AppColors.surfaceContainerHigh),
                        child: ikon[i] != null ? Ic(ikon[i]!, size: 16, color: nyala ? AppColors.onPrimary : redup) : teks('$i', AppText.labelLg, c: nyala ? AppColors.onPrimary : redup),
                      ),
                      teks(label[i - 1], (i == aktif || (nyala && semuaTerang) ? AppText.labelSm.semibold : AppText.labelSm).leadingTight, c: i == aktif || (nyala && semuaTerang) ? w : (semuaTerang ? redup : AppColors.onSurface), a: TextAlign.center),
                    ], g: 6, center: true, min: true);
                  }),
                ),
            ]),
          ]);
        }),
      );
}

/// Kode QR.
class KodeQr extends StatelessWidget {
  const KodeQr(this.isi, {super.key, this.size = 180});
  final String isi;
  final double size;
  @override
  Widget build(BuildContext context) => QrImageView(data: isi, size: size, padding: EdgeInsets.zero, eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF1A1936)), dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Color(0xFF1A1936)));
}

/// Keadaan kosong.
class Kosong extends StatelessWidget {
  const Kosong(this.icon, this.judul, this.isi, {super.key, this.tombol, this.onTap});
  final IconData icon;
  final String judul, isi;
  final String? tombol;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Reveal2(
        child: Kartu([
          Center(child: IkonBulat(icon, icon2: 26, fg: redup, size: 48)),
          teks(judul, AppText.titleMd, a: TextAlign.center),
          teks(isi, AppText.bodyMd, c: redup, a: TextAlign.center),
          if (tombol != null) Center(child: PillButton(label: tombol!, minHeight: 44, variant: PillVariant.tonal, onTap: onTap)),
        ], radius: Rad.md, padding: const EdgeInsets.all(24), gap: 8),
      );
}

/// Pudar masuk singkat, diputar ulang saat kuncinya berubah.
class Reveal2 extends StatelessWidget {
  const Reveal2({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 12 * (1 - v)), child: c)),
        child: child,
      );
}

/// Ganti isi dengan pudar silang.
Widget ganti(Object kunci, Widget child) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (c, p) => Stack(alignment: Alignment.topCenter, children: [...p, ?c]),
      child: KeyedSubtree(key: ValueKey(kunci), child: child),
    );

Widget bintang(double n, {double size = 16, Color warna = AppColors.warning}) => row([
      for (var i = 1; i <= 5; i++) Ic(n >= i - .25 ? Symbols.star : (n >= i - .75 ? Symbols.star_half : Symbols.star), size: size, fill: n >= i - .75, color: n >= i - .75 ? warna : AppColors.outlineVariant),
    ], g: 2, min: true);

/// Pasang warna sesuai tahap pendaftaran.
(String, Color, Color) labelTahap(Pendaftaran d) => d.perbaikan && d.tahap == Tahap.menunggu
    ? ('Perlu Perbaikan', AppColors.accentPinkContainer, AppColors.onAccentPinkContainer)
    : switch (d.tahap) {
        Tahap.menunggu => ('Menunggu Seleksi', AppColors.warningContainer, AppColors.onWarningContainer),
        Tahap.tagihan when d.cekBayar => ('Pembayaran Dicek', AppColors.warningContainer, AppColors.onWarningContainer),
        Tahap.tagihan => ('Menunggu Bayar', AppColors.primaryContainer, AppColors.onPrimaryContainer),
        Tahap.lunas => ('Lunas', AppColors.successContainer, AppColors.onSuccessContainer),
        Tahap.selesai => ('Event Selesai', AppColors.surfaceContainerHigh, AppColors.onSurfaceVariant),
        Tahap.batal => ('Dibatalkan', AppColors.surfaceContainerHigh, AppColors.onSurfaceVariant),
        Tahap.ditolak => ('Ditolak', AppColors.errorContainer, AppColors.onErrorContainer),
        Tahap.kedaluwarsa => ('Kedaluwarsa', AppColors.errorContainer, AppColors.onErrorContainer),
        Tahap.eventBatal => ('Event Dibatalkan', AppColors.errorContainer, AppColors.onErrorContainer),
      };

const ikonKategori = <String, IconData>{
  'Kuliner': Symbols.restaurant, 'Minuman': Symbols.local_cafe, 'Fesyen': Symbols.checkroom, 'Kriya': Symbols.palette, 'Kecantikan': Symbols.spa, 'Kampus': Symbols.school, //
  'Acara': Symbols.music_note, 'Olahraga': Symbols.directions_run, 'Teknologi': Symbols.devices, 'Hobi': Symbols.sports_esports, 'Keluarga': Symbols.family_restroom, 'Otomotif': Symbols.directions_car,
};

IconData ikonFasilitas(String s) {
  final t = s.toLowerCase();
  if (t.contains('tenda') || t.contains('paviliun')) return Symbols.camping;
  if (t.contains('meja')) return Symbols.table_restaurant;
  if (t.contains('kursi')) return Symbols.chair;
  if (t.contains('lampu')) return Symbols.lightbulb;
  if (t.contains('kontak') || t.contains('terminal')) return Symbols.electrical_services;
  return t.contains('listrik') ? Symbols.bolt : Symbols.check_circle;
}

/// Daftar isi paket dengan ikon.
Widget isiPaket(PaketBooth p, {String judul = 'Isian Paket:'}) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: col([
        teks(judul, AppText.labelSm),
        for (final x in [...p.isi, 'Include Listrik ${p.watt} W']) row([Ic(ikonFasilitas(x), size: 16, color: AppColors.primary), Expanded(child: teks(x, AppText.bodyMd, c: redup))], g: 6),
      ], g: 6, min: true),
    );

/// Bilah aksi yang menempel di bawah.
Widget bilahBawah(Widget child) => Box(color: AppColors.surfaceContainerLowest, customBorder: const Border(top: BorderSide(color: AppColors.outlineVariant)), padding: const EdgeInsets.fromLTRB(16, 12, 16, 14), child: child);

/// Kotak keterangan berwarna.
Widget catatanKotak(String isi, {IconData icon = Symbols.info, Color bg = AppColors.primaryContainer, Color fg = AppColors.onPrimaryContainer, Color? border, TextStyle? style}) => Box(
      radius: Rad.md,
      color: bg,
      border: border,
      padding: const EdgeInsets.all(12),
      child: row([Padding(padding: const EdgeInsets.only(top: 3), child: Ic(icon, size: 18, color: fg)), Expanded(child: teksTebal(isi, (style ?? AppText.bodyMd).c(fg)))], top: true, g: 10),
    );
Widget kotakAwas(String isi, {IconData icon = Symbols.info}) => catatanKotak(isi, icon: icon, bg: AppColors.warningContainer, fg: AppColors.onWarningContainer, border: AppColors.warning);
Widget kotakSalah(String isi) => Reveal2(child: catatanKotak(isi, icon: Symbols.error, bg: AppColors.errorContainer, fg: AppColors.onErrorContainer));

Widget inisial(String nama, {double size = 40, Color bg = AppColors.primaryContainer, Color fg = AppColors.onPrimaryContainer}) =>
    Box(width: size, height: size, radius: 99, color: bg, alignment: Alignment.center, child: teks(nama.split(' ').where((x) => x.isNotEmpty).take(2).map((x) => x[0].toUpperCase()).join(), AppText.labelLg, c: fg));

/// Foto profil atau inisial.
Widget avatar(Akun? a, {double size = 40}) => a == null
    ? Box(width: size, height: size, radius: 99, color: AppColors.primaryContainer, alignment: Alignment.center, child: Ic(Symbols.person, size: size * .5, color: AppColors.primary))
    : (a.foto.isEmpty && a.id == 'e1' ? RoundedImage(Img.eo, width: size, height: size, radius: 999) : a.foto.isEmpty && a.peran == Peran.pemilik ? RoundedImage(Img.logo, width: size, height: size, radius: 999) : a.foto.isEmpty ? inisial(a.nama, size: size, bg: AppColors.primary, fg: AppColors.onPrimary) : RoundedImage(a.foto, width: size, height: size, radius: 999));

/// Pilihan berdampingan dalam satu pil (dua bagian satu layar).
Widget pilihPil(List<String> l, int aktif, ValueChanged<int> f, {Color bg = AppColors.surfaceContainerLowest}) => Box(
      radius: 99,
      color: bg,
      border: AppColors.outlineVariant,
      padding: const EdgeInsets.all(4),
      child: Row(spacing: 4, children: [
        for (final (i, t) in l.indexed)
          Expanded(
            child: Tap(
              onTap: () => f(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: aktif == i ? 1 : 0), borderRadius: BorderRadius.circular(99)),
                child: teks(t, AppText.labelSm, c: aktif == i ? AppColors.onPrimary : AppColors.onSurface),
              ),
            ),
          ),
      ]),
    );
