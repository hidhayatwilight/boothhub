import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kit.dart';
import '../../widgets/nav.dart';
import 'detail_event.dart';

/// Notifikasi ketiga peran. UMKM memakai kartu, panitia dan pemilik memakai
/// daftar per hari dengan penyaring.
class Notifikasi extends StatefulWidget {
  const Notifikasi({super.key});
  @override
  State<Notifikasi> createState() => _NotifikasiState();
}

class _NotifikasiState extends State<Notifikasi> {
  int _f = 0;

  void _buka(Notif n) {
    store.baca(n);
    if (n.rute.isEmpty) return;
    // Menu utama diganti, halaman rincian ditumpuk supaya bisa kembali.
    const utama = {'/beranda', '/eo', '/pemilik', '/pemilik/tinjau', '/pemilik/fee', '/pemilik/laporan', '/pemilik/analisis'};
    utama.contains(n.rute) ? context.go(n.rute) : context.push(n.rute);
  }

  static (IconData, Color, Color, Color) _gaya(String j) => switch (j) {
        'Pembayaran' => (Symbols.receipt_long, AppColors.warningContainer, AppColors.onWarningContainer, AppColors.warning),
        'Kendala' || 'Laporan UMKM' || 'Pembatalan' => (Symbols.report_problem, AppColors.errorContainer, AppColors.onErrorContainer, AppColors.error),
        'Tinjau Event' => (Symbols.fact_check, AppColors.warningContainer, AppColors.onWarningContainer, AppColors.warning),
        'Check-in' => (Symbols.qr_code_scanner, AppColors.successContainer, AppColors.onSuccessContainer, AppColors.success),
        'Fee' => (Symbols.payments, AppColors.successContainer, AppColors.onSuccessContainer, AppColors.success),
        'Ulasan' => (Symbols.star_rate, AppColors.primaryContainer, AppColors.onPrimaryContainer, AppColors.primary),
        'Verifikasi EO' || 'Verifikasi' => (Symbols.verified_user, AppColors.primaryContainer, AppColors.onPrimaryContainer, AppColors.primary),
        'Pertanyaan' => (Symbols.chat, AppColors.primaryContainer, AppColors.onPrimaryContainer, AppColors.primary),
        _ => (Symbols.person_add, AppColors.primaryContainer, AppColors.onPrimaryContainer, AppColors.primary),
      };

  static (Color, Color) _warnaUmkm(String j) => switch (j) {
        'Hasil Kurasi' || 'Check-in' || 'Refund' || 'Selamat datang' => (AppColors.successContainer, AppColors.onSuccessContainer),
        'Pengingat Bayar' || 'Perlu Perbaikan' || 'Kendala' => (AppColors.warningContainer, AppColors.onWarningContainer),
        'Kedaluwarsa' || 'Event Dibatalkan' => (AppColors.errorContainer, AppColors.onErrorContainer),
        _ => (AppColors.primaryContainer, AppColors.onPrimaryContainer),
      };

  @override
  Widget build(BuildContext context) {
    final umkm = store.peran == Peran.umkm, eo = store.peran == Peran.eo;
    final tab = eo ? const ['Semua', 'Belum Dibaca', 'Pendaftaran', 'Pembayaran', 'Kendala', 'Check-in'] : const ['Semua', 'Belum Dibaca', 'Verifikasi EO', 'Tinjau Event', 'Fee', 'Laporan UMKM'];
    final semua = store.notifSaya;
    final l = umkm || _f == 0 ? semua : (_f == 1 ? semua.where((n) => !n.baca).toList() : semua.where((n) => n.jenis == tab[_f]).toList());
    return MobilePage(
      fillHeight: false,
      decoration: latarHalaman,
      topBar: Kepala(umkm ? 'Notifikasi' : (eo ? 'Notifikasi Panitia' : 'Notifikasi Pemilik'), kembali: () => balik(context, umkm ? '/beranda' : (eo ? '/eo' : '/pemilik')), aksi: store.belumBaca == 0 ? null : Tap(onTap: store.bacaSemua, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10), child: teks('Tandai dibaca', AppText.labelSm, c: AppColors.primary)))),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: col([
          if (!umkm) barisSaring(tab, _f, (i) => setState(() => _f = i), bg: AppColors.surfaceContainerLowest),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: l.isEmpty
                ? const Kosong(Symbols.notifications_off, 'Belum ada notifikasi', 'Kabar terbaru akan muncul di sini.')
                : umkm
                    ? col([
                        for (var i = 0; i < l.length; i++)
                          Reveal.stagger(
                            i,
                            child: Kartu([
                              row([
                                Builder(builder: (_) {
                                  final (bg, fg) = _warnaUmkm(l[i].jenis);
                                  return Box(radius: 99, color: bg, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12), child: teks(l[i].jenis, AppText.labelSm, c: fg));
                                }),
                                row([if (!l[i].baca) const Box(width: 8, height: 8, radius: 9, color: AppColors.primary), teks(l[i].waktu, AppText.labelSm, c: redup), const Ic(Symbols.chevron_right, size: 18, color: redup)], g: 4, min: true),
                              ], jb: true),
                              teks(l[i].judul, AppText.titleMd),
                              teks(l[i].isi, AppText.bodyMd, c: redup),
                            ], radius: 12, gap: 4, onTap: () => _buka(l[i])),
                          ),
                      ], min: true)
                    : ganti(_f, col([
                        for (final h in {for (final n in l) n.hari})
                          col([
                            Padding(padding: const EdgeInsets.only(left: 4), child: teks(h, AppText.labelSm, c: redup)),
                            Box(
                              radius: 12,
                              color: AppColors.surfaceContainerLowest,
                              border: AppColors.outlineVariant,
                              clip: true,
                              child: col([for (final (i, n) in l.where((n) => n.hari == h).indexed) ...[if (i > 0) const Hairline(), _baris(n)]], g: 0, min: true),
                            ),
                          ], g: 6, min: true),
                      ], g: 16, min: true)),
          ),
        ], g: 16, min: true),
      ),
    );
  }

  Widget _baris(Notif n) {
    final (i, bg, fg, w) = _gaya(n.jenis);
    return Tap(
      onTap: () => _buka(n),
      child: Box(
        color: n.baca ? null : AppColors.primaryContainer.withValues(alpha: .25),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: row([
          Stack(clipBehavior: Clip.none, children: [
            Box(width: 40, height: 40, radius: 99, color: bg, alignment: Alignment.center, child: Ic(i, size: 18, color: fg)),
            if (!n.baca) const Positioned(top: -2, right: -2, child: Box(width: 13, height: 13, radius: 9, color: AppColors.primary, border: AppColors.surfaceContainerLowest, borderWidth: 2)),
          ]),
          Expanded(child: col([row([Flexible(child: teks(n.label, AppText.labelSm, c: w, max: 1)), teks(n.waktu, AppText.labelSm, c: n.waktu == 'Lewat batas' ? AppColors.error : redup)], jb: true), teks(n.judul, AppText.labelLg), teks(n.isi, AppText.labelSm, c: redup)], g: 2, min: true)),
          const Ic(Symbols.chevron_right, size: 18, color: AppColors.outline),
        ], g: 12),
      ),
    );
  }
}
