import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../util/contact.dart';
import '../../widgets/kit.dart';
import '../eo/dasar.dart' show judulBesar, kotakIkon;
import 'dasar.dart';

/// Beranda pemilik: ringkasan, antrean kerja, dan verifikasi panitia.
class BerandaPemilik extends StatefulWidget {
  const BerandaPemilik({super.key});
  @override
  State<BerandaPemilik> createState() => _BerandaPemilikState();
}

class _BerandaPemilikState extends State<BerandaPemilik> {
  static const _status = ['menunggu', 'terverifikasi', 'ditolak', 'dibekukan'];
  int _tab = 0;
  String? _kabar;
  final _kelola = GlobalKey();
  final _telp = <String, TextEditingController>{};

  @override
  void dispose() {
    for (final c in _telp.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _keKelola() {
    setState(() => _tab = 0);
    Scrollable.ensureVisible(_kelola.currentContext!, duration: const Duration(milliseconds: 450), curve: Curves.easeInOutCubic, alignment: .02);
  }

  String _jt(num n) => n >= 1000000 ? 'Rp${(n / 1000000).toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '').replaceAll('.', ',')} jt' : rpSingkat(n);

  @override
  Widget build(BuildContext context) {
    final org = store.semuaOrg, tinjau = store.semuaEvent.where((e) => e.status == 'ditinjau').length;
    int fee(String s) => store.fee.where((f) => f.s('status') == s).length;
    final uang = store.fee.where((f) => f.s('status') == 'Lunas').fold(0, (a, f) => a + f.i('fee'));
    Widget angkaK(String l, IconData i, Color w, String v, String k, {bool kecil = false}) => Expanded(
          child: Box(
            radius: 16,
            color: AppColors.surfaceContainerLowest,
            border: w == AppColors.warning ? AppColors.accentYellow : w,
            borderWidth: 1.4,
            shadow: AppShadows.sm,
            child: col([
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
                child: col([row([Expanded(child: teks(l, AppText.labelSm, c: w, max: 1)), Ic(i, size: 18, color: w, fill: true)], g: 2), SizedBox(height: 32, child: Align(alignment: Alignment.centerLeft, child: FittedBox(fit: BoxFit.scaleDown, child: teks(v, kecil ? AppText.headlineMd : AppText.headlineLg)))), teks(k, AppText.labelSm, c: redup, max: 1)], g: 8, min: true),
              ),
            ], g: 0, min: true),
          ),
        );
    Widget antre(IconData i, Color bg, Color fg, String t, int n, Color bb, Color bf, VoidCallback f, {bool akhir = false}) => Tap(
          onTap: f,
          child: Box(
            customBorder: akhir ? null : const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: row([kotakIkon(i, bg: bg, fg: fg, s: 38, r: 16, isi: true), Expanded(child: teks(t, AppText.bodyMd)), Chipi('$n', bg: bb, fg: bf, style: AppText.labelSm.semibold)], g: 12),
          ),
        );
    final isi = org.where((o) => o.status == _status[_tab]).toList();
    return LayarPemilik(judul: 'BoothHub Pemilik', logo: true, nav: 0, isi: [
      col([row([teks('Halo, Admin', AppText.display), const Ic(Symbols.waving_hand, size: 26, color: AppColors.warning, fill: true)]), teks('Kelola platform digitalisasi UMKM dengan mudah.', AppText.bodyMd, c: redup)], g: 4, min: true),
      col([
        row([teks('Ringkasan Bulan Ini', AppText.titleMd), Tap(onTap: () => context.go('/pemilik/fee'), child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: teks('Detail Fee', AppText.labelSm, c: AppColors.primary)))], jb: true),
        row([
          angkaK('EO AKTIF', Symbols.groups, AppColors.primary, '${org.where((o) => o.terverifikasi).length}', 'Terverifikasi'),
          angkaK('EVENT', Symbols.calendar_month, AppColors.warning, '${store.katalog.length}', 'Sedang jalan'),
          angkaK('FEE', Symbols.account_balance_wallet, AppColors.success, _jt(uang), 'Sudah masuk', kecil: true),
        ]),
      ], min: true),
      col([
        row([teks('Antrian Anda', AppText.titleMd), Tap(onTap: _keKelola, child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: row([teks('Lihat Semua', AppText.labelSm, c: AppColors.primary), const Ic(Symbols.chevron_right, size: 18, color: AppColors.primary)], g: 2, min: true)))], jb: true),
        Box(
          radius: 16,
          color: AppColors.surfaceContainerLowest,
          border: AppColors.outlineVariant,
          shadow: AppShadows.sm,
          child: col([
            antre(Symbols.verified_user, AppColors.successContainer, AppColors.success, 'EO Menunggu Verifikasi', org.where((o) => o.status == 'menunggu').length, AppColors.primary, AppColors.onPrimary, _keKelola),
            antre(Symbols.calendar_month, AppColors.warningContainer, AppColors.onWarningContainer, 'Event Menunggu Tinjauan', tinjau, AppColors.warningContainer, AppColors.onWarningContainer, () => context.go('/pemilik/tinjau')),
            antre(Symbols.description, AppColors.primaryContainer, AppColors.primary, 'Bukti Fee Menunggu Dicek', fee('Perlu Dicek'), AppColors.secondaryContainer, AppColors.onSecondaryContainer, () => context.go('/pemilik/fee?f=1')),
            antre(Symbols.error, AppColors.errorContainer, AppColors.error, 'Tagihan Fee Terlambat', fee('Terlambat'), AppColors.error, AppColors.onError, () => context.go('/pemilik/fee?f=2')),
            antre(Symbols.report_problem, AppColors.surfaceContainerHigh, redup, 'Laporan UMKM Baru', store.laporan.where((l) => l.s('status') == 'Baru').length, AppColors.surfaceContainerHigh, redup, () => context.go('/pemilik/laporan'), akhir: true),
          ], g: 0, min: true),
        ),
      ], min: true),
      col([
        KeyedSubtree(key: _kelola, child: teks('Verifikasi & Kelola EO', AppText.titleMd)),
        Box(
          customBorder: const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
          child: row([
            for (final (i, t) in const ['Menunggu', 'Terverifikasi', 'Ditolak', 'Dibekukan'].indexed)
              Expanded(
                child: Tap(
                  onTap: () => setState(() {
                    _tab = i;
                    _kabar = null;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    constraints: const BoxConstraints(minHeight: 46),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(width: 2, color: i == _tab ? AppColors.primary : AppColors.primary.withValues(alpha: 0)))),
                    child: FittedBox(fit: BoxFit.scaleDown, child: teks(t, AppText.labelSm, c: i == _tab ? AppColors.primary : redup)),
                  ),
                ),
              ),
          ], g: 0),
        ),
        if (_kabar != null) kabarBaik(_kabar!),
        ganti(_tab, col([
          if (isi.isEmpty) Kosong(Symbols.task_alt, 'Tidak ada data', 'Belum ada EO di daftar ini.'),
          for (final o in isi) KeyedSubtree(key: ValueKey(o.id), child: _kartu(o)),
        ], g: 16, min: true)),
      ], g: 16, min: true),
    ]);
  }

  Widget _kartu(Organisasi o) {
    final lap = store.laporan.where((l) => l.s('orgId') == o.id && l.s('status') != 'Selesai').length;
    final kepala = row([
      Expanded(child: col([teks(o.nama, AppText.titleMd), teks('PJ: ${o.pj}', AppText.bodyMd, c: redup), teks(o.hp, AppText.mono, c: redup)], g: 2, min: true)),
      switch (o.status) {
        'menunggu' => capAwas(o.m.s('alasan').isEmpty ? 'Menunggu' : 'Dilengkapi'),
        'terverifikasi' => lap > 0 ? capSalah('$lap Laporan') : Chipi('Terverifikasi', icon: Symbols.verified, iconSize: 16, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer, py: 3),
        'ditolak' => capSalah('Ditolak'),
        _ => capSalah('Dibekukan'),
      },
    ], top: true);
    Widget detail = Pil('Detail EO & Riwayat', () => _detail(o), bg: AppColors.surfaceContainerLow, fg: AppColors.onSurface, border: AppColors.outlineVariant, icon: Symbols.badge);
    return Kartu([
      kepala,
      if (o.status == 'menunggu') ..._menunggu(o),
      if (o.status == 'terverifikasi') ...[
        Box(
          radius: 12,
          color: AppColors.surfaceContainerLow,
          padding: const EdgeInsets.all(12),
          child: col([
            for (final r in [
              [('Riwayat Event', o.m.j('detail').s('riwayat').split(' (').first.split(',').first), ('Rating UMKM', o.m.j('detail').s('rating').split(' (').first)],
              [('Event di BoothHub', '${store.eventOrg(o.id).length} event'), ('Laporan UMKM', '$lap laporan')],
            ])
              row([for (final (k, v) in r) Expanded(child: col([teks(k, AppText.labelSm, c: redup), teks(v, AppText.titleMd)], g: 0, min: true))], top: true),
          ], min: true),
        ),
        if (lap > 0)
          Tap(
            onTap: () => context.go('/pemilik/laporan'),
            child: Box(radius: 12, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.all(12), child: row([kotakIkon(Symbols.report_problem, bg: AppColors.errorContainer, fg: AppColors.error, s: 36, r: 16), Expanded(child: col([teks('$lap Laporan UMKM Aktif', AppText.labelLg), teks('Buka detail & tindak lanjut di Laporan UMKM', AppText.labelSm, c: AppColors.primary)], g: 0, min: true)), const Ic(Symbols.chevron_right, size: 20, color: redup)], g: 10)),
          ),
        detail,
        lap > 0 ? Pil('Bekukan EO', () => bekukan(context, o), bg: AppColors.error, fg: AppColors.onError, besar: true) : Pil.garis('Bekukan EO', () => bekukan(context, o), fg: AppColors.error, border: AppColors.error, besar: true),
      ],
      if (o.status == 'ditolak') ...[
        Box(radius: 12, color: AppColors.errorContainer.withValues(alpha: .5), padding: const EdgeInsets.all(12), child: teks(o.m.s('alasan'), AppText.bodyMd, c: AppColors.onErrorContainer)),
        Pil('Tinjau Ulang', () => _putus(o, 'menunggu', '${o.nama} kembali ke daftar menunggu.'), icon: Symbols.refresh),
      ],
      if (o.status == 'dibekukan') ...[
        Box(radius: 12, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.all(12), child: teks(o.m.s('alasan'), AppText.bodyMd, c: redup)),
        Pil.utama('Aktifkan Lagi', () async {
          if (await tanya(context, 'Aktifkan ${o.nama}?', 'EO bisa mengajukan event lagi.', ya: 'Ya, aktifkan')) _putus(o, 'terverifikasi', '${o.nama} aktif kembali.');
        }, besar: true),
      ],
    ], gap: 10, shadow: AppShadows.sm);
  }

  void _putus(Organisasi o, String s, String kabar, {String alasan = ''}) {
    store.putuskanOrg(o, s, alasan: alasan);
    if (mounted) setState(() => _kabar = kabar);
  }

  List<Widget> _menunggu(Organisasi o) {
    final an = o.rekening.split(' a.n. ').last.toLowerCase(), cocokOrg = o.nama.toLowerCase().contains(an) || an.contains(o.nama.toLowerCase()), cocok = cocokOrg || an == o.pj.toLowerCase();
    final c = _telp.putIfAbsent(o.id, () => TextEditingController(text: o.m.s('telepon')));
    return [
      Box(
        radius: 12,
        color: AppColors.surfaceContainerLow,
        padding: const EdgeInsets.all(12),
        child: col([
          row([const Ic(Symbols.description, size: 18, color: AppColors.primary), Expanded(child: teks(o.dokumen.isEmpty ? 'Dokumen belum diunggah' : o.dokumen, AppText.bodyMd, max: 1))]),
          row([
            const Padding(padding: EdgeInsets.only(top: 3), child: Ic(Symbols.account_balance, size: 18, color: AppColors.primary)),
            Expanded(
              child: col([
                teks(o.rekening.isEmpty ? 'Rekening belum diisi' : o.rekening, AppText.bodyMd),
                if (o.rekening.isNotEmpty) row([Ic(cocok ? Symbols.check_circle : Symbols.error, size: 16, color: cocok ? AppColors.success : AppColors.error), Expanded(child: teks(cocok ? 'Rekening cocok ${cocokOrg ? 'organisasi' : 'PJ'}' : 'Nama rekening berbeda', AppText.labelSm, c: cocok ? AppColors.success : AppColors.error))], g: 4),
              ], g: 2, min: true),
            ),
          ], top: true),
          const Hairline(),
          Tap(onTap: () => telepon(context, o.hp), child: row([const Ic(Symbols.call, size: 16, color: redup), Expanded(child: teks('Catatan telepon PJ', AppText.labelSm, c: redup)), teks('Telepon', AppText.labelSm, c: AppColors.primary)], g: 6)),
          Isian(controller: c, maxLines: 2, hint: 'Catat hasil konfirmasi telepon dengan PJ...', onChanged: (v) => store.catatTelepon(o, v)),
        ], g: 10, min: true),
      ),
      if (o.m.s('alasan').isNotEmpty) kotakAwas('Diminta melengkapi: ${o.m.s('alasan')}'),
      row([
        Expanded(child: Pil('Lihat Dokumen', () => _dokumen(o), icon: Symbols.description)),
        Expanded(child: Pil('Lihat QRIS', () => _rekening(o), icon: Symbols.qr_code_2)),
      ]),
      Pil('Detail EO & Riwayat', () => _detail(o), bg: AppColors.surfaceContainerLow, fg: AppColors.onSurface, border: AppColors.outlineVariant, icon: Symbols.badge),
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6, children: [
          Expanded(child: Pil('Tolak', () async {
            final a = await mintaTeks(context, 'Tolak ${o.nama}', hint: 'Tulis alasan penolakan', ya: 'Tolak EO', bahaya: true, cepat: const ['Nama rekening berbeda', 'Telepon tidak bisa dihubungi', 'Dokumen tidak terbaca']);
            if (a != null) _putus(o, 'ditolak', '${o.nama} ditolak. Alasan sudah dikirim.', alasan: a);
          }, bg: AppColors.errorContainer, fg: AppColors.onErrorContainer)),
          Expanded(child: Pil('Lengkapi', () async {
            final a = await mintaTeks(context, 'Minta lengkapi data', hint: 'Berkas apa yang kurang?', ya: 'Kirim permintaan', cepat: const ['Unggah NIB', 'Perbarui KTP penanggung jawab', 'Perbaiki nomor rekening']);
            if (a != null) _putus(o, 'menunggu', 'Permintaan kelengkapan dikirim ke ${o.nama}.', alasan: a);
          }, bg: AppColors.warningContainer, fg: AppColors.onWarningContainer)),
          Expanded(child: Pil.utama('Setujui', () async {
            if (await tanya(context, 'Setujui ${o.nama}?', 'EO bisa mengajukan event setelah disetujui.', ya: 'Ya, setujui', ikon: Symbols.verified_user)) _putus(o, 'terverifikasi', '${o.nama} sudah terverifikasi.');
          })),
        ]),
      ),
    ];
  }

  void _dokumen(Organisasi o) => bukaRincian(context, 'Pratinjau Dokumen', o.nama, [
        teks(o.dokumen.isEmpty ? 'Belum diunggah' : o.dokumen, AppText.mono, c: AppColors.primary),
        if (berkasAsli(o.m.s('berkasDok'))) Tap(onTap: () => lihatGambar(context, o.m.s('berkasDok'), judul: 'Dokumen'), child: RoundedImage(o.m.s('berkasDok'), height: 220, radius: 16)),
        Box(
          radius: 16,
          color: AppColors.surfaceContainerLow,
          border: AppColors.outlineVariant,
          padding: const EdgeInsets.all(20),
          child: col([const Center(child: Ic(Symbols.picture_as_pdf, size: 40, color: AppColors.primary)), teks('${o.m.s('jenisDok')} atas nama ${o.nama}, penanggung jawab ${o.pj}.', AppText.bodyMd, c: redup, a: TextAlign.center)], min: true),
        ),
      ]);

  void _rekening(Organisasi o) {
    final r = o.rekening.split(' a.n. ');
    bukaRincian(context, 'QRIS & Rekening', o.nama, [
      if (o.m.s('qris').isNotEmpty) Center(child: RoundedImage(o.m.s('qris'), width: 180, height: 180, radius: 12)) else if (o.rekening.isNotEmpty) Center(child: Box(radius: 16, color: Colors.white, border: AppColors.outlineVariant, padding: const EdgeInsets.all(14), child: KodeQr('BOOTHHUB-CONTOH|QRIS|${o.id}', size: 150))),
      Box(radius: 16, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.all(16), child: col([teks(o.rekening.isEmpty ? 'Belum diisi' : r.first, AppText.headlineMd), if (r.length > 1) teks('a.n. ${r[1]}', AppText.bodyMd, c: redup)], g: 4, min: true)),
      teks('UMKM membayar tagihan booth ke QRIS panitia ini.', AppText.labelSm, c: redup),
    ]);
  }

  void _detail(Organisasi o) {
    final d = o.m.j('detail'), tunggak = store.fee.where((f) => f.s('orgId') == o.id && f.s('status') == 'Terlambat').fold(0, (a, f) => a + f.i('fee'));
    bukaRincian(context, o.nama, 'PJ: ${o.pj} • ${o.hp}', [
      kotakIsi('Dokumen Legalitas & Rekening', d.s('dokumen')),
      kotakIsi('Riwayat Event', d.s('riwayat')),
      IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [Expanded(child: kotakIsi('Rating UMKM', d.s('rating'))), Expanded(child: kotakIsi('Jumlah Kendala', d.s('kendala')))])),
      Box(radius: 16, color: AppColors.primaryContainer.withValues(alpha: .3), border: AppColors.outlineVariant, padding: const EdgeInsets.all(12), child: col([teks('Tunggakan Fee Platform', AppText.labelSm, c: AppColors.onPrimaryContainer), teks(tunggak == 0 ? 'Rp0 (Tidak ada tunggakan)' : rp(tunggak), AppText.titleMd, c: tunggak == 0 ? null : AppColors.error)], g: 2, min: true)),
      Pil('Hubungi via WhatsApp', () => openWhatsApp(context, o.hp, text: 'Halo ${o.pj}, kami dari BoothHub.'), icon: Symbols.chat),
    ]);
  }
}

/// Judul halaman dipakai ulang oleh layar pemilik lain.
Widget judulPemilik(String a, String b) => judulBesar(a, b);
