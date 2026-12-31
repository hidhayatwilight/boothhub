import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kit.dart';
import '../../widgets/nav.dart';
import '../auth/presentasi.dart';
import '../umkm/detail_event.dart' show latarHalaman;

/// Rangka layar pemilik sistem. [logo] = kepala dengan logo dan profil.
class LayarPemilik extends StatelessWidget {
  const LayarPemilik({super.key, required this.judul, required this.isi, this.nav = -1, this.logo = false, this.kembali = '/pemilik', this.gap = 24, this.atas = 24});
  final String judul, kembali;
  final List<Widget> isi;
  final int nav;
  final bool logo;
  final double gap, atas;
  @override
  Widget build(BuildContext context) => MobilePage(
        fillHeight: false,
        decoration: latarHalaman,
        topBar: logo
            ? Box(
                color: AppColors.brandMist,
                customBorder: const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: row([
                  Expanded(child: GestureDetector(onLongPress: () => bukaPresentasi(context), child: row([const RoundedImage(Img.logo, width: 42, height: 42, radius: 99), Flexible(child: teks(judul, AppText.headlineMd, max: 1))]))),
                  lonceng(context),
                  IkonBulat(Symbols.person, icon2: 22, fg: AppColors.primary, bg: AppColors.surfaceContainerLowest, border: AppColors.outlineVariant, label: 'Profil', isi: true, onTap: () => context.go('/pemilik/profil')),
                ]),
              )
            : Kepala(judul, gayaJudul: AppText.headlineMd, kembali: () => balik(context, kembali), aksi: lonceng(context)),
        floating: NavPemilik(nav),
        child: Padding(padding: EdgeInsets.fromLTRB(16, atas, 16, 112), child: col(staggered(isi, stepMs: 40), g: gap, min: true)),
      );
}

/// Tombol pil kecil berwarna bebas (label 13px).
class Pil extends StatelessWidget {
  const Pil(this.t, this.onTap, {super.key, this.bg = AppColors.primaryContainer, this.fg = AppColors.onPrimaryContainer, this.border, this.icon, this.besar = false, this.px = 10});
  const Pil.utama(this.t, this.onTap, {super.key, this.icon, this.besar = false, this.px = 10}) : bg = AppColors.primary, fg = AppColors.onPrimary, border = null;
  const Pil.garis(this.t, this.onTap, {super.key, this.icon, this.besar = false, this.px = 10, this.fg = AppColors.onSurface, this.border = AppColors.outline}) : bg = AppColors.surfaceContainerLowest;
  final String t;
  final VoidCallback? onTap;
  final Color bg, fg;
  final Color? border;
  final IconData? icon;
  final bool besar;
  final double px;
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onTap == null ? .5 : 1,
        child: Tap(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: px, vertical: 11),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99), border: border == null ? null : Border.all(color: border!)),
            child: row([if (icon != null) Ic(icon!, size: 18, color: fg), Flexible(child: teks(t, besar ? AppText.labelLg : AppText.labelSm, c: fg, a: TextAlign.center))], g: 6, min: true),
          ),
        ),
      );
}

/// Label status di pojok kartu.
Widget cap(String t, Color bg, Color fg) => Chipi(t, bg: bg, fg: fg, py: 3);

/// Dua bagian menu Tinjau.
Widget bagianTinjau(BuildContext context, int aktif) => pilihPil(const ['Tinjau Event', 'Laporan UMKM'], aktif, (i) => context.go(i == 0 ? '/pemilik/tinjau' : '/pemilik/laporan'), bg: AppColors.surfaceContainerLow);
Widget capAwas(String t) => cap(t, AppColors.warningContainer, AppColors.onWarningContainer);
Widget capSalah(String t) => cap(t, AppColors.errorContainer, AppColors.onErrorContainer);

Widget kabarBaik(String t) => Reveal2(child: catatanKotak(t, icon: Symbols.verified, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer));

/// Dialog bekukan panitia; alasan wajib diisi.
Future<void> bekukan(BuildContext context, Organisasi o) async {
  final alasan = TextEditingController();
  String? salah;
  final ya = await bukaDialog<bool>(context, isi: (c, set) => [
        row([Box(width: 40, height: 40, radius: 24, color: AppColors.errorContainer, alignment: Alignment.center, child: const Ic(Symbols.block, size: 22, color: AppColors.error)), Expanded(child: col([teks('Bekukan EO?', AppText.titleMd), teks(o.nama, AppText.labelLg, c: AppColors.error)], g: 2, min: true))], g: 12),
        Box(radius: 16, color: AppColors.errorContainer.withValues(alpha: .5), border: AppColors.error.withValues(alpha: .3), padding: const EdgeInsets.all(12), child: col([teks('Akibat Pembekuan', AppText.labelSm, c: AppColors.onErrorContainer), teks('EO tidak dapat mengajukan event baru sampai akunnya diaktifkan kembali.', AppText.bodyMd, c: AppColors.onErrorContainer)], g: 4, min: true)),
        kolom('Alasan Pembekuan (Wajib diisi)', Isian(controller: alasan, maxLines: 2, hint: 'Contoh: laporan UMKM tidak ditanggapi')),
        if (salah != null) teks(salah!, AppText.labelSm, c: AppColors.error),
        row([
          Expanded(child: Pil.garis('Batal', () => Navigator.pop(c, false), besar: true)),
          Expanded(child: Pil('Ya, Bekukan', () => alasan.text.trim().isEmpty ? set(() => salah = 'Tulis alasannya dulu.') : Navigator.pop(c, true), bg: AppColors.error, fg: AppColors.onError, besar: true)),
        ]),
      ]);
  if (ya == true) {
    store.putuskanOrg(o, 'dibekukan', alasan: alasan.text.trim());
    if (context.mounted) showInfo(context, '${o.nama} dibekukan.');
  }
}

/// Dialog keterangan dengan tombol tutup.
Future<void> bukaRincian(BuildContext context, String judul, String sub, List<Widget> isi) => bukaDialog<void>(context, gap: 12, isi: (c, _) => [
      row([Expanded(child: col([teks(judul, AppText.titleMd), if (sub.isNotEmpty) teks(sub, AppText.bodyMd, c: redup)], g: 0, min: true)), IkonBulat(Symbols.close, bg: Colors.transparent, icon2: 22, label: 'Tutup', onTap: () => Navigator.pop(c))], top: true),
      ...isi,
    ]);

Widget kotakIsi(String judul, String isi, {IconData? icon, Color bg = AppColors.surfaceContainerLow}) => Box(
      radius: 16,
      color: bg,
      padding: const EdgeInsets.all(12),
      child: col([row([if (icon != null) Ic(icon, size: 16, color: AppColors.primary), Flexible(child: teks(judul, AppText.labelSm, c: AppColors.primary))], g: 4, min: true), teks(isi, AppText.bodyMd)], g: 4, min: true),
    );
