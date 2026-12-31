import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../util/dokumen.dart';
import '../../widgets/kit.dart';
import '../eo/dasar.dart' show barisKecil, judulBesar;
import '../eo/profil.dart' show IsianTanggal;
import '../umkm/detail_event.dart' show latarHalaman;
import 'dasar.dart';

String jt(num n) => n >= 1000000 ? 'Rp${(n / 1000000).toStringAsFixed(1).replaceAll('.0', '').replaceAll('.', ',')} jt' : rp(n);

/// (latar, teks) untuk status tagihan.
(Color, Color, Color) warnaFee(String s) => switch (s) {
      'Lunas' => (AppColors.successContainer, AppColors.onSuccessContainer, AppColors.success),
      'Terlambat' => (AppColors.errorContainer, AppColors.onErrorContainer, AppColors.error),
      'Perlu Dicek' => (AppColors.warningContainer, AppColors.onWarningContainer, AppColors.primary),
      _ => (AppColors.surfaceContainer, AppColors.onSurfaceVariant, AppColors.onSurface),
    };

class FeePemilik extends StatefulWidget {
  const FeePemilik({super.key, this.awal = 0});
  final int awal;
  @override
  State<FeePemilik> createState() => _FeePemilikState();
}

class _FeePemilikState extends State<FeePemilik> {
  static const _saring = ['Semua', 'Perlu Dicek', 'Terlambat', 'Belum Dibayar', 'Lunas'];
  late int _f = widget.awal.clamp(0, 4);
  late final _persen = TextEditingController(text: '${store.param.i('feeBaru') > 0 ? store.param.i('feeBaru') : store.param.i('fee')}');
  late final _tgl = TextEditingController(text: store.param.s('feeBerlaku'));
  String? _salah, _kabar;

  @override
  void didUpdateWidget(FeePemilik o) {
    super.didUpdateWidget(o);
    if (o.awal != widget.awal) _f = widget.awal.clamp(0, 4);
  }

  @override
  void dispose() {
    _persen.dispose();
    _tgl.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final p = angka(_persen.text), t = DateTime.tryParse(_tgl.text);
    if (p < 5 || p > 60 || t == null) return setState(() => _salah = 'Persentase fee (5%–60%) dan tanggal berlaku wajib diisi.');
    setState(() => _salah = null);
    if (!await tanya(context, 'Konfirmasi Perubahan Fee', 'Fee $p% untuk semua event baru berlaku mulai ${tglTeks(t, panjang: true)}.', ya: 'Ya, simpan', tidak: 'Batal', ikon: Symbols.info)) return;
    store.ubahParam({'fee': store.feePersen, 'feeBaru': p, 'feeBerlaku': _tgl.text});
    if (mounted) setState(() => _kabar = 'Fee $p% disimpan, berlaku ${tglTeks(t)}.');
  }

  @override
  Widget build(BuildContext context) {
    final total = store.fee.fold(0, (a, f) => a + f.i('fee')), lunas = store.fee.where((f) => f.s('status') == 'Lunas').fold(0, (a, f) => a + f.i('fee')), v = total == 0 ? 0.0 : lunas / total;
    final isi = _f == 0 ? store.fee : store.fee.where((f) => f.s('status') == _saring[_f]).toList();
    return LayarPemilik(judul: 'Fee & Tagihan', nav: 2, isi: [
      judulBesar('Fee & Tagihan', 'Pantau dan kelola pembayaran fee dari setiap event.'),
      Kartu([
        row([
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: v),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (_, x, _) => CustomPaint(painter: _Cincin(x), child: SizedBox(width: 100, height: 100, child: Center(child: teks('${(x * 100).round()}%', AppText.headlineMd)))),
          ),
          Expanded(child: col([teks('Total Pembayaran', AppText.labelSm), teks(jt(lunas), AppText.display), teks('dari ${jt(total)}', AppText.bodyMd, c: redup)], g: 2, min: true)),
        ], g: 16),
      ], shadow: AppShadows.sm),
      if (_kabar != null) kabarBaik(_kabar!),
      col([
        teks('Tagihan Fee per Event (H+3)', AppText.titleMd),
        Transform.translate(offset: Offset.zero, child: barisSaring(_saring, _f, (i) => setState(() => _f = i), pad: 0, bg: AppColors.surfaceContainerLowest)),
        ganti(_f, isi.isEmpty
            ? const Kosong(Symbols.receipt_long, 'Tidak ada tagihan', 'Belum ada tagihan dengan status ini.')
            : Box(
                radius: 16,
                color: AppColors.surfaceContainerLowest,
                border: AppColors.outlineVariant,
                child: col([
                  for (final (i, f) in isi.indexed)
                    Tap(
                      onTap: () => Navigator.of(context).push(geser(_Tagihan(f))),
                      child: Box(
                        customBorder: i == isi.length - 1 ? null : const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: row([
                          Expanded(child: col([teks(f.s('event'), AppText.labelLg, max: 1), teks('${f.s('eo')} • ${f.s('sub')}', AppText.labelSm, c: redup, max: 1)], g: 2, min: true)),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, spacing: 2, children: [teks(rp(f.i('fee')), AppText.mono.semibold, c: warnaFee(f.s('status')).$3), Chipi(f.s('status') == 'Belum Dibayar' ? 'Belum dibayar' : f.s('status'), bg: warnaFee(f.s('status')).$1, fg: warnaFee(f.s('status')).$2, px: 8)]),
                          const Ic(Symbols.chevron_right, size: 18, color: AppColors.outline),
                        ], g: 10),
                      ),
                    ),
                ], g: 0, min: true),
              )),
      ], g: 10, min: true),
      Kartu([
        row([Expanded(child: col([teks('Persentase Fee Platform', AppText.titleMd), teks('Berlaku seragam untuk semua event baru di BoothHub (tidak ada tarif khusus per event).', AppText.bodyMd, c: redup)], g: 2, min: true)), Chipi('${store.feePersen}%', px: 16, py: 9, style: AppText.mono)], top: true),
        row([
          Expanded(child: kolomKecil('Persentase Baru (%)', Isian(controller: _persen, keyboard: TextInputType.number, style: AppText.mono, fill: AppColors.surfaceContainerLow))),
          Expanded(child: kolomKecil('Tanggal Berlaku', IsianTanggal(_tgl, () => setState(() {})))),
        ], top: true),
        if (_salah != null) kotakSalah(_salah!),
        Pil.utama('Simpan Perubahan Fee', _simpan, besar: true),
      ]),
    ]);
  }
}

Widget kolomKecil(String t, Widget w) => col([teks(t, AppText.labelSm, c: redup), w], g: 4, min: true);

Route<void> geser(Widget w) => PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => w,
      transitionsBuilder: (_, a, _, c) {
        final v = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
        return FadeTransition(opacity: v, child: SlideTransition(position: Tween(begin: const Offset(.08, 0), end: Offset.zero).animate(v), child: c));
      },
    );

class _Cincin extends CustomPainter {
  _Cincin(this.v);
  final double v;
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromCircle(center: s.center(Offset.zero), radius: s.width / 2 - 9);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    c.drawArc(r, 0, math.pi * 2, false, p..color = AppColors.primaryContainer);
    if (v > 0) c.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, p..color = AppColors.primary);
  }

  @override
  bool shouldRepaint(_Cincin o) => o.v != v;
}

/// Rincian satu tagihan fee: bukti, invoice, dan keputusan lunas.
class _Tagihan extends StatelessWidget {
  const _Tagihan(this.f);
  final Json f;

  Pdf _invoice() => Pdf('Invoice Fee INV/BH/2026/${f.s('id')}', sub: 'Terbit ${f.s('terbit')} • Jatuh tempo ${f.s('tempo')}')
    ..baris('Event', f.s('event'))
    ..baris('Organisasi EO', f.s('eo'))
    ..baris('Email', f.s('email'))
    ..tabel(['Uraian', 'Jumlah', 'Nominal'], [
      ['Uang masuk booth', '${f.i('booth')} booth', rp(f.i('gross'))],
      ['Fee platform', '${(f.i('fee') * 100 / f.i('gross')).round()}%', rp(f.i('fee'))],
    ], [.45, .25, .3])
    ..paragraf('Status: ${f.s('status')}');

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final s = f.s('status'), w = warnaFee(s), no = 'INV/BH/2026/${f.s('id')}', berkas = 'Invoice_Fee_${f.s('id')}.pdf';
          Widget b(String k, String v, {bool mono = false}) => info(k, v, ks: AppText.labelSm.c(redup), vs: mono ? AppText.mono : AppText.bodyMd);
          return MobilePage(
            fillHeight: false,
            decoration: latarHalaman,
            topBar: Kepala('Detail Tagihan Fee', sub: no, kembali: () => Navigator.pop(context), aksi: Chipi(s, bg: w.$1, fg: w.$2, px: 16, py: 9)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              child: col(staggered([
                Kartu([b('Event', f.s('event')), b('Organisasi EO', f.s('eo')), b('Email Akun EO', f.s('email'), mono: true)], gap: 10),
                Kartu([
                  teks('Rincian Perhitungan Fee', AppText.titleMd),
                  b('Booth Terisi', '${f.i('booth')} booth', mono: true),
                  b('Uang Masuk Booth', rp(f.i('gross')), mono: true),
                  b('Terbit / Jatuh Tempo', '${f.s('terbit')} • ${f.s('tempo')}', mono: true),
                  const Hairline(),
                  row([Expanded(child: teks('Total Tagihan Fee (${(f.i('fee') * 100 / f.i('gross')).round()}%)', AppText.labelLg)), teks(rp(f.i('fee')), AppText.mono.semibold, c: AppColors.primary)]),
                ], gap: 10),
                if (s == 'Perlu Dicek' || (s == 'Lunas' && f.s('bukti').isNotEmpty))
                  Kartu([
                    row([teks('Bukti Transfer EO', AppText.titleMd), Chipi(s == 'Lunas' ? 'Diterima' : 'Perlu Dicek', bg: w.$1, fg: w.$2, px: 8)], jb: true),
                    Tap(
                      onTap: () => lihatGambar(context, _gambar, judul: 'Bukti Transfer'),
                      child: Box(radius: 12, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.all(10), child: row([RoundedImage(_gambar, width: 56, height: 56, radius: 6), Expanded(child: col([teks(berkasAsli(f.s('bukti')) ? 'Bukti_Transfer.jpg' : f.s('bukti'), AppText.labelSm, max: 1), teks(f.s('buktiMeta'), AppText.bodyMd, c: redup)], g: 0, min: true)), const Ic(Symbols.zoom_in, size: 20, color: AppColors.primary)], g: 12)),
                    ),
                    if (s == 'Perlu Dicek')
                      row([
                        Expanded(child: Pil.garis('Tolak Bukti', () async {
                          final a = await mintaTeks(context, 'Tolak bukti transfer', hint: 'Contoh: nominal tidak sesuai', ya: 'Tolak Bukti', bahaya: true, cepat: const ['Nominal tidak sesuai', 'Bukti buram']);
                          if (a == null) return;
                          store.ubahFee(f, 'Belum Dibayar');
                          store.kabariPanitia(f.s('orgId'), 'Bukti fee ditolak', a);
                          if (context.mounted) showInfo(context, 'Bukti ditolak. EO diminta mengunggah ulang.');
                        }, fg: AppColors.error, border: AppColors.error)),
                        Expanded(child: Pil('Tandai Lunas', () {
                          store.ubahFee(f, 'Lunas');
                          showInfo(context, 'Tagihan $no lunas.');
                        }, bg: AppColors.success, fg: AppColors.onSuccess)),
                      ]),
                  ]),
                if (s == 'Terlambat')
                  Box(radius: 16, color: AppColors.errorContainer.withValues(alpha: .6), border: AppColors.error.withValues(alpha: .3), padding: const EdgeInsets.all(16), child: row([const Padding(padding: EdgeInsets.only(top: 2), child: Ic(Symbols.lock, size: 20, color: AppColors.error)), Expanded(child: col([teks('EO Menunggak Fee', AppText.labelLg, c: AppColors.onErrorContainer), teks('EO tidak bisa mengajukan event baru sampai tagihan ini lunas.', AppText.bodyMd, c: AppColors.onErrorContainer)], g: 2, min: true))], g: 10, top: true)),
                Kartu([
                  Box(radius: 6, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.all(12), child: row([const Ic(Symbols.picture_as_pdf, size: 22, color: AppColors.primary), Expanded(child: col([teks(berkas, AppText.labelSm, max: 1), teks('Surat Tagihan Resmi BoothHub', AppText.bodyMd, c: redup)], g: 0, min: true))], g: 10)),
                  row([
                    Expanded(child: Pil.utama('Unduh Invoice', () => unduh(context, berkas, _invoice().simpan(), mimePdf), icon: Symbols.download)),
                    Expanded(child: Pil.garis('Kirim ke EO', () {
                      store.kabariPanitia(f.s('orgId'), 'Tagihan fee ${f.s('event')}', '${rp(f.i('fee'))}, jatuh tempo ${f.s('tempo')}.');
                      showInfo(context, 'Tagihan dikirim ke notifikasi EO.');
                    }, icon: Symbols.mail)),
                  ]),
                  if (f.s('orgId').isNotEmpty) barisKecil('Penerima', f.s('eo')),
                ]),
              ]), g: 16, min: true),
            ),
          );
        },
      );

  String get _gambar => berkasAsli(f.s('bukti')) ? f.s('bukti') : Img.bukti;
}
