import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../util/dokumen.dart';
import '../../widgets/kit.dart';
import 'dasar.dart';

/// Isi laporan satu event. Dihitung dari data pendaftaran, scan QR, kendala,
/// dan ulasan; event lama memakai rekap yang sudah tersimpan.
class DataLaporan {
  DataLaporan(this.id, this.nama, this.terisi, this.total, this.hadir, this.terlambat, this.absen, this.rating, this.ulasan, this.gross, this.baris, this.kendala, this.reviews, this.catatan, this.saran, {this.hari = '', this.tanggal = ''});
  final String id, nama, catatan, hari, tanggal;
  final int terisi, total, hadir, terlambat, absen, ulasan, gross;
  final double rating;
  final List<Json> baris, kendala, reviews;
  final List<String> saran;
  int get tenant => hadir + terlambat + absen;
  int get fee => (gross * persen / 100).round();
  int get bersih => gross - fee;
  static int get persen => store.feePersen;

  factory DataLaporan.arsip(Json a) => DataLaporan(a.s('id'), a.s('nama'), a.i('terisi'), a.i('total'), a.i('hadir'), a.i('terlambat'), a.i('absen'), a.d('rating'), a.i('ulasan'), a.i('gross'), a.lj('baris'), a.lj('kendala'), a.lj('reviews'), store.catatan.containsKey(a.s('id')) ? store.catatan.s(a.s('id')) : a.s('catatan'), a.ls('saran'));

  static int _menit(String j) {
    final p = j.split(RegExp('[.:]'));
    return (int.tryParse(p.first) ?? 0) * 60 + (p.length > 1 ? int.tryParse(p[1].substring(0, 2)) ?? 0 : 0);
  }

  factory DataLaporan.event(EventB e) {
    final h = store.hariKe(e), l = store.daftarEvent(e.id).where((d) => d.lunas).toList()..sort((a, b) => a.booth.length == b.booth.length ? a.booth.compareTo(b.booth) : (a.booth[0] == b.booth[0] ? a.booth.length - b.booth.length : a.booth.compareTo(b.booth)));
    final buka = _menit(e.jam), kd = store.semuaKendala.where((k) => k.eventId == e.id).toList(), ul = store.ulasanEvent(e.id);
    final mulai = store.faseEvent(e) != 'sebelum';
    var hadir = 0, telat = 0, absen = 0;
    final baris = <Json>[];
    for (final d in l) {
      final j = (d.hadir['$h'] ?? '').toString();
      final st = j.isEmpty ? (mulai ? 'Tidak Hadir' : 'Belum Mulai') : (_menit(j) > buka ? 'Terlambat' : 'Hadir');
      if (j.isEmpty) absen++;
      if (st == 'Hadir') hadir++;
      if (st == 'Terlambat') telat++;
      final n = kd.where((k) => k.daftarId == d.id || k.booth == d.booth).length;
      final u = ul.where((u) => u.s('nama') == d.usaha).firstOrNull;
      baris.add({'booth': d.booth, 'umkm': d.usaha, 'jenis': d.jenis, 'paket': d.paket, 'harga': d.harga, 'status': st, 'jam': j, 'kendala': n, 'menit': 0, 'nilai': u?.i('nilai') ?? 0});
    }
    final rating = ul.isEmpty ? 0.0 : ul.fold(0, (a, u) => a + u.i('nilai')) / ul.length;
    final terisi = store.terisi(e), total = store.jumlahBooth(e);
    final kat = <String, int>{};
    for (final k in kd) {
      for (final x in k.kategori) {
        kat[x] = (kat[x] ?? 0) + 1;
      }
    }
    final sering = (kat.entries.toList()..sort((a, b) => b.value - a.value)).firstOrNull;
    final laris = <String, int>{};
    for (final d in l) {
      laris[d.paket] = (laris[d.paket] ?? 0) + 1;
    }
    final top = (laris.entries.toList()..sort((a, b) => b.value - a.value)).firstOrNull;
    return DataLaporan(e.id, e.nama, terisi, total, hadir, telat, absen, rating, ul.length, l.fold(0, (a, d) => a + d.harga), baris, [
      for (final k in kd) {'jenis': k.kategori.join(', '), 'booth': k.booth, 'lama': k.status == 'Selesai' ? 'Selesai' : k.lama.replaceFirst('Menunggu ', ''), 'hasil': k.status == 'Selesai' ? 'Selesai, ${k.catatan.isEmpty ? 'sudah ditangani' : k.catatan}' : '${k.status}. ${k.isi}'},
    ], [
      for (final u in ul) {'author': '${u.s('nama')} (${u.s('booth').split(' • ').first})', 'score': '${u.i('nilai')} / 5', 'quote': u.s('isi')},
    ], store.catatan.s(e.id), [
      if (top != null && terisi / total >= .7) 'Tambah kuota ${top.key} karena paling banyak dipilih (${top.value} dari ${l.length} booth).',
      if (sering != null) 'Siapkan penanganan ${sering.key.toLowerCase()} lebih awal, kategori kendala terbanyak (${sering.value} laporan).',
      if (absen > 0 && mulai) 'Kirim pengingat H-1 ke tenant, $absen booth belum check-in di hari ke-$h.',
      if (terisi / total < .7) 'Buka pendaftaran lebih awal, booth baru terisi ${(terisi * 100 / total).round()}%.',
    ].take(3).toList(), hari: 'Hari $h, ${tglTeks(e.mulai.add(Duration(days: h - 1)))}', tanggal: e.tanggal);
  }

  List<List<Object>> get tabelBooth => [for (final b in baris) ['Booth ${b.s('booth')}', b.s('umkm'), b.s('jenis'), b.s('paket'), b.i('harga'), 'Lunas', b.s('status'), b.s('jam').isEmpty ? '-' : b.s('jam'), b.i('kendala'), b.i('nilai') == 0 ? '-' : b.i('nilai')]];

  Future<void> unduhPdf(BuildContext context) {
    final f = Pdf('Laporan Event', sub: '$nama${tanggal.isEmpty ? '' : ' - $tanggal'}. Dibuat ${tglTeks(store.sekarang)}')
      ..judulBagian('Ringkasan')
      ..baris('Booth terisi', '$terisi dari $total (${total == 0 ? 0 : (terisi * 100 / total).round()}%)')
      ..baris('UMKM hadir', '${hadir + terlambat} dari $tenant${hari.isEmpty ? '' : ' ($hari)'}')
      ..baris('Jumlah kendala', '${kendala.length} laporan')
      ..baris('Nilai rata-rata', ulasan == 0 ? 'Belum ada ulasan' : '${koma(rating)} dari 5 ($ulasan ulasan)')
      ..judulBagian('Rincian Keuangan')
      ..baris('Uang masuk', rp(gross))
      ..baris('Fee platform $persen%', rp(-fee))
      ..baris('Bagian panitia ${100 - persen}%', rp(bersih))
      ..judulBagian('Rekap per Booth')
      ..tabel(['Booth', 'UMKM', 'Paket', 'Harga', 'Kehadiran', 'Jam', 'Kendala', 'Nilai'], [for (final b in tabelBooth) ['${b[0]}'.replaceFirst('Booth ', ''), '${b[1]}', '${b[3]}', rp(b[4] as int), '${b[6]}', '${b[7]}', '${b[8]}', '${b[9]}']], [.08, .25, .16, .13, .14, .08, .09, .07])
      ..judulBagian('Kendala Lapangan');
    if (kendala.isEmpty) f.paragraf('Tidak ada kendala.');
    if (kendala.isNotEmpty) f.tabel(['Booth', 'Kendala', 'Lama', 'Hasil'], [for (final k in kendala) [k.s('booth'), k.s('jenis'), k.s('lama'), k.s('hasil')]], [.1, .25, .18, .47]);
    f.judulBagian('Evaluasi');
    if (reviews.isEmpty) f.paragraf('Belum ada ulasan UMKM.');
    for (final r in reviews) {
      f.paragraf('${r.s('author')}, ${r.s('score')}: ${r.s('quote')}');
    }
    f
      ..baris('Catatan panitia', catatan.isEmpty ? '-' : '')
      ..paragraf(catatan);
    for (final (i, s) in saran.indexed) {
      f.paragraf('Saran ${i + 1}: $s');
    }
    return unduh(context, 'Laporan_${nama.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')}.pdf', f.simpan(), mimePdf);
  }

  Future<void> unduhExcel(BuildContext context) => unduh(
        context,
        'Laporan_${nama.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')}.xlsx',
        buatXlsx({
          'Ringkasan': [
            ['Laporan Event', nama],
            ['Tanggal', tanggal],
            ['Booth terisi', terisi],
            ['Total booth', total],
            ['UMKM hadir', hadir + terlambat],
            ['Terlambat', terlambat],
            ['Tidak hadir', absen],
            ['Jumlah kendala', kendala.length],
            ['Nilai rata-rata', double.parse(rating.toStringAsFixed(1))],
            ['Uang masuk (Rp)', gross],
            ['Fee $persen% (Rp)', fee],
            ['Bagian panitia (Rp)', bersih],
          ],
          'Rekap per Booth': [
            ['Booth', 'UMKM', 'Jenis', 'Paket', 'Harga (Rp)', 'Pembayaran', 'Kehadiran', 'Jam', 'Kendala', 'Nilai'],
            ...tabelBooth,
          ],
          'Kendala': [
            ['Booth', 'Kendala', 'Lama', 'Hasil'],
            for (final k in kendala) [k.s('booth'), k.s('jenis'), k.s('lama'), k.s('hasil')],
          ],
          'Evaluasi': [
            ['UMKM', 'Nilai', 'Ulasan'],
            for (final r in reviews) [r.s('author'), r.s('score'), r.s('quote')],
            ['Catatan panitia', '', catatan],
            for (final (i, s) in saran.indexed) ['Saran ${i + 1}', '', s],
          ],
        }),
        mimeXlsx,
      );
}

/// Pilihan laporan: event berjalan yang punya tenant lunas, lalu arsip.
List<(String, String, DataLaporan Function())> _pilihan() => [
      for (final e in [...store.eventSaya]..sort((a, b) => a.mulai.compareTo(b.mulai)))
        if ((e.status == 'tayang' || e.status == 'batal') && store.daftarEvent(e.id).any((d) => d.lunas)) (e.id, '${e.nama} (${bulanPendek[e.mulai.month - 1]} ${e.mulai.year})', () => DataLaporan.event(e)),
      if (store.akun?.orgId == 'o1') for (final a in store.tabel('arsip')) (a.s('id'), a.s('nama'), () => DataLaporan.arsip(a)),
    ];

class LaporanEo extends StatefulWidget {
  const LaporanEo({super.key, this.eventId});
  final String? eventId;
  @override
  State<LaporanEo> createState() => _LaporanEoState();
}

class _LaporanEoState extends State<LaporanEo> {
  late String? _id = widget.eventId;
  int _f = 0, _hitung = 0;
  bool _semua = false, _simpan = false;
  final _cat = TextEditingController();
  String _catId = '';
  @override
  void dispose() {
    _cat.dispose();
    super.dispose();
  }

  Chipi _hadir(String s) => switch (s) { 'Hadir' => Chipi.sukses(s), 'Terlambat' => Chipi.awas(s), 'Belum Mulai' => Chipi.netral(s), _ => Chipi.salah(s) };

  @override
  Widget build(BuildContext context) {
    final p = _pilihan();
    if (p.isEmpty) {
      return LayarEo(nav: 3, atas: 24, isi: [judulBesar('Laporan Event'), Kosong(Symbols.analytics, 'Belum ada laporan', 'Laporan terisi otomatis setelah ada tenant yang membayar.', tombol: 'Ke Dashboard', onTap: () => context.go('/eo'))]);
    }
    if (_id == null) {
      // Buka laporan dengan tenant terbanyak lebih dulu.
      int isi(String id) => store.daftarEvent(id).where((d) => d.lunas).length;
      _id = p.reduce((a, b) => isi(b.$1) > isi(a.$1) ? b : a).$1;
    }
    final i = p.indexWhere((x) => x.$1 == _id).clamp(0, 999), r = p[i].$3();
    if (_catId != r.id) {
      _catId = r.id;
      _cat.text = r.catatan;
      _simpan = false;
    }
    Widget kpi(String a, String b, String c, Color w, {VoidCallback? f}) => Expanded(child: Kartu([teks(a, AppText.labelSm, c: redup), teks(b, AppText.headlineMd), teks(c, AppText.labelSm, c: w)], radius: 12, padding: const EdgeInsets.all(12), gap: 2, onTap: f));
    Widget uang(String a, String b, {Color? c, bool besar = false}) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: row([teks(a, besar ? AppText.labelLg : AppText.bodyMd, c: besar ? null : redup), teks(b, besar ? AppText.headlineMd : AppText.titleMd, c: c)], jb: true));
    Widget kotak(List<Widget> l) => Box(radius: 12, border: AppColors.outlineVariant, clip: true, child: col([for (var i = 0; i < l.length; i++) ...[if (i > 0) const Hairline(), l[i]]], g: 0, min: true));
    Widget link(String t, VoidCallback f, {IconData i = Symbols.chevron_right}) => Tap(onTap: f, child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: row([teks(t, AppText.labelSm, c: AppColors.primary), Ic(i, size: 16, color: AppColors.primary)], g: 4, min: true)));
    final att = r.baris.where((b) => _f == 0 || b.s('status') == const ['', 'Hadir', 'Terlambat', 'Tidak Hadir'][_f]).toList();
    final baris = _semua ? r.baris : r.baris.take(4).toList();
    Widget hitungan(String a, int n, Color c) => Expanded(child: Box(radius: 12, color: AppColors.surfaceContainerLow, border: c, borderWidth: 1.4, child: col([Padding(padding: const EdgeInsets.fromLTRB(10, 8, 6, 10), child: col([teks(a, AppText.labelSm, c: c, max: 1), teks('$n', AppText.headlineMd)], g: 2, min: true))], g: 0, min: true)));
    return LayarEo(
      nav: 3,
      atas: 24,
      gap: 24,
      aksi: Tap(
        onTap: () {
          setState(() => _hitung++);
          showInfo(context, 'Laporan dihitung ulang dari data terbaru.');
        },
        child: Box(radius: 99, color: AppColors.primaryContainer, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11), child: row([AnimatedRotation(turns: _hitung.toDouble(), duration: const Duration(milliseconds: 700), child: const Ic(Symbols.refresh, size: 16, color: AppColors.onPrimaryContainer)), teks('Hitung Ulang', AppText.labelSm, c: AppColors.onPrimaryContainer)], g: 4, min: true)),
      ),
      isi: [
        col([teks('Menu Laporan • Pilih Event', AppText.labelSm, c: AppColors.primary), teks('Laporan Event', AppText.display), teks('Ringkasan, rekap per booth, kehadiran scan QR, kendala lapangan, dan evaluasi pasca-event.', AppText.bodyMd, c: redup)], g: 4, min: true),
        Kartu([
          kolom('Pilih Event', DesignSelect(options: [for (final x in p) x.$2], value: i, fill: AppColors.surfaceContainerLow, style: AppText.labelLg, onChanged: (v) => setState(() {
                _id = p[v].$1;
                _f = 0;
                _semua = false;
              }))),
          row([
            Expanded(child: PillButton(label: 'Unduh PDF', leading: Symbols.picture_as_pdf, iconSize: 18, gap: 6, expand: true, minHeight: 44, textStyle: AppText.labelSm, onTap: () => r.unduhPdf(context))),
            Expanded(child: PillButton(label: 'Unduh Excel', leading: Symbols.table_view, iconSize: 18, gap: 6, expand: true, minHeight: 44, textStyle: AppText.labelSm, variant: PillVariant.tonal, onTap: () => r.unduhExcel(context))),
          ]),
        ], radius: 12, padding: const EdgeInsets.all(12)),
        ganti('${r.id}$_hitung', col([
          teks('Ringkasan', AppText.titleMd),
          row([
            kpi('Booth Terisi', '${r.terisi} / ${r.total}', '${r.total == 0 ? 0 : (r.terisi * 100 / r.total).round()}% terisi', AppColors.success),
            kpi('UMKM Hadir', '${r.hadir + r.terlambat} / ${r.tenant}', r.hari.isEmpty ? 'Scan QR Hari H' : r.hari, redup),
          ]),
          row([
            kpi('Jumlah Kendala', '${r.kendala.length} laporan', 'Lihat semua', AppColors.primary, f: () => context.push('/eo/kendala')),
            kpi('Nilai Rata-rata', r.ulasan == 0 ? '-' : '${koma(r.rating)} / 5', r.ulasan == 0 ? 'Belum ada ulasan' : 'Dari ${r.ulasan} ulasan', AppColors.onWarningContainer),
          ]),
          Kartu([
            row([teks('Rincian Keuangan', AppText.titleMd), Chipi('Bagi Hasil ${100 - DataLaporan.persen}:${DataLaporan.persen}')], jb: true),
            col([uang('Uang Masuk', rp(r.gross)), const Hairline(), uang('Fee ${DataLaporan.persen}%', '- ${rp(r.fee)}', c: AppColors.error), const Hairline(), uang('Bagian Panitia ${100 - DataLaporan.persen}%', rp(r.bersih), c: AppColors.primary, besar: true)], g: 0, min: true),
          ], radius: 12),
        ], min: true)),
        Kartu([
          row([Expanded(child: col([teks('Rekap per Booth', AppText.titleMd), teks('Satu baris satu booth • data pendaftaran & QR otomatis', AppText.labelSm, c: redup)], g: 2, min: true)), Chipi('${r.baris.length} booth', bg: AppColors.surfaceContainerLow, fg: redup, border: AppColors.outlineVariant)], top: true),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: kotak([
              for (final b in baris)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: col([
                    row([Expanded(child: teks('Booth ${b.s('booth')}, ${b.s('umkm')}, ${b.s('jenis')}', AppText.labelLg)), _hadir(b.s('status'))]),
                    teks('${b.s('paket')}, ${rp(b.i('harga'))}, Lunas${b.s('jam').isEmpty ? '' : ', check-in ${b.s('jam')}'}', AppText.bodyMd, c: redup),
                    row([teks('Kendala: ${b.i('kendala')}${b.i('menit') > 0 ? ', selesai dalam ${b.i('menit')} menit' : ''}', AppText.labelSm, c: redup), Flexible(child: teks(b.i('nilai') == 0 ? 'Belum ada nilai' : 'Nilai dari UMKM: ${b.i('nilai')} dari 5', AppText.labelSm, c: AppColors.primary))], jb: true),
                  ], g: 4, min: true),
                ),
            ]),
          ),
          if (r.baris.length > 4) PillButton(label: _semua ? 'Tampilkan lebih sedikit' : 'Lihat semua ${r.baris.length} booth', expand: true, minHeight: 44, variant: PillVariant.tonal, textStyle: AppText.labelSm, onTap: () => setState(() => _semua = !_semua)),
        ], radius: 12),
        Kartu([
          row([Expanded(child: col([teks('Kehadiran', AppText.titleMd), teks('Otomatis dari scan QR tiket UMKM', AppText.labelSm, c: redup)], g: 2, min: true)), Chipi.sukses('${r.tenant == 0 ? 0 : ((r.hadir + r.terlambat) * 100 / r.tenant).round()}% Hadir')], top: true),
          row([hitungan('Hadir', r.hadir, AppColors.success), hitungan('Terlambat', r.terlambat, AppColors.warning), hitungan('Tidak Hadir', r.absen, AppColors.error)]),
          barisSaring(const ['Semua', 'Hadir', 'Terlambat', 'Tidak Hadir'], _f, (v) => setState(() => _f = v), pad: 0),
          ganti('$_f${r.id}', kotak([
            if (att.isEmpty) Padding(padding: const EdgeInsets.all(12), child: teks('Tidak ada data pada filter ini.', AppText.labelSm, c: redup, a: TextAlign.center)),
            for (final b in att)
              Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: row([Expanded(child: col([teks(b.s('umkm'), AppText.labelLg, max: 1), teks('Booth ${b.s('booth')} • ${b.s('jam').isEmpty ? 'Belum scan QR' : 'Scan QR ${b.s('jam')} WIB'}', AppText.labelSm, c: redup)], g: 0, min: true)), _hadir(b.s('status'))])),
          ])),
        ], radius: 12),
        Kartu([
          row([Expanded(child: col([teks('Kendala Lapangan', AppText.titleMd), teks('Masuk otomatis dari tombol Lapor Kendala', AppText.labelSm, c: redup)], g: 2, min: true)), link('Kelola', () => context.push('/eo/kendala'))], top: true),
          if (r.kendala.isEmpty) teks('Tidak ada kendala.', AppText.bodyMd, c: redup),
          for (final k in r.kendala) kotakLembut([row([Expanded(child: teks(k.s('jenis'), AppText.labelLg)), Chipi(k.s('lama'), bg: AppColors.primary.withValues(alpha: .1), fg: AppColors.primary)]), teks('Booth ${k.s('booth')} • ${k.s('hasil')}', AppText.labelSm, c: redup)], g: 4),
        ], radius: 12),
        col([
          row([teks('Evaluasi', AppText.titleMd), Chipi.awas(r.ulasan == 0 ? 'Belum ada nilai' : '${koma(r.rating)} dari 5')], jb: true),
          Kartu([
            row([teks('Ulasan UMKM', AppText.titleMd), if (r.reviews.isNotEmpty && store.event(r.id) != null) link('Semua Ulasan', () => context.push('/eo/event/${r.id}/ulasan'), i: Symbols.arrow_forward)], jb: true),
            if (r.reviews.isEmpty) teks('Ulasan masuk setelah UMKM check-in.', AppText.bodyMd, c: redup),
            for (final u in r.reviews.take(2)) Box(radius: 12, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.all(12), child: col([row([Expanded(child: teks(u.s('author'), AppText.labelLg)), teks(u.s('score'), AppText.labelSm, c: AppColors.onWarningContainer)]), teks('"${u.s('quote')}"', AppText.bodyMd, c: redup)], g: 4, min: true)),
          ], radius: 12),
          Kartu([
            teks('Catatan Panitia', AppText.titleMd),
            Isian(controller: _cat, maxLines: 3, fill: AppColors.surfaceContainerLow, hint: 'Tulis hal yang perlu diingat untuk event berikutnya...', onChanged: (_) => _simpan ? setState(() => _simpan = false) : null),
            row([Expanded(child: _simpan ? teks('Catatan tersimpan', AppText.labelSm, c: AppColors.success) : const SizedBox()), PillButton(label: 'Simpan Catatan', minHeight: 44, variant: PillVariant.tonal, textStyle: AppText.labelSm, onTap: () {
              store.ubahCatatan(r.id, _cat.text.trim());
              FocusScope.of(context).unfocus();
              setState(() => _simpan = true);
            })]),
          ], radius: 12, gap: 10),
          Kartu([
            row([teks('Saran Event Berikutnya', AppText.titleMd), Chipi('Maks. 3 saran', bg: AppColors.primary.withValues(alpha: .1), fg: AppColors.primary)], jb: true),
            if (r.saran.isEmpty) teks('Saran muncul setelah data event cukup.', AppText.bodyMd, c: redup),
            for (final (i, s) in r.saran.indexed) Box(radius: 12, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: row([Box(width: 24, height: 24, radius: 99, color: AppColors.primary, alignment: Alignment.center, child: teks('${i + 1}', AppText.labelSm, c: AppColors.onPrimary)), Expanded(child: teks(s, AppText.bodyMd))], top: true, g: 10)),
            if (r.saran.isNotEmpty) Align(alignment: Alignment.centerLeft, child: PillButton(label: 'Tindak Lanjuti Saran', minHeight: 44, textStyle: AppText.labelSm, onTap: () => context.push('/eo/evaluasi?event=${r.id}'))),
          ], radius: 12),
        ], min: true),
      ],
    );
  }
}

class UlasanEo extends StatelessWidget {
  const UlasanEo(this.id, {super.key});
  final String id;
  static const _aspek = {
    'Keramaian Pengunjung': ['ramai', 'pengunjung', 'pembeli'],
    'Koordinasi Panitia': ['panitia', 'sigap', 'cepat', 'membantu'],
    'Kebersihan Area': ['bersih', 'sampah', 'air'],
    'Daya Listrik': ['listrik', 'lampu', 'daya'],
    'Sinyal & QRIS': ['sinyal', 'wi-fi', 'qris'],
  };
  @override
  Widget build(BuildContext context) {
    final e = store.event(id)!, l = store.ulasanEvent(id), n = l.length;
    final rata = n == 0 ? 0.0 : l.fold(0, (a, u) => a + u.i('nilai')) / n;
    final aspek = [for (final a in _aspek.entries) (a.key, l.where((u) => a.value.any((k) => u.s('isi').toLowerCase().contains(k))).length)].where((a) => a.$2 > 0).toList()..sort((a, b) => b.$2 - a.$2);
    const w = [(AppColors.successContainer, AppColors.onSuccessContainer), (AppColors.primaryContainer, AppColors.onPrimaryContainer), (AppColors.secondaryContainer, AppColors.onSecondaryContainer), (AppColors.warningContainer, AppColors.onWarningContainer)];
    return LayarEo(judul: 'Ulasan Event', kembali: '/eo/event/$id', nav: 3, atas: 24, gap: 24, isi: [
      judulBesar('Ulasan Event', '${e.nama} • Ulasan terverifikasi peserta UMKM'),
      if (n == 0)
        const Kosong(Symbols.star_rate, 'Belum ada ulasan', 'UMKM bisa memberi ulasan setelah check-in.')
      else ...[
        Kartu([
          row([
            Box(radius: 12, color: AppColors.warningContainer, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: col([teks(koma(rata), AppText.display, c: AppColors.onWarningContainer), bintang(rata, warna: AppColors.onWarningContainer), teks('$n ulasan', AppText.labelSm, c: AppColors.onWarningContainer)], g: 4, center: true, min: true)),
            Expanded(child: col([
              for (var b = 5; b >= 1; b--)
                Builder(builder: (_) {
                  final j = l.where((u) => u.i('nilai') == b).length;
                  return row([SizedBox(width: 12, child: teks('$b', AppText.labelSm)), Expanded(child: Batang(j / n, warna: b >= 4 ? AppColors.primary : AppColors.warning, latar: AppColors.surfaceContainerLow)), SizedBox(width: 18, child: teks('$j', AppText.labelSm, c: redup, a: TextAlign.right))]);
                }),
            ], g: 6, min: true)),
          ], g: 16),
        ]),
        if (aspek.isNotEmpty) col([teks('Aspek Paling Sering Disebut', AppText.titleMd), Wrap(spacing: 8, runSpacing: 8, children: [for (final (i, a) in aspek.take(4).indexed) Chipi('${a.$1} (${a.$2})', bg: w[i].$1, fg: w[i].$2, px: 18, py: 11)])], min: true),
        col([
          teks('Daftar Ulasan Tenant', AppText.titleMd),
          for (final u in l)
            Kartu([
              row([
                u.s('foto').isEmpty ? inisial(u.s('nama')) : Tap(onTap: () => lihatGambar(context, u.s('foto')), child: RoundedImage(u.s('foto'), width: 40, height: 40, radius: 20)),
                Expanded(child: col([teks(u.s('nama'), AppText.labelLg, max: 1), teks('${u.s('jenis').isEmpty ? 'Usaha UMKM' : u.s('jenis')} • Terverifikasi', AppText.labelSm, c: redup, max: 1)], g: 0, min: true)),
                Chipi.awas('${u.i('nilai')} / 5 Bintang'),
              ], g: 12),
              teks(u.s('isi'), AppText.bodyMd, c: redup),
              const Hairline(),
              row([Expanded(child: teks(u.s('booth'), AppText.labelSm, c: redup)), teks(u.s('waktu'), AppText.labelSm, c: redup)]),
            ], radius: 12),
        ], g: 12, min: true),
      ],
    ]);
  }
}

class Evaluasi extends StatefulWidget {
  const Evaluasi({super.key, this.eventId});
  final String? eventId;
  @override
  State<Evaluasi> createState() => _EvaluasiState();
}

class _EvaluasiState extends State<Evaluasi> {
  final _t = TextEditingController(text: 'Minimal 85% booth terisi H-3 acara'), _c = TextEditingController();
  int _i = 0, _k = 0;
  String? _salah;
  @override
  void dispose() {
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _pilihan(), r = p.where((x) => x.$1 == widget.eventId).firstOrNull ?? p.firstOrNull;
    final saran = r?.$3().saran ?? <String>[];
    if (_i >= saran.length) _i = 0;
    return LayarEo(judul: 'Tanggapi Saran', kembali: '/eo/laporan', bunyi: false, atas: 24, gap: 24, isi: [
      if (saran.isEmpty)
        const Kosong(Symbols.lightbulb, 'Belum ada saran', 'Saran muncul dari laporan event.')
      else
        Kartu([
          Box(radius: 8, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.all(12), child: col([teks('Saran Terpilih', AppText.labelSm, c: AppColors.primary), teks(saran[_i], AppText.titleMd)], g: 4, min: true)),
          if (saran.length > 1) barisSaring([for (var i = 1; i <= saran.length; i++) 'Saran $i'], _i, (v) => setState(() => _i = v), pad: 0),
          kolom('Pilihan Tanggapan', row([
            for (final (i, t) in const ['Terapkan', 'Tunda', 'Tolak'].indexed)
              Expanded(
                child: Tap(
                  onTap: () => setState(() => _k = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 46,
                    decoration: BoxDecoration(color: _k == i ? AppColors.primaryContainer : AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(99), border: Border.all(color: _k == i ? AppColors.primary : AppColors.outlineVariant, width: _k == i ? 2 : 1)),
                    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: FittedBox(fit: BoxFit.scaleDown, child: row([DesignRadio(selected: _k == i, size: 16), teks(t, AppText.labelSm)], g: 6, min: true))),
                  ),
                ),
              ),
          ])),
          kolom('Target Sederhana', Isian(controller: _t), wajib: true),
          kolom('Catatan panitia', Isian(controller: _c, maxLines: 3, hint: 'Contoh: Area halaman selatan muat 4 tenda tambahan.'), wajib: true),
          if (_salah != null) kotakSalah(_salah!),
          PillButton(label: 'Simpan Tanggapan', expand: true, minHeight: 44, onTap: () {
            if (_t.text.trim().isEmpty || _c.text.trim().isEmpty) return setState(() => _salah = 'Target sederhana dan catatan panitia wajib diisi.');
            store.tanggapiSaran(saran[_i], const ['Diterapkan', 'Ditunda', 'Ditolak'][_k], 'Target: ${_t.text.trim()} • ${_c.text.trim()}');
            FocusScope.of(context).unfocus();
            setState(() {
              _salah = null;
              _c.clear();
            });
            showInfo(context, 'Tanggapan saran berhasil disimpan.');
          }),
        ], radius: 12, gap: 16),
      col([
        teks('Riwayat & Hasil', AppText.titleMd),
        for (final s in store.tabel('saran'))
          Kartu([
            row([Expanded(child: teks(s.s('judul'), AppText.labelLg)), switch (s.s('label')) { 'Tercapai' || 'Diterapkan' => Chipi.sukses(s.s('label')), 'Ditolak' => Chipi.salah(s.s('label')), _ => Chipi.awas(s.s('label')) }], top: true),
            teks(s.s('ket'), AppText.bodyMd, c: redup),
          ], radius: 12, gap: 4),
      ], min: true),
    ]);
  }
}

class FeeEo extends StatefulWidget {
  const FeeEo({super.key});
  @override
  State<FeeEo> createState() => _FeeEoState();
}

class _FeeEoState extends State<FeeEo> {
  String _bukti = '';
  bool _salah = false;
  @override
  Widget build(BuildContext context) {
    final l = [for (final f in store.fee) if (f.s('orgId') == store.akun!.orgId) f];
    final aktif = l.where((f) => f.s('status') != 'Lunas').toList(), lunas = l.where((f) => f.s('status') == 'Lunas').toList();
    return LayarEo(judul: 'Tagihan Fee Platform', kembali: '/eo/profil', nav: 4, atas: 24, gap: 24, isi: [
      judulBesar('Tagihan Fee Platform', 'Perhitungan otomatis ${DataLaporan.persen}% dari booth yang terisi dan paket yang terjual.'),
      if (aktif.isEmpty) const Kosong(Symbols.task_alt, 'Tidak ada tagihan', 'Tagihan terbit setelah event selesai.'),
      for (final f in aktif) _tagihan(f),
      col([
        teks('Riwayat Tagihan Lunas', AppText.titleMd),
        if (lunas.isEmpty) teks('Belum ada riwayat.', AppText.bodyMd, c: redup),
        for (final f in lunas)
          Kartu([row([Expanded(child: col([teks(f.s('event'), AppText.labelLg), teks('${f.i('booth')} booth terisi × ${(f.i('fee') * 100 / f.i('gross')).round()}% • ${rp(f.i('fee'))} • ${f.s('tempo')}', AppText.labelSm, c: redup), teks('Bukti bayar terverifikasi', AppText.labelSm, c: AppColors.onSuccessContainer)], g: 2, min: true)), Chipi.sukses('Lunas')], top: true)], radius: 12, onTap: () => lihatGambar(context, berkasAsli(f.s('bukti')) ? f.s('bukti') : Img.bukti, judul: 'Bukti Fee')),
      ], g: 10, min: true),
    ]);
  }

  Widget _tagihan(Json f) {
    final cek = f.s('status') == 'Perlu Dicek', gross = f.i('gross'), n = f.i('booth');
    final a = (n / 2).ceil(), b = n - a, ha = (gross / n / 5000).round() * 5000;
    Widget zona(String t, int j, int tot) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: row([Expanded(child: col([teks(t, AppText.labelSm), teks('$j booth', AppText.labelSm, c: redup)], g: 0, min: true)), teks(rp(tot), AppText.labelSm)]));
    return Kartu([
      row([Expanded(child: col([teks(f.s('event'), AppText.titleMd), teks('Jatuh tempo: ${f.s('tempo')}', AppText.labelSm, c: redup)], g: 2, min: true)), f.s('status') == 'Terlambat' ? Chipi.salah('Terlambat') : Chipi.awas(cek ? 'Sedang Dicek' : 'Menunggu Bayar')], top: true),
      Box(
        radius: 12,
        color: AppColors.surfaceContainerLow,
        padding: const EdgeInsets.all(12),
        child: col([
          row([Expanded(child: teks('Booth terisi & paket terjual ($n booth)', AppText.labelSm, c: redup)), teks(rp(gross), AppText.labelLg)]),
          row([teks('Fee platform (${(f.i('fee') * 100 / gross).round()}%)', AppText.labelSm, c: redup), teks(rp(f.i('fee')), AppText.headlineMd, c: AppColors.primary)], jb: true),
          const Hairline(),
          row([teks('Rekening BoothHub', AppText.labelSm, c: redup), teks('BCA 8810-4421-00', AppText.mono)], jb: true),
        ], min: true),
      ),
      Box(radius: 12, border: AppColors.outlineVariant, padding: const EdgeInsets.all(12), child: col([row([teks('Rincian Booth', AppText.labelLg), teks('$n booth', AppText.labelSm, c: redup)], jb: true), zona('Zona A', a, a * ha), const Hairline(), zona('Zona B', b, gross - a * ha)], g: 4, min: true)),
      Box(radius: 12, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: row([Expanded(child: col([teks('Status Bukti Bayar', AppText.labelSm, c: redup), teks(cek ? 'Menunggu dicek BoothHub' : (_bukti.isEmpty ? 'Belum ada file diunggah' : 'Bukti siap dikirim'), AppText.labelSm, max: 1)], g: 2, min: true)), cek ? Chipi.awas('Dicek') : (_bukti.isEmpty ? Chipi.netral('Belum Unggah') : Chipi.sukses('Siap Dikirim'))])),
      if (!cek) ...[
        pilihBerkas(Symbols.upload_file, _bukti.isEmpty ? 'Unggah Bukti Bayar Fee' : 'Ganti Bukti Bayar Fee', () async {
          final b = await pilihFoto(context, judul: 'Unggah bukti bayar fee', contoh: Img.bukti);
          if (b.isNotEmpty && mounted) {
            setState(() {
              _bukti = b;
              _salah = false;
            });
          }
        }, awal: _bukti.isEmpty ? null : RoundedImage(_bukti, width: 32, height: 32, radius: 8)),
        if (_salah) kotakSalah('Unggah bukti bayar fee terlebih dahulu sebelum mengirim.'),
        PillButton(label: 'Kirim Bukti Bayar Fee', expand: true, minHeight: 44, onTap: () {
          if (_bukti.isEmpty) return setState(() => _salah = true);
          store.ubahFee(f, 'Perlu Dicek', bukti: _bukti, meta: 'BCA • ${rp(f.i('fee'))} • ${tglTeks(store.sekarang)}');
          _bukti = '';
          showInfo(context, 'Bukti terkirim. BoothHub akan mengeceknya.');
        }),
      ] else
        PillButton(label: 'Lihat Bukti Terkirim', expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () => lihatGambar(context, berkasAsli(f.s('bukti')) ? f.s('bukti') : Img.bukti, judul: 'Bukti Fee')),
    ], borderWidth: 2, border: AppColors.primary);
  }
}
