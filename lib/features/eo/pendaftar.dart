import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../util/contact.dart';
import '../../widgets/kit.dart';
import '../umkm/detail_event.dart' show hpRapi;
import 'dasar.dart';

Chipi _status(Pendaftaran d) => d.tahap == Tahap.menunggu
    ? (d.perbaikan ? Chipi.awas('Perlu Perbaikan') : Chipi.awas('Menunggu Konfirmasi'))
    : switch (d.tahap) {
        Tahap.ditolak => Chipi.salah('Ditolak'),
        Tahap.batal => Chipi.netral('Dibatalkan UMKM'),
        Tahap.kedaluwarsa => Chipi.netral('Kedaluwarsa'),
        Tahap.eventBatal => Chipi.salah('Event Dibatalkan'),
        _ => Chipi.sukses('Diterima'),
      };

/// Nomor antrean: yang perlu dicek paling atas.
Map<String, int> nomorAntre() {
  int urut(Pendaftaran d) => d.tahap == Tahap.menunggu ? (d.perbaikan ? 3 : 0) : (d.cekBayar ? 1 : (d.tahap == Tahap.tagihan ? 2 : (d.lunas ? 4 : 5)));
  final l = [for (final (i, d) in store.daftarOrg.indexed) (i, d)]..sort((a, b) => urut(a.$2) != urut(b.$2) ? urut(a.$2) - urut(b.$2) : a.$1 - b.$1);
  return {for (final (i, x) in l.indexed) x.$2.id: i + 1};
}

class DaftarPendaftar extends StatefulWidget {
  const DaftarPendaftar({super.key, this.eventId, this.awal = 0});
  final String? eventId;
  final int awal;
  @override
  State<DaftarPendaftar> createState() => _DaftarPendaftarState();
}

class _DaftarPendaftarState extends State<DaftarPendaftar> {
  late int _f = widget.awal;
  static const _tab = ['Semua', 'Menunggu', 'Cek Bayar', 'Diterima', 'Perbaikan', 'Ditolak'];

  @override
  Widget build(BuildContext context) {
    final semua = [for (final d in store.daftarOrg) if (widget.eventId == null || d.eventId == widget.eventId) d];
    final no = nomorAntre();
    semua.sort((a, b) => no[a.id]! - no[b.id]!);
    final l = semua.where((d) => switch (_f) { 0 => true, 1 => d.tahap == Tahap.menunggu && !d.perbaikan, 2 => d.cekBayar, 3 => d.lunas || d.belumBayar, 4 => d.perbaikan && d.tahap == Tahap.menunggu, _ => !d.aktif && !d.lunas }).toList();
    final tunggu = semua.where((d) => d.tahap == Tahap.menunggu && !d.perbaikan).length, bayar = semua.where((d) => d.cekBayar).length;
    return LayarEo(judul: 'Konfirmasi Pendaftar', besar: true, nav: 1, atas: 24, isi: [
      col([
        judulBesar('Konfirmasi Pendaftar', '${widget.eventId == null ? 'Semua event aktif' : store.event(widget.eventId!)?.nama} • $tunggu pendaftaran dan $bayar pembayaran perlu dicek'),
        barisSaring(_tab, _f, (i) => setState(() => _f = i), pad: 0, bg: AppColors.surfaceContainerLowest),
      ], min: true),
      col([
        row([teks('Daftar Pendaftar', AppText.titleMd), teks('Ketuk untuk periksa', AppText.labelSm, c: redup)], jb: true),
        ganti(_f, col([
          if (l.isEmpty) const Kosong(Symbols.how_to_reg, 'Tidak ada data', 'Belum ada pendaftar pada saringan ini.'),
          for (final d in l)
            Kartu([
              row([
                Expanded(
                  child: col([
                    Wrap(spacing: 6, runSpacing: 4, children: [
                      Chipi('#${no[d.id]}', px: 8),
                      _status(d),
                      if (d.lunas) Chipi.sukses('Tiket Aktif • Lunas'),
                      if (d.cekBayar) Chipi.awas('Cek Pembayaran'),
                      if (d.belumBayar) Chipi.awas('Menunggu Bayar'),
                    ]),
                    teks(d.usaha, AppText.titleMd.leadingSnug),
                    row([const Ic(Symbols.event, size: 15, color: AppColors.primary), Expanded(child: teks(store.event(d.eventId)?.nama ?? '', AppText.labelSm, c: AppColors.primary, max: 1))], g: 4),
                    teks('${d.jenis} • Booth ${d.booth}', AppText.bodyMd, c: redup),
                  ], g: 4, min: true),
                ),
                const Ic(Symbols.chevron_right, size: 20, color: redup),
              ], g: 12),
            ], padding: const EdgeInsets.all(14), onTap: () => context.push('/eo/pendaftar/${d.id}')),
        ], min: true)),
      ], min: true),
    ]);
  }
}

/// Data lengkap pendaftar dan keputusan panitia.
class DetailPendaftar extends StatefulWidget {
  const DetailPendaftar(this.id, {super.key});
  final String id;
  @override
  State<DetailPendaftar> createState() => _DetailPendaftarState();
}

class _DetailPendaftarState extends State<DetailPendaftar> {
  final _alasan = TextEditingController();
  String? _salah;
  final _cek = {0, 1, 2}, _cekUang = <int>{};
  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  bool _butuhAlasan() {
    if (_alasan.text.trim().length >= 5) return true;
    setState(() => _salah = 'Tuliskan alasannya terlebih dahulu.');
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final d = store.daftar(widget.id);
    if (d == null) return const LayarEo(judul: 'Cek Pendaftaran', kembali: '/eo/pendaftar', nav: 1, isi: [Kosong(Symbols.search_off, 'Data tidak ditemukan', 'Pendaftaran ini sudah tidak ada.')]);
    final e = store.event(d.eventId)!, p = e.paket.where((x) => x.nama == d.paket).firstOrNull;
    final cek = d.tahap == Tahap.menunggu && !d.perbaikan;
    return LayarEo(judul: cek ? 'Cek Pendaftaran' : d.cekBayar ? 'Cek Pembayaran' : 'Data Pendaftar Lengkap', besar: true, kembali: '/eo/pendaftar', nav: 1, atas: 24, isi: [
      if (d.belumBayar)
        Reveal2(child: Box(radius: 12, color: AppColors.successContainer, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: row([const Ic(Symbols.task_alt, size: 20, color: AppColors.onSuccessContainer), Expanded(child: teks('Tagihan sudah dikirim. Setelah UMKM mengirim bukti bayar, cek pembayarannya di sini.', AppText.bodyMd, c: AppColors.onSuccessContainer))], top: true, g: 10))),
      Kartu([
        row([
          Expanded(
            child: col([
              Wrap(spacing: 6, runSpacing: 4, children: [Chipi('Antrean #${nomorAntre()[d.id]}'), cek ? Chipi.awas('Perlu Dicek') : _status(d), if (d.cekBayar) Chipi.awas('Cek Pembayaran'), if (d.lunas) Chipi.sukses('Tiket Aktif • Lunas')]),
              Padding(padding: const EdgeInsets.only(top: 4), child: teks(d.usaha, AppText.titleMd)),
              teks('${d.jenis} • Daftar ${d.waktu}', AppText.bodyMd, c: redup),
            ], g: 2, min: true),
          ),
          teks(rp(d.harga), AppText.mono.semibold, c: AppColors.primary),
        ], top: true),
        kotakLembut([
          barisKecil('Event', e.nama, warna: AppColors.primary),
          barisKecil('Pemilik & Kontak', '${d.pemilik} • ${hpRapi(d.hp)}'),
          barisKecil('Slot Booth', 'Booth ${d.booth} — ${d.zona.split(' — ').last}'),
          barisKecil('Paket Dipilih', '${d.paketTeks}${p == null ? '' : ' • ${p.isi.skip(1).take(2).join(', ')}'}'),
          row([teks('Persetujuan S&K', AppText.labelSm, c: redup), row([const Ic(Symbols.verified, size: 16, color: AppColors.success), teks('Disetujui UMKM', AppText.labelSm, c: AppColors.success)], g: 4, min: true)], jb: true),
        ]),
        Box(
          radius: 12,
          color: AppColors.surfaceContainerLow,
          border: AppColors.outlineVariant,
          padding: const EdgeInsets.all(12),
          child: row([
            Tap(onTap: () => lihatGambar(context, d.foto.isEmpty ? e.gambar : d.foto, judul: 'Foto Produk'), child: RoundedImage(d.foto.isEmpty ? e.gambar : d.foto, width: 64, height: 64, radius: 12)),
            Expanded(child: col([teks('Produk yang Didaftarkan', AppText.labelSm), teks(d.produk, AppText.bodyMd, c: redup)], g: 2, min: true)),
          ], g: 12, top: true),
        ),
        if (d.m.ls('alat').isNotEmpty) teks('Alat listrik: ${d.m.ls('alat').join(', ')} (${totalWatt(d.m.ls('alat'))} W)', AppText.labelSm, c: redup),
        if (d.lunas)
          kotakLembut([
            row([teks('Data Bukti Pembayaran', AppText.labelSm), Chipi.sukses('Lunas • Tiket Aktif')], jb: true),
            row([
              RoundedImage(d.bukti.isEmpty ? Img.bukti : d.bukti, width: 48, height: 48, radius: 12),
              Expanded(child: col([teks('Bukti_QRIS_${d.id.split('-').last}.jpg', AppText.labelLg, max: 1), teks(d.waktuBayar.isEmpty ? 'QRIS' : 'QRIS • Dibayar ${d.waktuBayar}', AppText.labelSm, c: redup)], g: 0, min: true)),
              PillButton(label: 'Lihat Bukti', minHeight: 44, variant: PillVariant.putih, textStyle: AppText.labelSm.c(AppColors.primary), onTap: () => lihatGambar(context, d.bukti.isEmpty ? Img.bukti : d.bukti, judul: 'Bukti Pembayaran')),
            ], g: 10),
          ]),
        if (d.alasanBayar.isNotEmpty && d.belumBayar) kotakAwas('Bukti diminta ulang: ${d.alasanBayar}'),
        if (d.belumBayar) teks(d.batasBayar > 0 ? 'UMKM sedang membayar (batas 30 menit).' : 'Menunggu UMKM membuka tagihan, paling lambat 24 jam sejak dikirim.', AppText.bodyMd, c: redup),
        if (d.alasan.isNotEmpty) kotakAwas('Catatan: ${d.alasan}'),
        PillButton(label: 'Hubungi via WhatsApp', leading: Symbols.chat, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.successTonal, onTap: () => openWhatsApp(context, d.hp, text: 'Halo ${d.pemilik}, kami panitia ${e.nama}.')),
      ], gap: 16),
      if (d.cekBayar)
        Kartu([
          row([teks('Cek Pembayaran', AppText.titleMd), Chipi.awas('Menunggu Kamu')], jb: true),
          Tap(onTap: () => lihatGambar(context, d.bukti.isEmpty ? Img.bukti : d.bukti, judul: 'Bukti Pembayaran'), child: RoundedImage(d.bukti.isEmpty ? Img.bukti : d.bukti, height: 260, radius: 12, fit: BoxFit.contain)),
          PillButton(label: 'Lihat Bukti', leading: Symbols.zoom_in, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () => lihatGambar(context, d.bukti.isEmpty ? Img.bukti : d.bukti, judul: 'Bukti Pembayaran')),
          kotakLembut([
            row([teks('Harus dibayar', AppText.titleMd), teks(rp(d.harga), AppText.mono.semibold, c: AppColors.primary)], jb: true),
            barisKecil('Bukti dikirim', d.waktuBayar),
          ]),
          kotakLembut([
            teks('Centang setelah kamu cocokkan dengan rekening', AppText.labelSm, c: redup),
            for (final (i, t) in ['Uang ${rp(d.harga)} sudah masuk', 'Nama pengirim dan tanggal sesuai'].indexed)
              Tap(onTap: () => setState(() => _cekUang.contains(i) ? _cekUang.remove(i) : _cekUang.add(i)), child: row([DesignCheck(_cekUang.contains(i)), Expanded(child: teks(t, AppText.bodyMd))], g: 10)),
          ]),
          kolom('Alasan (wajib diisi jika bukti tidak sesuai)', Isian(controller: _alasan, maxLines: 2, hint: 'Contoh: Nominal kurang Rp20.000', onChanged: (_) => _salah == null ? null : setState(() => _salah = null))),
          if (_salah != null) kotakSalah(_salah!),
          col([
            PillButton(label: 'Konfirmasi & Terbitkan Tiket', leading: Symbols.confirmation_number, iconSize: 18, expand: true, minHeight: 44, onTap: () {
              if (_cekUang.length < 2) return setState(() => _salah = 'Centang kedua pengecekan dulu.');
              store.terimaBayar(d);
              _alasan.clear();
              showInfo(context, 'Tiket QR ${d.usaha} sudah terbit.');
            }),
            PillButton(label: 'Minta Unggah Ulang Bukti', leading: Symbols.upload_file, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.warningTonal, onTap: () {
              if (!_butuhAlasan()) return;
              store.mintaBayarUlang(d, _alasan.text.trim());
              _alasan.clear();
              _cekUang.clear();
              showInfo(context, 'UMKM diminta mengunggah ulang bukti.');
            }),
          ], min: true),
        ], gap: 16),
      if (cek)
        Kartu([
          row([teks('Cek & Rincian Tagihan', AppText.titleMd), const Chipi('Siap Dikirim')], jb: true),
          kotakLembut([
            teks('Pastikan data sesuai sebelum kirim tagihan', AppText.labelSm, c: redup),
            for (final (i, t) in ['Data usaha & produk sesuai kategori event', 'Slot Booth ${d.booth} tersedia', 'Nominal tagihan sesuai paket yang dipilih'].indexed)
              Tap(onTap: () => setState(() => _cek.contains(i) ? _cek.remove(i) : _cek.add(i)), child: row([DesignCheck(_cek.contains(i)), Expanded(child: teks(t, AppText.bodyMd))], g: 10)),
          ]),
          kotakLembut([
            row([Expanded(child: teks('Sewa Booth ${d.booth}, ${d.paketTeks}', AppText.bodyMd, c: redup)), teks(rp(d.harga), AppText.mono)]),
            const Hairline(),
            row([teks('Total Tagihan', AppText.titleMd), teks(rp(d.harga), AppText.mono.semibold, c: AppColors.primary)], jb: true),
          ]),
          kolom('Alasan (wajib diisi jika Tolak atau Minta Perbaikan)', Isian(controller: _alasan, maxLines: 2, hint: 'Contoh: Menu belum sesuai kategori event', onChanged: (_) => _salah == null ? null : setState(() => _salah = null))),
          if (_salah != null) kotakSalah(_salah!),
          col([
            PillButton(label: 'Konfirmasi & Kirim Tagihan', leading: Symbols.send, iconSize: 18, expand: true, minHeight: 44, onTap: _cek.length < 3 ? null : () => store.terima(d)),
            PillButton(label: 'Minta Perbaikan', leading: Symbols.edit_note, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.warningTonal, onTap: () => _butuhAlasan() ? store.mintaPerbaikan(d, _alasan.text.trim()) : null),
            PillButton(label: 'Tolak Pendaftaran', expand: true, minHeight: 44, variant: PillVariant.errorTonal, onTap: () async {
              if (!_butuhAlasan()) return;
              if (await tanya(context, 'Tolak ${d.usaha}?', 'Booth ${d.booth} dilepas dan UMKM menerima alasanmu.', ya: 'Ya, tolak', bahaya: true)) store.tolak(d, _alasan.text.trim());
            }),
          ], min: true),
        ], gap: 16),
    ]);
  }
}

class Pengumuman extends StatefulWidget {
  const Pengumuman({super.key, this.eventId});
  final String? eventId;
  @override
  State<Pengumuman> createState() => _PengumumanState();
}

class _PengumumanState extends State<Pengumuman> {
  final _ev = eventJalan..sort((a, b) => a.mulai.compareTo(b.mulai));
  late int _i = _ev.indexWhere((e) => e.id == widget.eventId).clamp(0, 999);
  int _s = 0;
  final _j = TextEditingController(), _p = TextEditingController();
  bool _kosong = false, _ok = false;
  @override
  void dispose() {
    _j.dispose();
    _p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ev.isEmpty) return LayarEo(judul: 'Pengumuman ke Tenant', nav: 0, isi: [Kosong(Symbols.campaign, 'Belum ada event tayang', 'Pengumuman dikirim ke tenant di event yang sudah tayang.', tombol: 'Buat Event', onTap: () => context.push('/eo/event/baru'))]);
    final e = _ev[_i], lunas = store.daftarEvent(e.id).where((d) => d.lunas).toList();
    final zona = {for (final d in lunas) d.zona.split(' — ').first}.toList()..sort();
    final sasaran = ['Semua Tenant (${lunas.length})', for (final z in zona) 'Tenant $z (${lunas.where((d) => d.zona.startsWith(z)).length})'];
    if (_s >= sasaran.length) _s = 0;
    return LayarEo(judul: 'Pengumuman ke Tenant', nav: 0, atas: 24, gap: 24, isi: [
      judulBesar('Pengumuman ke Tenant', '${e.nama} • ${lunas.length} tenant terkonfirmasi'),
      Kartu([
        teks('Tulis Pengumuman Baru', AppText.titleMd),
        kolom('Pilih event', DesignSelect(options: [for (final x in _ev) x.nama], value: _i, onChanged: (v) => setState(() => _i = v))),
        kolom('Sasaran penerima', DesignSelect(options: sasaran, value: _s, onChanged: (v) => setState(() => _s = v))),
        kolom('Judul pengumuman', Isian(controller: _j, hint: 'Contoh: Jadwal Loading & ID Card', onChanged: (_) => setState(() => _ok = false)), wajib: true),
        kolom('Isi pesan', Isian(controller: _p, maxLines: 3, hint: 'Tulis info penting untuk tenant...', onChanged: (_) => setState(() => _ok = false)), wajib: true),
        kotakLembut([
          row([row([const Ic(Symbols.visibility, size: 16, color: AppColors.primary), teks('Pratinjau Pesan', AppText.labelSm)], g: 6, min: true), Flexible(child: Chipi(sasaran[_s]))], jb: true),
          Kartu([teks(e.nama, AppText.labelSm, c: AppColors.primary), teks(_j.text.isEmpty ? 'Judul pengumuman tampil di sini' : _j.text, AppText.titleMd), teks(_p.text.isEmpty ? 'Isi pesan pengumuman untuk tenant akan tampil di sini sebelum dikirim.' : _p.text, AppText.bodyMd, c: redup)], radius: 12, padding: const EdgeInsets.all(12), gap: 4),
        ]),
        if (_kosong) kotakSalah('Judul pengumuman dan isi pesan wajib diisi.'),
        PillButton(label: 'Kirim Pengumuman', expand: true, minHeight: 44, onTap: () {
          if (_j.text.trim().isEmpty || _p.text.trim().isEmpty) return setState(() => _kosong = true);
          store.umumkan(e, _j.text.trim(), _p.text.trim(), _s == 0 ? 'Semua Tenant' : zona[_s - 1]);
          FocusScope.of(context).unfocus();
          setState(() {
            _j.clear();
            _p.clear();
            _kosong = false;
            _ok = true;
          });
        }),
        if (_ok) Reveal2(child: catatanKotak('Pengumuman terkirim ke tenant.', icon: Symbols.check_circle, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer)),
      ]),
      col([
        teks('Riwayat Pengumuman', AppText.titleMd),
        for (final p in store.tabel('pengumuman').where((p) => _ev.any((x) => x.id == p.s('eventId'))))
          Kartu([
            row([Expanded(child: teks(p.s('judul'), AppText.titleMd)), const Chipi('Notif UMKM')], top: true),
            teks(p.s('isi'), AppText.bodyMd, c: redup),
            const Hairline(),
            row([Expanded(child: teks('${p.s('event')} • ${p.s('sasaran')} • ${p.s('tgl')}', AppText.labelSm, c: redup)), teks(p.s('baca'), AppText.labelSm.semibold, c: AppColors.success)]),
          ], radius: 12, gap: 6),
      ], g: 10, min: true),
    ]);
  }
}

