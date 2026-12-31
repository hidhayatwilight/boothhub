import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../util/dokumen.dart';
import '../../widgets/kit.dart';
import '../eo/dasar.dart' show judulBesar, kotakIkon;
import 'dasar.dart';

/// Satu kelompok event pada data contoh analisis.
/// (musim, jenis, kota, dagangan, usia bulan, event, umkm, booth, isi %, peminat, fee juta)
typedef _G = (int, int, int, int, int, int, int, double, double, double, double);
const _data = <_G>[
  (1, 2, 1, 1, 2, 12, 72, 48, 99, 1.42, 5.6),
  (3, 1, 1, 1, 5, 6, 34, 44, 95, 1.20, 2.6),
  (2, 1, 2, 2, 4, 4, 20, 38, 82, 1.06, 1.4),
  (4, 1, 3, 1, 2, 5, 16, 30, 38, .68, 1.0),
  (4, 1, 2, 3, 1, 2, 8, 32, 60, .90, .6),
  (5, 2, 1, 2, 3, 7, 36, 42, 86, 1.44, 2.6),
  (5, 1, 1, 3, 2, 8, 42, 43, 86, 1.48, 3.1),
  (5, 1, 3, 4, 5, 4, 20, 43, 86.25, 1.45, 1.5),
  (5, 1, 1, 1, 9, 9, 44, 40, 78, 1.12, 3.2),
  (1, 2, 2, 1, 11, 6, 31, 45, 96, 1.35, 2.4),
];

const _peringkat = [
  {'nama': 'Pasar Ramadan Masjid Al-Falah', 'eo': 'Paguyuban UMKM Solo Raya', 'cap': 'Peak', 'isi': 100, 'peminat': 1.45, 'hari': '5 hari', 'musim': 'Ramadan', 'rating': '4,8', 'kendala': 1, 'f': [1, 2, 1, 1], 'ket': 'Performa terbaik: keterisian 100% dalam 5 hari dengan keluhan minimal.'},
  {'nama': 'Pekan UMKM Solo Raya', 'eo': 'Karya Fest Indonesia', 'cap': 'Normal', 'isi': 92, 'peminat': 1.08, 'hari': '11 hari', 'musim': 'Biasa', 'rating': '4,6', 'kendala': 2, 'f': [5, 1, 1, 2], 'ket': 'Keterisian stabil 92%, paket daya 900W dominan.'},
  {'nama': 'Bazar Awal Tahun Taman Kota', 'eo': 'Komunitas Kuliner Taman', 'cap': 'Perlu perhatian', 'isi': 38, 'peminat': .62, 'hari': '–', 'musim': 'Akhir tahun', 'rating': '3,4', 'kendala': 9, 'f': [4, 1, 3, 1], 'ket': 'Rating 3,4, ada 9 kendala listrik dan sepi pengunjung, keterisian 38%.'},
];

const _rekomendasi = [
  ('UMKM Kuliner', 'Aktif', '“Ramadan = musim ramai. Booth biasanya habis dalam 5 hari. Daftar paling lambat H-12.”', 'Kartu katalog dan Detail Event'),
  ('UMKM Semua', 'Aktif', '“Awal tahun pilihan booth masih banyak, cocok untuk mencoba jualan pertama.”', 'Lencana “Masih longgar”'),
  ('UMKM Kuliner', 'Terjadwal', 'Pengingat 3 minggu sebelum Ramadan', 'Notifikasi + WhatsApp, terjadwal 18 Jan 2027'),
  ('EO', 'Aktif', '“Event sejenis rata-rata penuh 9 hari. Buka pendaftaran +/- 21 hari sebelum event.”', 'Laporan & Analisis EO (tanpa nama EO lain)'),
  ('EO', 'Aktif', '“Saat peak, sarankan daya 900W/1300W untuk kuliner (kendala listrik tinggi).”', 'Kartu rekomendasi EO'),
];

class AnalisisPemilik extends StatefulWidget {
  const AnalisisPemilik({super.key});
  @override
  State<AnalisisPemilik> createState() => _AnalisisPemilikState();
}

class _AnalisisPemilikState extends State<AnalisisPemilik> {
  static const _periode = ['6 bulan terakhir', '3 bulan', '12 bulan'], _bulan = [6, 3, 12];
  static const _pilihan = [
    ('Musim', ['Semua', 'Ramadan', 'Syawal', 'Libur sekolah', 'Akhir tahun', 'Biasa']),
    ('Jenis event', ['Semua', 'Komersial', 'Sosial (masjid, kampus, warga)']),
    ('Wilayah', ['Semua kota', 'Surakarta', 'Sukoharjo', 'Yogyakarta']),
    ('Jenis dagangan', ['Semua', 'Kuliner & Minuman', 'Fashion', 'Kerajinan', 'Jasa']),
  ];
  int _tab = 0, _p = 0, _pPakai = 0, _urut = 0, _grup = 0;
  List<int> _f = [0, 0, 0, 0], _pakai = [0, 0, 0, 0];

  bool _lolos(List<int> x) => [for (var i = 0; i < 4; i++) _pakai[i] == 0 || _pakai[i] == x[i]].every((v) => v);
  List<_G> get _baris => [for (final g in _data) if (g.$5 <= _bulan[_pPakai] && _lolos([g.$1, g.$2, g.$3, g.$4])) g];

  @override
  Widget build(BuildContext context) => LayarPemilik(judul: 'Analisis Lintas Event', nav: 3, isi: [
        col([judulBesar('Analisis Lintas Event', 'Pola permintaan booth, musim, dan kendala dari semua event dan EO.'), teks('Data contoh • Dihitung ulang tiap malam & saat event selesai', AppText.labelSm, c: redup)], g: 6, min: true),
        Box(radius: 12, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.all(14), child: row([const Padding(padding: EdgeInsets.only(top: 2), child: Ic(Symbols.shield, size: 20, color: AppColors.primary)), Expanded(child: teks('Semua angka bersifat agregat. Tidak ada rincian transaksi per UMKM.', AppText.bodyMd, c: redup))], g: 10, top: true)),
        Box(
          radius: 99,
          color: AppColors.surfaceContainer,
          border: AppColors.outlineVariant,
          padding: const EdgeInsets.all(4),
          child: row([
            for (final (i, t) in const ['Ringkasan', 'Musim', 'Kendala', 'Saran'].indexed)
              Expanded(
                child: Tap(
                  onTap: () => setState(() => _tab = i),
                  child: AnimatedContainer(duration: const Duration(milliseconds: 240), curve: Curves.easeOutCubic, constraints: const BoxConstraints(minHeight: 46), padding: const EdgeInsets.symmetric(horizontal: 6), alignment: Alignment.center, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: i == _tab ? 1 : 0), borderRadius: BorderRadius.circular(99)), child: FittedBox(fit: BoxFit.scaleDown, child: teks(t, AppText.labelSm, c: i == _tab ? AppColors.onPrimary : redup))),
                ),
              ),
          ], g: 4),
        ),
        ganti(_tab, col(switch (_tab) { 0 => _ringkasan(), 1 => _musim(), 2 => _kendala(), _ => _saran() }, g: 24, min: true)),
      ]);

  // ───────────── Ringkasan ─────────────
  List<Widget> _ringkasan() {
    final b = _baris, n = b.fold(0, (a, g) => a + g.$6);
    double rata(double Function(_G) f) => n == 0 ? 0 : b.fold(0.0, (a, g) => a + f(g) * g.$6) / n;
    final cukup = n >= store.param.i('minEvent');
    final umkm = b.fold(0, (a, g) => a + g.$7);
    String k2(double v) => v.toStringAsFixed(2).replaceAll('.', ',');
    Widget pilih(String t, List<String> o, int v, ValueChanged<int> f) => Expanded(child: col([teks(t, AppText.labelSm, c: redup), DesignSelect(options: o, value: v, minHeight: 46, onChanged: (x) => setState(() => f(x)))], g: 4, min: true));
    Widget stat(IconData i, String t, String v, String naik, {Color bg = AppColors.primaryContainer, Color fg = AppColors.primary, Color? w}) => Expanded(
          child: Kartu([
            Align(alignment: Alignment.centerLeft, child: kotakIkon(i, bg: bg, fg: fg, s: 38, r: 16, isi: true)),
            col([teks(t, AppText.labelSm, c: redup, max: 1), row([Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: teks(cukup ? v : '–', AppText.headlineMd, c: w))), if (cukup) teks('↑ $naik%', AppText.labelSm, c: AppColors.success)], jb: true)], g: 2, min: true),
          ], gap: 8, padding: const EdgeInsets.all(14), shadow: AppShadows.sm),
        );
    return [
      Kartu([
        row([pilih('Periode', _periode, _p, (x) => _p = x), pilih(_pilihan[0].$1, _pilihan[0].$2, _f[0], (x) => _f[0] = x)], top: true),
        row([for (final i in [1, 2]) pilih(_pilihan[i].$1, _pilihan[i].$2, _f[i], (x) => _f[i] = x)], top: true),
        row([pilih(_pilihan[3].$1, _pilihan[3].$2, _f[3], (x) => _f[3] = x)]),
        row([
          Expanded(child: Pil.garis('Atur Ulang', () => setState(() {
                _p = _pPakai = 0;
                _f = [0, 0, 0, 0];
                _pakai = [0, 0, 0, 0];
              }), besar: true)),
          Expanded(child: Pil.utama('Terapkan Filter', () {
            setState(() {
              _pPakai = _p;
              _pakai = [..._f];
            });
            showInfo(context, 'Filter diterapkan ke ringkasan dan peringkat event.');
          }, besar: true)),
        ]),
      ], radius: 12, gap: 10),
      if (!cukup) catatanKotak('Data belum cukup. Hanya $n event cocok dengan filter ini.', icon: Symbols.info),
      ganti('$_pPakai$_pakai', col([
        row([stat(Symbols.storefront, 'Total UMKM', '$umkm', '12'), stat(Symbols.calendar_month, 'Event Selesai', '$n', '9')]),
        row([stat(Symbols.bar_chart, 'Rata-rata Booth', '${rata((g) => g.$8).round()}', '5'), stat(Symbols.star, 'Tingkat Isi', '${rata((g) => g.$9).round()}%', '6', bg: AppColors.warningContainer, fg: AppColors.warning)]),
        row([stat(Symbols.trending_up, 'Peminat per Booth', k2(rata((g) => g.$10)), '11', w: AppColors.primary), stat(Symbols.account_balance_wallet, 'Total Fee Platform', 'Rp${koma(b.fold(0.0, (a, g) => a + g.$11))} jt', '14', bg: AppColors.successContainer, fg: AppColors.onSuccessContainer)]),
      ], min: true)),
      Kartu([
        row([Expanded(child: teks('Perbandingan Performa', AppText.titleMd)), _legenda('UMKM', AppColors.primary), _legenda('Event (48)', AppColors.accentYellow)], g: 12),
        _gambar(172, (t) => _Performa(t)),
      ], shadow: AppShadows.sm),
      Kartu([
        row([kotakIkon(Symbols.insights, s: 34, r: 16), Expanded(child: teks('Pola dari Semua Event', AppText.titleMd, max: 1)), const Chipi('48 event')]),
        Box(
          radius: 12,
          color: AppColors.primaryContainer.withValues(alpha: .45),
          border: AppColors.primary.withValues(alpha: .3),
          padding: const EdgeInsets.all(12),
          child: col([
            row([Expanded(child: teks('Usaha kuliner paling banyak butuh listrik 101–400 W', AppText.labelLg)), Chipi('62%', bg: AppColors.primary.withValues(alpha: .1), fg: AppColors.primary, px: 8, style: AppText.labelSm.mono)], top: true),
            teks('Mayoritas tenant kuliner membawa penghangat, blender, atau kulkas mini di rentang 101–400 W.', AppText.bodyMd, c: redup),
            _porsi(const [19, 62, 19], const [AppColors.outline, AppColors.primary, AppColors.warning], 10),
            row([teks('≤100 W: 19%', AppText.labelSm, c: redup), Flexible(child: teks('101–400 W: 62%', AppText.labelSm.semibold, c: AppColors.primary, a: TextAlign.center)), teks('>400 W: 19%', AppText.labelSm)], jb: true, g: 2),
          ], min: true),
        ),
        for (final (i, w, a, b) in const [(Symbols.schedule, AppColors.primary, 'Booth penuh rata-rata H-5 saat Peak Season', 'Kategori kuliner & minuman terisi 1,4× lebih cepat dibanding kategori lain.'), (Symbols.bolt, AppColors.warning, '36% kendala lapangan terkait kelistrikan', 'Sering terjadi pada event yang hanya menyediakan paket daya ≤100 W untuk kuliner.')])
          Box(radius: 12, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: row([Padding(padding: const EdgeInsets.only(top: 2), child: Ic(i, size: 18, color: w)), Expanded(child: col([teks(a, AppText.labelLg), teks(b, AppText.bodyMd, c: redup)], g: 2, min: true))], g: 10, top: true)),
      ], shadow: AppShadows.sm, gap: 10),
      _catatan(),
    ];
  }

  Widget _catatan() => Box(
        radius: 12,
        color: AppColors.surfaceContainerLow,
        border: AppColors.outlineVariant,
        padding: const EdgeInsets.all(16),
        child: col([
          teks('Catatan Data', AppText.titleMd),
          teks('•  Rekomendasi hanya dibuat dari kelompok dengan minimal ${store.param.i('minEvent')} event.', AppText.bodyMd, c: redup),
          teks('•  Event yang dibatalkan tidak dihitung.', AppText.bodyMd, c: redup),
          Pil.garis('Unduh CSV', () {
            String m(int i, int v) => _pilihan[i].$2[v];
            final csv = ['Musim;Jenis Event;Wilayah;Dagangan;Event;UMKM;Rata-rata Booth;Tingkat Isi %;Peminat per Booth;Fee (juta)', for (final g in _baris) [m(0, g.$1), m(1, g.$2), m(2, g.$3), m(3, g.$4), g.$6, g.$7, g.$8, g.$9, g.$10, g.$11].map((x) => '$x'.replaceAll('.', ',')).join(';')].join('\r\n');
            unduh(context, 'Analisis_Lintas_Event_2026.csv', utf8.encode('\uFEFF$csv'), 'text/csv');
          }, icon: Symbols.download, besar: true),
        ], min: true),
      );

  Widget _legenda(String t, Color w) => row([Box(width: 10, height: 10, radius: 9, color: w), teks(t, AppText.labelSm, c: redup)], g: 6, min: true);
  Widget _porsi(List<int> n, List<Color> w, double t) => ClipRRect(borderRadius: BorderRadius.circular(99), child: SizedBox(height: t, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final (i, x) in n.indexed) Expanded(flex: x, child: ColoredBox(color: w[i]))])));
  Widget _gambar(double h, CustomPainter Function(double) p) => TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 1000), curve: Curves.easeOutCubic, builder: (_, t, _) => CustomPaint(painter: p(t), child: SizedBox(height: h, width: double.infinity)));

  // ───────────── Musim ─────────────
  List<Widget> _musim() {
    const k = [('Ramadan • Kuliner & Minuman', '12 event • Penuh 5 hari', 'Peak', '1,42', '100%'), ('Libur sekolah • Kuliner', '6 event • Penuh 7 hari', 'Peak', '1,20', '96%'), ('Syawal • Fashion', '4 event • Penuh 10 hari', 'Normal', '1,06', '82%'), ('Awal tahun • Semua', '5 event • Penuh –', 'Off-season', '0,68', '34%'), ('Akhir tahun • Kerajinan', '2 event • Tidak dipakai rekomendasi', 'Data belum cukup', '–', '–')];
    return [
      Kartu([
        row([teks('Klasifikasi Musim', AppText.titleMd), Tap(onTap: () => context.push('/pemilik/parameter'), child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: teks('Atur Ambang', AppText.labelSm, c: AppColors.primary)))], jb: true),
        teks('Peak: terisi ≥ 85% dalam 7 hari • Off-season: < 40% pada H-7 • < ${store.param.i('minEvent')} event: Data belum cukup.', AppText.bodyMd, c: redup),
        for (final (a, b, c, d, e) in k)
          Builder(builder: (_) {
            final off = c == 'Off-season', kurang = c == 'Data belum cukup', fg = off ? AppColors.onWarningContainer : null;
            return Box(
              radius: 6,
              color: switch (c) { 'Peak' => AppColors.primaryContainer.withValues(alpha: .5), 'Normal' => AppColors.surfaceContainerLow, 'Off-season' => AppColors.warningContainer.withValues(alpha: .5), _ => AppColors.surfaceContainer },
              padding: const EdgeInsets.all(12),
              child: col([
                row([
                  Expanded(child: col([teks(a, AppText.labelLg, c: fg), teks(b, AppText.bodyMd, c: fg ?? redup)], g: 0, min: true)),
                  Flexible(flex: 0, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 130), child: switch (c) { 'Peak' => Chipi(c, bg: AppColors.primary.withValues(alpha: .1), fg: AppColors.primary, px: 16, py: 9), 'Normal' => Chipi(c, bg: AppColors.surfaceContainer, fg: AppColors.onSurface, px: 16, py: 9), 'Off-season' => Chipi(c, bg: AppColors.warningContainer, fg: AppColors.onWarningContainer, px: 16, py: 9), _ => Chipi(c, bg: AppColors.surfaceContainerLowest, fg: redup, border: AppColors.outlineVariant, px: 14, py: 9) })),
                ], top: true),
                const Hairline(),
                row([Flexible(child: teks('Peminat/Booth $d', AppText.mono, c: kurang ? redup : fg)), Flexible(child: teks('Terisi H-7: $e', AppText.mono, c: kurang ? redup : fg))], jb: true),
              ], g: 6, min: true),
            );
          }),
      ], radius: 12, gap: 8),
      Kartu([
        row([Expanded(child: teks('Tren Permintaan & Lead Time', AppText.titleMd)), Chipi('H-12', px: 16, py: 8, style: AppText.mono)]),
        _gambar(150, (t) => _Tren(t)),
        Wrap(spacing: 12, runSpacing: 6, children: [_legenda('Peminat per Booth', AppColors.primary), _legenda('Lead Time (hari)', AppColors.outline), _legenda('Peak', AppColors.primaryContainer), _legenda('Off', AppColors.warningContainer)]),
        teks('Puncak 6 bulan terakhir: Desember (Libur Akhir Tahun), rasio peminat 1,36 per booth. UMKM mendaftar rata-rata H-12; saat peak lebih awal, H-18.', AppText.bodyMd, c: redup),
      ], radius: 12, gap: 8),
      Kartu([
        teks('Daya Listrik & Jenis Dagangan', AppText.titleMd),
        teks('Porsi Booth Terjual Berdasarkan Daya Listrik (Ramadan)', AppText.labelSm, c: redup),
        _porsi(const [21, 48, 31], const [AppColors.outline, AppColors.primary, AppColors.secondary], 12),
        row([teks('450W: 21%', AppText.labelSm, c: redup), teks('900W: 48%', AppText.labelSm.semibold, c: AppColors.primary), teks('1300W: 31%', AppText.labelSm)], jb: true),
        const Hairline(),
        teks('Jenis Dagangan Terbanyak Mendaftar', AppText.labelSm, c: redup),
        _bar('Kuliner & Minuman', 44, AppColors.primary, cap: '44% • Sering habis'),
        _bar('Fashion', 26, AppColors.secondary),
        _bar('Kerajinan', 17, AppColors.outline),
        _bar('Jasa', 11, AppColors.outlineVariant),
        teks('Saat Ramadan, booth daya 900W paling banyak dipilih dan kuota kuliner habis di 9 dari 12 event.', AppText.bodyMd, c: redup),
      ], radius: 12, gap: 10),
    ];
  }

  Widget _bar(String t, int n, Color w, {String? cap, Color? fg}) => col([row([Expanded(child: teks(t, AppText.bodyMd)), cap == null ? teks('$n%', AppText.mono, c: fg) : Chipi.salah(cap)]), Batang(n / 100, warna: w, latar: AppColors.surfaceContainer)], g: 4, min: true);

  // ───────────── Kendala ─────────────
  List<Widget> _kendala() {
    final kunci = ['isi', 'peminat', 'kendala'][_urut];
    final l = [for (final e in _peringkat) if ((e['cap'] == 'Perlu perhatian') == (_grup == 1) && _lolos(e['f']! as List<int>)) e]..sort((a, b) => (b[kunci]! as num).compareTo(a[kunci]! as num));
    return [
      Kartu([
        teks('Rekap Kendala & Rating', AppText.titleMd),
        _bar('Kelistrikan', 36, AppColors.error, fg: AppColors.error),
        _bar('Kebersihan', 24, AppColors.warning),
        _bar('Sepi pengunjung', 21, AppColors.primary),
        _bar('Lainnya', 19, AppColors.outline),
        const Hairline(),
        row([for (final (a, b) in const [('Sosial (142 ulasan)', '4,6 / 5,0'), ('Komersial (218 ulasan)', '4,3 / 5,0')]) Expanded(child: Box(radius: 6, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.all(10), child: col([teks(a, AppText.labelSm, c: redup, max: 1), teks(b, AppText.mono)], g: 0, min: true)))]),
        catatanKotak('Kendala listrik naik saat peak. Sarankan EO menyediakan daya 900W & 1300W untuk kuliner.', icon: Symbols.warning, bg: AppColors.warningContainer, fg: AppColors.onWarningContainer),
      ], radius: 12, gap: 12),
      col([
        teks('Peringkat Event', AppText.titleMd),
        DesignSelect(options: const ['Keterisian tertinggi', 'Peminat/Booth tertinggi', 'Kendala terbanyak'], value: _urut, minHeight: 46, onChanged: (v) => setState(() => _urut = v)),
        row([for (final (i, t) in const ['Paling sukses', 'Perlu perhatian'].indexed) Expanded(child: Saring(t, i == _grup, () => setState(() => _grup = i), bg: AppColors.surfaceContainerLowest, minHeight: 46))], g: 6),
        if (l.isEmpty) const Kosong(Symbols.search_off, 'Tidak ada event', 'Ubah filter di tab Ringkasan.'),
        for (final e in l) KeyedSubtree(key: ValueKey(e['nama']), child: _peringkatKartu(e)),
      ], g: 10, min: true),
    ];
  }

  Widget _peringkatKartu(Map<String, Object> e) {
    final buruk = e['cap'] == 'Perlu perhatian', m = buruk ? AppColors.error : null;
    Widget s(String k, String v, {Color? c, bool mono = true}) => Expanded(child: col([teks(k, AppText.labelSm, c: redup, max: 1), teks(v, mono ? AppText.mono : AppText.bodyMd, c: c)], g: 0, min: true));
    return Kartu([
      row([Expanded(child: col([teks('${e['nama']}', AppText.titleMd), teks('EO: ${e['eo']}', AppText.bodyMd, c: redup)], g: 2, min: true)), Chipi('${e['cap']}', bg: buruk ? AppColors.errorContainer : (e['cap'] == 'Peak' ? AppColors.primary.withValues(alpha: .1) : AppColors.surfaceContainer), fg: buruk ? AppColors.onErrorContainer : (e['cap'] == 'Peak' ? AppColors.primary : AppColors.onSurface), px: 14, py: 8)], top: true),
      const Hairline(),
      row([s('Keterisian', '${e['isi']}%', c: m), s('Peminat/Booth', (e['peminat']! as double).toStringAsFixed(2).replaceAll('.', ','), c: buruk ? null : AppColors.primary), s('Hari penuh', '${e['hari']}')], top: true),
      row([s('Musim', '${e['musim']}', mono: false), s('Rating', '${e['rating']}', c: m), s('Kendala', '${e['kendala']}', c: m)], top: true),
    ], radius: 12, gap: 8, border: buruk ? AppColors.error : AppColors.outlineVariant, onTap: () => bukaRincian(context, '${e['nama']}', 'EO: ${e['eo']}', [
          Box(radius: 6, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.all(12), child: teks('${e['ket']}', AppText.bodyMd)),
          Pil.utama('Buka Kelola EO', () {
            Navigator.of(context, rootNavigator: true).pop();
            context.go('/pemilik');
          }),
        ]));
  }

  // ───────────── Rekomendasi ─────────────
  List<Widget> _saran() {
    final mati = store.param.j('saranMati');
    return [
      col([
        col([teks('Rekomendasi yang Dikirim', AppText.titleMd), teks('Otomatis menyesuaikan ketika label musim berubah.', AppText.bodyMd, c: redup)], g: 2, min: true),
        for (final (i, (a, s, b, c)) in _rekomendasi.indexed)
          Builder(builder: (_) {
            final off = mati['$i'] == true;
            return Kartu([
              row([teks(a, AppText.labelSm, c: AppColors.primary), off ? Chipi('Nonaktif', bg: AppColors.surfaceContainer, fg: redup) : (s == 'Aktif' ? Chipi.sukses(s) : Chipi.awas(s))], jb: true),
              teks(b, AppText.bodyMd),
              teks('Tampil di: $c', AppText.labelSm, c: redup),
              row([
                Expanded(child: Pil('Pratinjau', () => bukaRincian(context, a, 'Pratinjau tampilan', [catatanKotak(b.replaceAll(RegExp('[“”]'), ''), icon: Symbols.tips_and_updates)]))),
                Expanded(child: Pil.garis(off ? 'Aktifkan' : 'Nonaktifkan', () => store.ubahParam({'saranMati': {...mati, '$i': !off}}))),
              ]),
            ], radius: 12, gap: 8);
          }),
      ], g: 10, min: true),
    ];
  }
}

void _tulis(Canvas c, String s, Offset p, TextStyle st, {bool kanan = false}) {
  final tp = TextPainter(text: TextSpan(text: s, style: st), textDirection: TextDirection.ltr)..layout();
  tp.paint(c, Offset(kanan ? p.dx - tp.width : p.dx - tp.width / 2, p.dy - tp.height / 2));
}

/// Garis yang tergambar dari kiri ke kanan sesuai [t].
void _garis(Canvas c, List<Offset> p, Color w, double tebal, double t, {bool putus = false, bool titik = true}) {
  final path = Path()..addPolygon(p, false);
  final cat = Paint()
    ..color = w
    ..style = PaintingStyle.stroke
    ..strokeWidth = tebal
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  for (final m in path.computeMetrics()) {
    final ujung = m.length * t;
    if (!putus) {
      c.drawPath(m.extractPath(0, ujung), cat);
    } else {
      for (var d = 0.0; d < ujung; d += 10) {
        c.drawPath(m.extractPath(d, (d + 5).clamp(0, ujung)), cat);
      }
    }
  }
  if (titik) {
    for (final (i, o) in p.indexed) {
      if (t >= i / (p.length - 1) - .02) c.drawCircle(o, 4, Paint()..color = w);
    }
  }
}

class _Performa extends CustomPainter {
  _Performa(this.t);
  final double t;
  @override
  void paint(Canvas c, Size s) {
    final kx = s.width / 320, ky = s.height / 140, st = AppText.px(10, lineHeight: 12).c(redup);
    Offset o(double x, double y) => Offset(x * kx, y * ky);
    for (final (i, y) in const [18.0, 48.0, 78.0, 108.0].indexed) {
      c.drawLine(o(36, y), o(302, y), Paint()..color = AppColors.outlineVariant);
      _tulis(c, '${150 - i * 50}', o(28, y), st, kanan: true);
    }
    for (final (i, x) in const [56.0, 176.0, 296.0].indexed) {
      _tulis(c, const ['Okt', 'Nov', 'Des'][i], o(x, 126), st);
    }
    _garis(c, [o(56, 52), o(176, 38), o(296, 24)], AppColors.primary, 2.5, t);
    _garis(c, [o(56, 89), o(176, 84), o(296, 79)], AppColors.accentYellow, 2.5, t);
  }

  @override
  bool shouldRepaint(_Performa o) => o.t != t;
}

class _Tren extends CustomPainter {
  _Tren(this.t);
  final double t;
  @override
  void paint(Canvas c, Size s) {
    final kx = s.width / 320, ky = s.height / 132, st = AppText.px(10, lineHeight: 12).c(redup);
    Offset o(double x, double y) => Offset(x * kx, y * ky);
    void zona(double x, double w, Color k) => c.drawRect(Rect.fromPoints(o(x, 14), o(x + w, 104)), Paint()..color = k.withValues(alpha: .8));
    zona(16, 48, AppColors.primaryContainer);
    zona(64, 48, AppColors.surfaceContainerLow);
    zona(112, 52, AppColors.warningContainer);
    zona(164, 96, AppColors.surfaceContainerLow);
    zona(260, 48, AppColors.primaryContainer);
    c.drawLine(o(16, 104), o(308, 104), Paint()..color = AppColors.outlineVariant);
    _garis(c, [o(40, 56), o(88, 68), o(138, 84), o(188, 66), o(236, 52), o(284, 38)], AppColors.outline, 2, t, putus: true, titik: false);
    _garis(c, [o(40, 48), o(88, 64), o(138, 82), o(188, 58), o(236, 42), o(284, 24)], AppColors.primary, 3, t, titik: false);
    for (final (i, x) in const [40.0, 88.0, 138.0, 188.0, 236.0, 284.0].indexed) {
      _tulis(c, const ['Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'][i], o(x, 118), st);
    }
  }

  @override
  bool shouldRepaint(_Tren o) => o.t != t;
}
