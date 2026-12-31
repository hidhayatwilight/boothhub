import 'package:flutter/material.dart';

import '../../util/contact.dart';
import '../../widgets/kit.dart';
import '../eo/dasar.dart' show judulBesar;
import 'dasar.dart';

/// Laporan UMKM tentang panitia, atau kendala yang terlalu lama belum selesai.
class LaporanUmkm extends StatefulWidget {
  const LaporanUmkm({super.key});
  @override
  State<LaporanUmkm> createState() => _LaporanUmkmState();
}

class _LaporanUmkmState extends State<LaporanUmkm> {
  static const _status = ['Baru', 'Diproses', 'Selesai'];
  int _tab = 0;
  String? _kabar, _salah;
  final _hasil = <String, TextEditingController>{};

  @override
  void dispose() {
    for (final c in _hasil.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isi = store.laporan.where((l) => l.s('status') == _status[_tab]).toList();
    return LayarPemilik(judul: 'Laporan UMKM', logo: true, nav: 1, gap: 16, isi: [
      bagianTinjau(context, 1),
      judulBesar('Laporan UMKM', 'Hanya menampilkan laporan tentang panitia atau kendala lebih dari ${store.param.i('jam')} jam.'),
      row([
        for (final (i, w) in const [AppColors.error, AppColors.warning, AppColors.success].indexed)
          Expanded(child: Kartu([teks(_status[i].toUpperCase(), AppText.labelSm, c: w), teks('${store.laporan.where((l) => l.s('status') == _status[i]).length}', AppText.headlineLg)], gap: 4, padding: const EdgeInsets.all(12), onTap: () => _pindah(i))),
      ]),
      row([for (final (i, t) in _status.indexed) Expanded(child: Saring(t, i == _tab, () => _pindah(i), bg: AppColors.surfaceContainerLowest, minHeight: 46))], g: 6),
      if (_kabar != null) kabarBaik(_kabar!),
      ganti(_tab, col([
        if (isi.isEmpty) const Kosong(Symbols.task_alt, 'Tidak ada laporan', 'Belum ada laporan di status ini.'),
        for (final l in isi) KeyedSubtree(key: ValueKey(l.s('id')), child: _kartu(l)),
      ], g: 16, min: true)),
    ]);
  }

  void _pindah(int i) => setState(() {
        _tab = i;
        _kabar = _salah = null;
      });

  void _ubah(Json l, String status, String catatan, String kabar) {
    store.ubahLaporan(l, status, catatan);
    if (!mounted) return;
    setState(() {
      _kabar = kabar;
      _salah = null;
      _tab = _status.indexOf(status);
    });
  }

  Widget _kartu(Json l) {
    final s = l.s('status'), selesai = s == 'Selesai', panitia = !l.s('jenis').startsWith('Kendala'), o = store.org(l.s('orgId'));
    final gambar = l.s('gambar').isNotEmpty ? l.s('gambar') : (l.s('foto').contains('QRIS') ? Img.bukti : Img.kuliner);
    final c = _hasil.putIfAbsent(l.s('id'), () => TextEditingController(text: l.s('hasil')));
    return Kartu([
      row([
        Expanded(child: col([teks('#${l.s('id')} • ${l.s('tgl')}', AppText.mono, c: redup), teks(l.s('usaha'), AppText.titleMd), teks('Event: ${l.s('event')}', AppText.bodyMd, c: redup)], g: 2, min: true)),
        s == 'Baru' ? capSalah(s) : (s == 'Diproses' ? capAwas(s) : cap(s, AppColors.successContainer, AppColors.onSuccessContainer)),
      ], top: true),
      Align(alignment: Alignment.centerLeft, child: panitia ? Chipi(l.s('jenis')) : Chipi.awas(l.s('jenis'))),
      Box(radius: 12, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.all(12), child: teks('“${l.s('isi')}”', AppText.bodyMd)),
      if (l.s('foto').isNotEmpty)
        Tap(
          onTap: () => lihatGambar(context, gambar, judul: l.s('foto')),
          child: Box(radius: 12, border: AppColors.outlineVariant, color: AppColors.surfaceContainerLowest, padding: const EdgeInsets.all(8), child: row([Box(radius: 12, border: AppColors.outlineVariant, child: RoundedImage(gambar, width: 66, height: 66, radius: 12)), Expanded(child: col([teks('Foto Bukti Lampiran (1)', AppText.labelSm), teks(l.s('foto'), AppText.bodyMd, c: redup, max: 1), teks('Lihat Foto Besar', AppText.labelSm, c: AppColors.primary)], g: 2, min: true))], g: 12)),
        ),
      Box(radius: 12, color: AppColors.primaryContainer.withValues(alpha: .5), padding: const EdgeInsets.all(12), child: col([teks('EO Terkait: ${l.s('eo')}', AppText.labelSm, c: AppColors.onPrimaryContainer), teks('PJ: ${l.s('pj')} • ${l.s('hp')}', AppText.bodyMd, c: redup)], g: 4, min: true)),
      Box(radius: 12, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.all(12), child: col([teks('Riwayat Catatan', AppText.labelSm, c: redup), for (final r in l.ls('riwayat')) teks(r, AppText.bodyMd)], g: 4, min: true)),
      const Hairline(),
      if (selesai)
        Box(radius: 12, color: AppColors.successContainer, padding: const EdgeInsets.all(12), child: col([teks('Hasil Penanganan${l.s('selesai').isEmpty ? '' : ' • ${l.s('selesai')}'}', AppText.labelSm, c: AppColors.onSuccessContainer), teks(l.s('hasil'), AppText.bodyMd, c: AppColors.onSuccessContainer)], g: 4, min: true))
      else ...[
        teks('Hasil Penanganan (Wajib)', AppText.labelSm, c: redup),
        Isian(controller: c, maxLines: 2, hint: 'Tulis hasil penanganan untuk dikirim ke UMKM...', onChanged: (_) => _salah == null ? null : setState(() => _salah = null)),
        if (_salah == l.s('id')) teks('Hasil penanganan wajib diisi sebelum menandai selesai.', AppText.labelSm, c: AppColors.error),
        row([
          Expanded(child: Pil.garis('Hubungi EO', () => openWhatsApp(context, l.s('hp'), text: 'Halo ${l.s('pj')}, kami dari BoothHub. Ada laporan dari ${l.s('usaha')} di ${l.s('event')}: ${l.s('isi')}'), fg: AppColors.primary, border: AppColors.primary)),
          Expanded(child: Pil('Beri Peringatan', () async {
            final a = await mintaTeks(context, 'Beri peringatan ke EO', ket: l.s('eo'), awal: 'Mohon segera tangani laporan ${l.s('usaha')}.', ya: 'Kirim Peringatan');
            if (a == null) return;
            store.kabariPanitia(l.s('orgId'), 'Peringatan dari BoothHub', a);
            _ubah(l, 'Diproses', 'Peringatan dikirim ke EO: $a', 'Peringatan dikirim. Laporan pindah ke Diproses.');
          }, bg: AppColors.warningContainer, fg: AppColors.onWarningContainer)),
        ]),
        row([
          Expanded(child: Pil.garis(o?.status == 'dibekukan' ? 'EO Dibekukan' : 'Bekukan EO', o == null || o.status == 'dibekukan' ? null : () => bekukan(context, o), fg: AppColors.error, border: AppColors.error)),
          Expanded(child: Pil.utama('Tandai Selesai', () => c.text.trim().isEmpty ? setState(() => _salah = l.s('id')) : _ubah(l, 'Selesai', c.text.trim(), 'Laporan ${l.s('usaha')} selesai.'))),
        ]),
      ],
    ], gap: 8, shadow: AppShadows.sm);
  }
}
