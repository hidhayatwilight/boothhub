import 'package:flutter/material.dart';

import '../../widgets/kit.dart';
import '../eo/dasar.dart' show barisKecil;
import 'dasar.dart';

/// Meninjau event dari panitia baru sebelum tayang.
class TinjauEvent extends StatefulWidget {
  const TinjauEvent({super.key});
  @override
  State<TinjauEvent> createState() => _TinjauEventState();
}

class _TinjauEventState extends State<TinjauEvent> {
  static const _batasHarga = 900000;
  final _cek = <String, List<bool>>{};
  String? _kabar;

  @override
  Widget build(BuildContext context) {
    final l = store.semuaEvent.where((e) => e.status == 'ditinjau').toList();
    return LayarPemilik(judul: 'Tinjau Event', logo: true, nav: 1, gap: 16, isi: [
      bagianTinjau(context, 0),
      col([
        teks('Tinjau Penayangan Event', AppText.display),
        teksTebal('Cek kelengkapan event panitia sebelum tayang (batas *1×24 jam*).', AppText.bodyMd.c(redup), tebal: AppColors.onSurface),
      ], g: 4, min: true),
      if (_kabar != null) kabarBaik(_kabar!),
      col([
        row([teks('Antrean Tinjauan', AppText.titleMd), capAwas('${l.length} antrean')], jb: true),
        if (l.isEmpty) const Kosong(Symbols.task_alt, 'Semua event sudah ditinjau', 'Pengajuan baru akan muncul di sini.'),
        for (final e in l) KeyedSubtree(key: ValueKey(e.id), child: _kartu(e)),
      ], g: 16, min: true),
    ]);
  }

  Widget _tanda(IconData i, String t, {bool salah = false, bool biasa = false}) => Box(
        radius: 99,
        color: salah ? AppColors.errorContainer : (biasa ? AppColors.primaryContainer : AppColors.warningContainer),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: row([Ic(i, size: 14, color: salah ? AppColors.onErrorContainer : (biasa ? AppColors.onPrimaryContainer : AppColors.onWarningContainer)), Flexible(child: teks(t, AppText.labelSm, c: salah ? AppColors.onErrorContainer : (biasa ? AppColors.onPrimaryContainer : AppColors.onWarningContainer)))], g: 4, min: true),
      );

  Widget _kartu(EventB e) {
    final o = store.org(e.orgId), izin = e.m.s('izinTanggal'), ada = izin.isNotEmpty, cocok = ada && izin == e.tanggal, mahal = e.paket.any((p) => p.harga > _batasHarga), sisa = e.m.i('sisaTinjau');
    final c = _cek.putIfAbsent(e.id, () => [cocok, !mahal, e.gambar.isNotEmpty && e.deskripsi.isNotEmpty]);
    final otomatis = [
      ('EO valid', 'EO belum terverifikasi', o?.terverifikasi ?? false),
      ('Bebas tunggakan', 'Masih ada tunggakan fee', !store.fee.any((f) => f.s('orgId') == e.orgId && f.s('status') == 'Terlambat')),
      ('QRIS aktif', 'QRIS atau rekening belum ada', (o?.rekening ?? '').isNotEmpty),
    ];
    final n = otomatis.where((x) => x.$3).length, boleh = n == 3 && c.every((x) => x);
    final harga = e.paket.map((p) => p.harga).toList()..sort();
    Widget baris(IconData i, String t) => row([Ic(i, size: 18, color: AppColors.primary), Expanded(child: teks(t, AppText.bodyMd, max: 1))], g: 6);
    Widget sisi(String t, String tgl, bool salah) => Expanded(
          child: Box(
            radius: 6,
            color: AppColors.surfaceContainerLowest,
            border: salah ? AppColors.error.withValues(alpha: .4) : AppColors.outlineVariant,
            padding: const EdgeInsets.all(10),
            child: col([teks(t, AppText.labelSm, c: salah ? AppColors.error : (t.contains('Izin') ? AppColors.primary : redup)), teks(tgl, AppText.mono, c: salah ? AppColors.error : null), teks(e.venue.isEmpty ? e.daerah : e.venue, AppText.bodyMd, c: redup)], g: 4, min: true),
          ),
        );
    return Kartu([
      row([Expanded(child: col([teks(e.nama, AppText.titleMd), teks('EO: ${e.eo}', AppText.bodyMd, c: redup)], g: 2, min: true)), capAwas('Sedang dicek')], top: true),
      Wrap(spacing: 6, runSpacing: 6, children: [
        sisa > 0 ? _tanda(Symbols.schedule, 'Sisa $sisa jam', biasa: true) : _tanda(Symbols.notifications_active, 'Lewat 24 jam', salah: true),
        if (e.m.b('pertama')) _tanda(Symbols.flag, 'Event pertama EO'),
        if (mahal) _tanda(Symbols.trending_up, 'Harga tinggi', salah: true),
        if (ada && !cocok) _tanda(Symbols.event_busy, 'Tanggal beda', salah: true),
      ]),
      row([
        Tap(onTap: () => lihatGambar(context, e.gambar, judul: e.nama), child: RoundedImage(e.gambar, width: 110, height: 102, radius: 6)),
        Expanded(child: col([baris(Symbols.calendar_today, e.tanggal), baris(Symbols.location_on, e.venue.isEmpty ? e.daerah : e.venue), baris(Symbols.storefront, '${store.jumlahBooth(e)} booth tersedia')], g: 6, min: true)),
      ], top: true),
      Box(
        radius: 12,
        color: ada && !cocok ? AppColors.errorContainer.withValues(alpha: .35) : AppColors.surfaceContainerLow,
        border: ada && !cocok ? AppColors.error.withValues(alpha: .3) : AppColors.outlineVariant,
        padding: const EdgeInsets.all(12),
        child: col([
          row([Expanded(child: teks('Surat Izin vs Pengajuan', AppText.labelSm, c: redup)), ada ? (cocok ? Chipi.sukses('Cocok') : Chipi.salah('Tanggal beda')) : Chipi.awas('Cek surat')]),
          IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [sisi('Surat Izin', ada ? izin : 'Buka suratnya', ada && !cocok), sisi('Pengajuan', e.tanggal, false)])),
        ], min: true),
      ),
      Box(
        radius: 12,
        color: AppColors.surfaceContainerLow,
        padding: const EdgeInsets.all(12),
        child: col([
          row([Expanded(child: teks('Paket Booth', AppText.labelSm, c: redup)), Flexible(child: teks(mahal ? 'Rata-rata: Rp350rb–900rb' : 'Wajar (${rpSingkat(harga.first)}–${rpSingkat(harga.last)})', AppText.labelSm, c: mahal ? AppColors.error : AppColors.success))]),
          for (var i = 0; i < e.paket.length; i += 3)
            row([
              for (var k = i; k < i + 3; k++)
                Expanded(
                  child: k >= e.paket.length
                      ? const SizedBox()
                      : Box(radius: 6, color: AppColors.surfaceContainerLowest, border: AppColors.outlineVariant, padding: const EdgeInsets.all(8), child: col([teks(e.paket[k].nama, AppText.labelSm, c: redup, max: 1, a: TextAlign.center), teks(rpSingkat(e.paket[k].harga), AppText.mono, c: e.paket[k].harga > _batasHarga ? AppColors.error : null, a: TextAlign.center)], g: 0, min: true)),
                ),
            ], g: 6),
        ], g: 6, min: true),
      ),
      Box(
        radius: 12,
        color: AppColors.surfaceContainerLow,
        border: AppColors.outlineVariant,
        padding: const EdgeInsets.all(12),
        child: col([
          teks('Cek Otomatis ($n/3)', AppText.labelSm, c: AppColors.primary),
          Wrap(spacing: 12, runSpacing: 4, children: [for (final (a, b, ok) in otomatis) row([Ic(ok ? Symbols.check_circle : Symbols.cancel, size: 16, color: ok ? AppColors.success : AppColors.error), Flexible(child: teks(ok ? a : b, AppText.labelSm, c: ok ? AppColors.onSuccessContainer : AppColors.error))], g: 4, min: true)]),
          const Hairline(),
          teks('Cek Pemilik (Wajib 3)', AppText.labelSm, c: redup),
          for (final (i, t) in const ['Izin cocok tanggal & lokasi', 'Harga paket wajar', 'Poster & info lengkap'].indexed)
            Tap(
              onTap: () => setState(() => c[i] = !c[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: row([
                  AnimatedContainer(duration: const Duration(milliseconds: 180), width: 18, height: 18, decoration: BoxDecoration(shape: BoxShape.circle, color: c[i] ? AppColors.primary : AppColors.surfaceContainerLowest, border: Border.all(color: c[i] ? AppColors.primary : AppColors.outline)), child: c[i] ? const Ic(Symbols.check, size: 13, color: AppColors.onPrimary, weight: 700) : null),
                  Expanded(child: teks(t, AppText.bodyMd, c: c[i] ? null : AppColors.error)),
                ]),
              ),
            ),
        ], g: 8, min: true),
      ),
      Pil('Lihat Detail, Denah & Surat Izin', () => _detail(e), icon: Symbols.visibility, besar: true),
      Pil.utama('Konfirmasi & Tayangkan', !boleh ? null : () async {
        if (await tanya(context, 'Tayangkan ${e.nama}?', 'UMKM langsung bisa melihat dan mendaftar.', ya: 'Ya, tayangkan', ikon: Symbols.campaign)) {
          store.putuskanEvent(e, true);
          if (mounted) setState(() => _kabar = '${e.nama} sudah tayang di katalog.');
        }
      }, besar: true),
      if (!boleh) teks(n < 3 ? 'Selesaikan dulu cek sistem yang belum lolos.' : 'Centang 3 pengecekan untuk menayangkan.', AppText.labelSm, c: AppColors.error, a: TextAlign.center),
      Pil.garis('Tolak', () async {
        final a = await mintaTeks(context, 'Tolak pengajuan', ket: 'Alasan ini dikirim ke panitia.', hint: 'Tulis alasan penolakan', ya: 'Tolak Event', bahaya: true, cepat: const ['Tanggal izin tidak cocok', 'Harga paket terlalu tinggi', 'Info event belum lengkap']);
        if (a != null) {
          store.putuskanEvent(e, false, alasan: a);
          if (mounted) setState(() => _kabar = '${e.nama} dikembalikan ke panitia.');
        }
      }, fg: AppColors.error, border: AppColors.error, besar: true),
    ], gap: 8);
  }

  void _detail(EventB e) => bukaRincian(context, e.nama, 'EO: ${e.eo}', [
        RoundedImage(e.gambar, height: 190, radius: 16),
        col([teks('Deskripsi Event', AppText.labelSm, c: AppColors.primary), teks(e.deskripsi, AppText.bodyMd)], g: 4, min: true),
        kotakIsi('Ringkasan Denah Booth', [for (final z in e.zona) '$z: ${e.booth.where((b) => b.zona == z).length} booth'].join('\n'), icon: Symbols.grid_view),
        kotakIsi('Isi Paket Booth', [for (final p in e.paket) '${p.nama} (${rp(p.harga)}, ${p.watt} W): ${p.isi.join(', ')}'].join('\n'), icon: Symbols.inventory_2),
        Tap(
          onTap: () => berkasAsli(e.m.s('izin'))
              ? lihatGambar(context, e.m.s('izin'), judul: 'Surat Izin')
              : bukaLembar<void>(context, judul: 'Surat Izin', ikon: Symbols.description, isi: (_, _) => [
                    kotakIsi(e.m.s('izin').isEmpty ? 'Belum ada berkas' : e.m.s('izin'), [if (e.m.s('izinCatatan').isNotEmpty) e.m.s('izinCatatan'), 'Tanggal di surat: ${e.m.s('izinTanggal').isEmpty ? e.tanggal : e.m.s('izinTanggal')}', 'Tanggal di pengajuan: ${e.tanggal}', 'Tempat: ${e.venue}, ${e.alamat}'].join('\n'), icon: Symbols.picture_as_pdf),
                  ]),
          child: Box(
            radius: 16,
            color: AppColors.primaryContainer.withValues(alpha: .4),
            border: AppColors.outlineVariant,
            padding: const EdgeInsets.all(12),
            child: col([
              row([const Ic(Symbols.description, size: 16, color: AppColors.onPrimaryContainer), Expanded(child: teks('Surat Izin', AppText.labelSm, c: AppColors.onPrimaryContainer))], g: 4),
              if (berkasAsli(e.m.s('izin'))) RoundedImage(e.m.s('izin'), height: 160, radius: 12) else barisKecil('Berkas', e.m.s('izin')),
              if (e.m.s('izinTanggal').isNotEmpty) barisKecil('Tanggal di surat', e.m.s('izinTanggal')),
              if (e.m.s('izinCatatan').isNotEmpty) teks(e.m.s('izinCatatan'), AppText.labelSm, c: redup),
            ], g: 6, min: true),
          ),
        ),
      ]);
}
