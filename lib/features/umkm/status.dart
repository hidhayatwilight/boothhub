import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../util/contact.dart';
import '../../util/dokumen.dart';
import '../../widgets/kit.dart';
import '../../widgets/nav.dart';
import 'form_daftar.dart';

/// Satu alamat untuk semua tahap: isinya mengikuti tahap pendaftaran.
class StatusDaftar extends StatelessWidget {
  const StatusDaftar(this.id, {super.key, this.tiket = false});
  final String id;

  /// Layar "Tiket Booth Aktif" yang muncul setelah panitia mengonfirmasi pembayaran.
  final bool tiket;

  @override
  Widget build(BuildContext context) {
    final d = store.daftar(id);
    if (d == null || d.akunId != store.akun?.id) {
      return MobilePage(topBar: kepalaStatus(context, 'Status Pendaftaran', () => context.go('/riwayat')), child: const Padding(padding: EdgeInsets.all(16), child: Align(alignment: Alignment.topCenter, child: Kosong(Symbols.search_off, 'Pendaftaran tidak ditemukan', 'Cek lagi di menu Riwayat.'))));
    }
    final e = store.event(d.eventId)!;
    final (judul, isi) = switch (d.tahap) {
      Tahap.menunggu => ('Status Pendaftaran', _menunggu(context, d, e)),
      Tahap.tagihan when d.cekBayar => ('Status Pendaftaran', _cekBayar(context, d, e)),
      Tahap.tagihan => ('Status Pendaftaran', <Widget>[Tagihan(d, e, key: ValueKey('t${d.id}'))]),
      Tahap.lunas => tiket ? ('Tiket Booth Aktif', _tiketAktif(context, d, e)) : ('Status Pendaftaran', _panduan(context, d, e)),
      Tahap.selesai => ('Event Selesai', <Widget>[Ulasan(d, e, key: ValueKey('u${d.id}'))]),
      _ => ('Status Pendaftaran', _tutup(context, d, e)),
    };
    return MobilePage(
      fillHeight: false,
      topBar: kepalaStatus(context, judul, () => balik(context, '/riwayat')),
      floating: const NavUmkm(2),
      child: Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 112), child: _KeAtas('${d.tahap}${d.perbaikan}${d.cekBayar}', child: ganti('${d.tahap}$tiket${d.perbaikan}${d.cekBayar}', col(staggered(isi, stepMs: 50), g: 16, min: true)))),
    );
  }

  List<Widget> _menunggu(BuildContext context, Pendaftaran d, EventB e) => [
        if (d.perbaikan)
          kartuStatus(Symbols.edit_note, 'Perlu Perbaikan', 'Lengkapi Datamu', 'Catatan panitia: *${d.alasan}*', AppColors.accentPink, AppColors.accentPinkContainer, AppColors.onAccentPinkContainer,
              bawah: PillButton(label: 'Perbaiki Sekarang', expand: true, onTap: () => _perbaiki(context, d)))
        else
          kartuStatus(Symbols.hourglass_top, 'Sedang Diverifikasi', 'Pendaftaran Sedang Diperiksa', 'Data pendaftaranmu sedang diperiksa panitia. Jika sesuai, tagihan pembayaran akan langsung muncul. Jika tidak sesuai, pendaftaran akan ditolak beserta alasannya.', AppColors.warning, AppColors.warningContainer, AppColors.onWarningContainer),
        _alur(1),
        _rincian(d, e, 'Tagihan Booth', 'Status Pendaftaran', Chipi(d.perbaikan ? 'Perlu Perbaikan' : 'Sedang Diperiksa Panitia', icon: Symbols.schedule, bg: AppColors.warningContainer, fg: AppColors.onWarningContainer, px: 14, py: 8)),
        col([
          PillButton(label: 'Lihat Riwayat Daftar', expand: true, minHeight: 44, onTap: () => context.go('/riwayat')),
          PillButton(label: 'Kembali ke Beranda', expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () => context.go('/beranda')),
          _tombolBatal(context, d),
        ], min: true),
      ];

  /// Bukti bayar sudah dikirim, tinggal menunggu panitia.
  List<Widget> _cekBayar(BuildContext context, Pendaftaran d, EventB e) => [
        _KeTiket(d, child: kartuStatus(Symbols.hourglass_top, 'Pembayaran Dicek', 'Pembayaran Sedang Dicek Panitia', 'Bukti bayarmu sudah terkirim. Setelah panitia mengonfirmasi, *Tiket QR Booth ${d.booth}* dan panduan event langsung terbuka di sini.', AppColors.warning, AppColors.warningContainer, AppColors.onWarningContainer)),
        _alur(3),
        Kartu([
          row([teks('Bukti Pembayaran', AppText.titleMd), Chipi.awas('Dicek Panitia')], jb: true),
          row([
            RoundedImage(d.bukti, width: 56, height: 56, radius: 12),
            Expanded(child: col([teks(rp(d.harga), AppText.titleMd), teks('Dikirim ${d.waktuBayar}', AppText.labelSm, c: redup)], g: 0, min: true)),
            PillButton(label: 'Lihat Bukti', minHeight: 44, variant: PillVariant.tonal, textStyle: AppText.labelSm, onTap: () => lihatGambar(context, d.bukti, judul: 'Bukti Pembayaran')),
          ], g: 10),
        ], radius: 24),
        _rincian(d, e, 'Total Dibayar', 'Status Pembayaran', Chipi('Sedang Dicek', icon: Symbols.schedule, bg: AppColors.warningContainer, fg: AppColors.onWarningContainer, px: 14, py: 8)),
        col([
          PillButton(label: 'Lihat Riwayat Daftar', expand: true, minHeight: 44, onTap: () => context.go('/riwayat')),
          PillButton(label: 'Hubungi Panitia', leading: Symbols.chat, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.successTonal, onTap: () => openWhatsApp(context, e.wa, text: 'Halo, saya ${d.usaha}. Bukti bayar Booth ${d.booth} (${d.id}) sudah saya kirim.')),
          _tombolBatal(context, d),
        ], min: true),
      ];

  void _perbaiki(BuildContext context, Pendaftaran d) {
    final c0 = TextEditingController(text: d.produk);
    var foto = d.m.ls('fotoProduk');
    bukaLembar<void>(context, judul: 'Perbaiki Data', ikon: Symbols.edit_note, isi: (c, set) => [
          kotakAwas(d.alasan),
          kolom('Produk yang dijual', Isian(controller: c0, maxLines: 3)),
          kolom('Foto produk', FotoFoto(foto, maks: 3, ubah: (f) => set(() => foto = f))),
          PillButton(label: 'Kirim Perbaikan', expand: true, onTap: () {
            if (c0.text.trim().isEmpty) return;
            store.kirimPerbaikan(d, produk: c0.text.trim(), foto: foto);
            Navigator.pop(c);
            showInfo(context, 'Perbaikan terkirim ke panitia.');
          }),
        ]);
  }

  List<Widget> _tiketAktif(BuildContext context, Pendaftaran d, EventB e) => [
        kartuStatus(Symbols.check_circle, 'Pembayaran Dikonfirmasi', 'Tiket Booth Kamu Sudah Aktif', 'Panitia sudah mengonfirmasi pembayaranmu. Tiket QR untuk *Booth ${d.booth}* langsung aktif dan siap digunakan saat check-in di lokasi event.', AppColors.success, AppColors.successContainer, AppColors.onSuccessContainer),
        _alur(4, ikonAkhir: Symbols.confirmation_number, hijau: true),
        Kartu([
          barisEvent(e, '${e.tanggal} • ${e.alamat}'),
          const Hairline(),
          Box(
            radius: 24,
            color: AppColors.surfaceContainerLow,
            border: AppColors.outlineVariant,
            padding: const EdgeInsets.all(16),
            child: col([
              Center(child: Chipi('Tiket Masuk Booth • Lunas', icon: Symbols.verified, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer, px: 12, py: 4)),
              Center(child: Box(radius: 24, color: Colors.white, border: AppColors.outlineVariant, padding: const EdgeInsets.all(18), child: KodeQr(d.tiket, size: 140))),
              teks(d.tiket, AppText.titleMd.mono, a: TextAlign.center),
              teks('Tunjukkan kode QR ini ke panitia saat check-in di lokasi event', AppText.labelSm, c: redup, a: TextAlign.center),
            ], g: 10, min: true),
          ),
          info('Nama Usaha', d.usaha),
          info('Booth & Paket', '${d.booth} • ${d.paketTeks}'),
          info('Total Dibayar', rp(d.harga), vs: AppText.titleMd),
          row([teks('Status Pembayaran', AppText.bodyMd, c: redup), Chipi('Lunas • Tiket Aktif', icon: Symbols.check_circle, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer, px: 14, py: 8)], jb: true),
        ], radius: 24),
        col([
          PillButton(label: 'Lihat Panduan Event', expand: true, minHeight: 44, onTap: () => context.go('/status/${d.id}')),
          PillButton(label: 'Lihat Riwayat Daftar', expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () => context.go('/riwayat')),
          _tombolBatal(context, d),
        ], min: true),
      ];

  List<Widget> _panduan(BuildContext context, Pendaftaran d, EventB e) {
    final p = e.panduan, tm = tglTeks(e.mulai);
    final paket = e.paket.where((x) => x.nama == d.paket).firstOrNull;
    final bolehUlas = d.hadir.isNotEmpty;
    Widget lipat(IconData i, Color bg, Color fg, String j, String t) => Box(
          radius: 16,
          color: AppColors.surfaceContainerLow,
          border: AppColors.outlineVariant,
          padding: const EdgeInsets.all(10),
          child: Lipat(
            kepala: (_) => row([Box(width: 36, height: 36, radius: 16, color: bg, alignment: Alignment.center, child: Ic(i, size: 20, color: fg)), Expanded(child: teks(j, AppText.labelLg, max: 1))], g: 10),
            child: Padding(padding: const EdgeInsets.fromLTRB(46, 6, 8, 4), child: teks(t, AppText.bodyMd, c: redup)),
          ),
        );
    return [
      kartuStatus(Symbols.menu_book, 'Siap Berjualan', 'Panduan Event & Persiapan Hari-H', 'Semua tahap pendaftaran sudah lengkap. Ikuti jadwal loading booth *${d.booth}* dan aturan kelistrikan *${d.watt} W* di bawah ini.', AppColors.primary, AppColors.primaryContainer, AppColors.primary),
      _alur(4, akhir: 'Tiket & Panduan'),
      Kartu([
        barisEvent(e, 'Booth ${d.booth} • ${d.paketTeks} • ${e.tanggal}'),
        const Hairline(),
        col([
          lipat(Symbols.local_shipping, AppColors.primaryContainer, AppColors.primary, 'Jadwal Loading Barang', '$tm, ${p.s('ldMulai').replaceAll(':', '.')}–${p.s('ldSelesai').replaceAll(':', '.')} WIB • ${p.s('ldGerbang')}'),
          lipat(Symbols.bolt, AppColors.accentYellowContainer, AppColors.onAccentYellowContainer, 'Fasilitas & Batas Daya (${d.watt} W)', '${paket?.isi.join(', ') ?? d.paket}. Gunakan alat sesuai daya paketmu.'),
          lipat(Symbols.qr_code_scanner, AppColors.successContainer, AppColors.onSuccessContainer, 'Check-in Hari-H', 'Tunjukkan QR tiketmu ke panitia di meja registrasi untuk mencatat kehadiran booth ${d.booth}.'),
        ], min: true),
      ], radius: 24),
      Kartu([
        row([
          Expanded(
            child: col([
              Align(alignment: Alignment.centerLeft, child: Chipi.sukses('Tiket QR Aktif', icon: Symbols.qr_code_2)),
              teks('Tiket Check-in Booth', AppText.titleMd),
              teks('Tunjukkan QR ini ke panitia saat registrasi ulang di lokasi event.', AppText.bodyMd, c: redup),
              teks('${d.id} • Booth ${d.booth}', AppText.labelSm.mono, c: AppColors.primary),
            ], g: 4, min: true),
          ),
          Tap(
            onTap: () => bukaQr(context, d, e),
            child: Stack(clipBehavior: Clip.none, children: [
              Box(radius: 24, color: Colors.white, border: AppColors.outlineVariant, padding: const EdgeInsets.all(12), child: KodeQr(d.tiket, size: 78)),
              const Positioned(bottom: -6, right: -6, child: Box(width: 26, height: 26, radius: 99, color: AppColors.primary, alignment: Alignment.center, child: Ic(Symbols.zoom_in, size: 14, color: AppColors.onPrimary))),
            ]),
          ),
        ], g: 12),
        const Hairline(),
        row([
          Expanded(child: PillButton(label: 'Preview QR', leading: Symbols.zoom_in, iconSize: 16, gap: 6, expand: true, minHeight: 44, textStyle: AppText.labelSm, variant: PillVariant.neutral, onTap: () => bukaQr(context, d, e))),
          Expanded(child: PillButton(label: 'Unduh Tiket', leading: Symbols.download, iconSize: 16, gap: 6, expand: true, minHeight: 44, textStyle: AppText.labelSm, variant: PillVariant.tonal, onTap: () => unduhTiket(context, d, e))),
        ]),
      ], radius: 24),
      if (store.faseEvent(e) == 'hariH')
        Kartu([
          row([const IkonBulat(Symbols.report_problem, bg: AppColors.warningContainer, fg: AppColors.onWarningContainer), Expanded(child: col([teks('Ada kendala di booth?', AppText.titleMd), teks('Event sedang berjalan. Lapor, panitia langsung datang.', AppText.labelSm, c: redup)], g: 0, min: true))], g: 10),
          PillButton(label: 'Lapor Kendala', expand: true, minHeight: 44, variant: PillVariant.warningTonal, onTap: () => context.push('/kendala?untuk=${d.id}')),
        ], radius: 24),
      Kartu([
        Lipat(
          kepala: (_) => _kepalaLipat(Symbols.call, AppColors.surfaceContainerLow, AppColors.onSurface, 'Kontak Panitia', 'Saat Hari-H'),
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: col([
              teksTebal('Jika ada kendala teknis atau kebutuhan booth di lokasi event, hubungi *${e.pic}* di ${e.wa}.', AppText.bodyMd.c(redup)),
              PillButton(label: 'Hubungi ${e.pic.split(' (').first}', leading: Symbols.call, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () => telepon(context, e.wa)),
              PillButton(label: 'Chat WhatsApp', leading: Symbols.chat, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.successTonal, onTap: () => openWhatsApp(context, e.wa, text: 'Halo, saya ${d.usaha} di Booth ${d.booth}.')),
            ], g: 10, min: true),
          ),
        ),
      ], radius: 24),
      Kartu([
        Lipat(
          kepala: (_) => _kepalaLipat(Symbols.rate_review, AppColors.primaryContainer, AppColors.primary, 'Ulasan Event', 'Aktif setelah check-in – selesai', warna: AppColors.primary),
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: col([
              teks(d.sudahUlas ? 'Ulasanmu sudah terkirim. Terima kasih!' : 'Fitur ulasan event akan aktif setelah kamu melakukan check-in di lokasi atau saat event selesai.', AppText.bodyMd, c: redup),
              if (!d.sudahUlas) PillButton(label: 'Beri Ulasan Event', leading: Symbols.rate_review, iconSize: 18, expand: true, minHeight: 44, variant: bolehUlas ? PillVariant.primary : PillVariant.neutral, onTap: () => bolehUlas ? context.push('/ulasan/${d.id}') : showInfo(context, 'Ulasan bisa diisi setelah check-in di lokasi.')),
            ], g: 10, min: true),
          ),
        ),
      ], radius: 24),
      col([
        PillButton(label: 'Buka Panduan Lengkap', expand: true, minHeight: 44, onTap: () => context.push('/panduan/${d.id}')),
        _tombolBatal(context, d),
      ], min: true),
    ];
  }

  Widget _kepalaLipat(IconData i, Color bg, Color fg, String j, String s, {Color warna = redup}) =>
      row([Box(width: 36, height: 36, radius: 16, color: bg, border: AppColors.outlineVariant, alignment: Alignment.center, child: Ic(i, size: 20, color: fg)), Expanded(child: col([teks(j, AppText.titleMd), teks(s, AppText.labelSm, c: warna)], g: 0, min: true))], g: 10);

  List<Widget> _tutup(BuildContext context, Pendaftaran d, EventB e) {
    final batalEo = d.tahap == Tahap.eventBatal;
    final (i, l, j, t) = switch (d.tahap) {
      Tahap.kedaluwarsa => (Symbols.timer_off, 'Kedaluwarsa', 'Waktu Bayar Habis', '${d.alasan.isEmpty ? 'Batas pembayaran 30 menit terlewat.' : d.alasan} *Booth ${d.booth}* dilepas kembali. Kamu bisa mendaftar ulang.'),
      Tahap.ditolak => (Symbols.block, 'Ditolak', 'Pendaftaran Belum Diterima', 'Alasan panitia: *${d.alasan}*'),
      Tahap.eventBatal => (Symbols.event_busy, 'Event Dibatalkan', 'Panitia Membatalkan Event', d.alasan),
      _ => (Symbols.event_busy, 'Dibatalkan', 'Pendaftaran Dibatalkan', 'Slot *Booth ${d.booth}* telah dilepas kembali agar dapat dipesan peserta lain.'),
    };
    final r = store.tabel('refund').where((x) => x.s('daftarId') == d.id).firstOrNull;
    return [
      kartuStatus(i, l, j, t, AppColors.error, AppColors.errorContainer, AppColors.onErrorContainer),
      if (batalEo && r != null)
        Kartu([
          row([teks('Pengembalian Uang 100%', AppText.titleMd), r.b('selesai') ? Chipi.sukses('Sudah Dikirim') : Chipi.awas('Diproses')], jb: true),
          info('Jumlah', rp(r.i('nominal')), vs: AppText.titleMd),
          info('Tujuan', r.s('rekening')),
          if (!r.b('selesai')) PillButton(label: 'Atur Rekening Tujuan', expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () async {
            final t = await mintaTeks(context, 'Rekening tujuan', hint: 'Contoh: BCA 0123-4567-89 a.n. Sri Wahyuni', ya: 'Simpan');
            if (t != null) store.rekeningRefund(r, t);
          }),
        ], radius: 24),
      _rincian(d, e, 'Nilai Booth', 'Status', Chipi.salah(l)),
      col([
        if (store.bisaDaftar(e)) PillButton(label: 'Daftar Ulang', expand: true, minHeight: 44, onTap: () => context.push('/daftar-event/${e.id}')),
        PillButton(label: 'Kembali ke Riwayat Daftar', expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () => context.go('/riwayat')),
      ], min: true),
    ];
  }

  Widget _rincian(Pendaftaran d, EventB e, String harga, String st, Widget chip) => Kartu([
        barisEvent(e, '${e.tanggal} • ${e.alamat}'),
        const Hairline(),
        info('Kode Pendaftaran', d.id, vs: AppText.mono),
        info('Nama Usaha', d.usaha),
        info('Booth & Paket', '${d.booth} • ${d.paketTeks}'),
        info(harga, rp(d.harga), vs: AppText.titleMd),
        row([teks(st, AppText.bodyMd, c: redup), Flexible(child: chip)], jb: true),
      ], radius: 24);
}

/// Setiap tahap berganti, layar kembali ke atas supaya kabar barunya terlihat.
class _KeAtas extends StatefulWidget {
  const _KeAtas(this.kunci, {required this.child});
  final String kunci;
  final Widget child;
  @override
  State<_KeAtas> createState() => _KeAtasState();
}

class _KeAtasState extends State<_KeAtas> {
  @override
  void didUpdateWidget(_KeAtas lama) {
    super.didUpdateWidget(lama);
    if (lama.kunci == widget.kunci) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.maybeOf(context)?.position.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Begitu panitia mengonfirmasi, layar yang sedang terbuka pindah ke tiketnya.
class _KeTiket extends StatefulWidget {
  const _KeTiket(this.d, {required this.child});
  final Pendaftaran d;
  final Widget child;
  @override
  State<_KeTiket> createState() => _KeTiketState();
}

class _KeTiketState extends State<_KeTiket> {
  void _cek() {
    if (!mounted || widget.d.tahap != Tahap.lunas || ModalRoute.of(context)?.isCurrent != true) return;
    context.go('/tiket/${widget.d.id}');
  }

  @override
  void initState() {
    super.initState();
    store.addListener(_cek);
  }

  @override
  void dispose() {
    store.removeListener(_cek);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Widget _alur(int n, {IconData? ikonAkhir, bool hijau = false, String akhir = 'Tiket Aktif', String judul = 'Alur Pendaftaran', String? kanan}) => Kartu([
      row([teks(judul, AppText.titleMd), teks(kanan ?? 'Tahap $n dari 4', AppText.labelSm, c: hijau ? AppColors.success : redup)], jb: true),
      Langkah(['Cek Daftar', 'Tagihan & Bayar', 'Cek Bayar', akhir], n, semuaTerang: false, akhirHijau: hijau, padding: const EdgeInsets.only(top: 4), jorok: 8, ikon: {for (var i = 1; i < n; i++) i: Symbols.check, 4: ?ikonAkhir}),
    ], radius: 24);

Widget _tombolBatal(BuildContext context, Pendaftaran d) => PillButton(label: 'Batalkan Pendaftaran', expand: true, minHeight: 44, variant: PillVariant.errorTonal, onTap: () => batalkanDaftar(context, d));

/// Konfirmasi pembatalan; kalimatnya mengikuti sudah bayar atau belum.
Future<void> batalkanDaftar(BuildContext context, Pendaftaran d) async {
  final lunas = d.sudahBayar;
  final r = GoRouter.of(context);
  await bukaDialog<void>(context, isi: (c, set) {
    if (d.tahap == Tahap.batal) {
      return [
        const Center(child: IkonBulat(Symbols.event_busy, bg: AppColors.errorContainer, fg: AppColors.error, icon2: 26, size: 48)),
        teks('Pendaftaran Dibatalkan', AppText.titleMd, a: TextAlign.center),
        teksTebal('Slot *Booth ${d.booth}* telah dilepas kembali agar dapat dipesan peserta lain.', AppText.bodyMd.c(redup), a: TextAlign.center),
        PillButton(label: 'Kembali ke Riwayat Daftar', expand: true, onTap: () {
          Navigator.pop(c);
          r.go('/riwayat');
        }),
      ];
    }
    return [
      row([const IkonBulat(Symbols.warning, bg: AppColors.errorContainer, fg: AppColors.error, icon2: 24), Expanded(child: teks('Batalkan Pendaftaran?', AppText.titleMd))], g: 12),
      lunas
          ? teksTebal('Karena kamu sudah membayar, *uang ${rp(d.harga)} hangus (tidak dapat dikembalikan)* dan slot *Booth ${d.booth}* akan dilepas kembali.', AppText.bodyMd.c(redup), tebal: AppColors.error)
          : teksTebal('Karena kamu belum membayar, jika pendaftaran dibatalkan maka slot *Booth ${d.booth}* akan otomatis dilepas kembali.', AppText.bodyMd.c(redup)),
      PillButton(label: 'Ya, Batalkan & Lepas Booth', expand: true, minHeight: 44, variant: PillVariant.error, onTap: () {
        store.batalkan(d);
        set(() {});
      }),
      PillButton(label: 'Kembali', expand: true, minHeight: 44, variant: PillVariant.neutral, onTap: () => Navigator.pop(c)),
    ];
  });
}

Future<void> unduhTiket(BuildContext context, Pendaftaran d, EventB e) async {
  final g = await gambarTiket(kode: d.tiket, judul: e.nama, baris: [d.usaha, 'Booth ${d.booth} • ${d.paketTeks}', e.tanggal, e.venue]);
  if (context.mounted) await unduh(context, 'Tiket_${d.id}.png', g, mimePng);
}

void bukaQr(BuildContext context, Pendaftaran d, EventB e) => bukaDialog<void>(context, isi: (c, _) => [
      row([Chipi.sukses('Tiket QR Aktif', icon: Symbols.qr_code_2), IkonBulat(Symbols.close, label: 'Tutup', onTap: () => Navigator.pop(c))], jb: true),
      col([teks(e.nama, AppText.titleMd, a: TextAlign.center), teks('Booth ${d.booth} • ${d.paketTeks} • ${e.tanggal}', AppText.bodyMd, c: redup, a: TextAlign.center)], g: 2, min: true),
      Center(child: Box(radius: 16, color: Colors.white, border: AppColors.outlineVariant, padding: const EdgeInsets.all(18), child: KodeQr(d.tiket, size: 210))),
      teks('${d.id} • BOOTH ${d.booth}', AppText.labelLg.mono, c: AppColors.primary, a: TextAlign.center),
      PillButton(label: 'Unduh Tiket QR', leading: Symbols.download, iconSize: 18, expand: true, minHeight: 44, onTap: () => unduhTiket(context, d, e)),
    ]);

/// Tahap bayar. Hitungan 30 menit dimulai saat halaman ini dibuka.
class Tagihan extends StatefulWidget {
  const Tagihan(this.d, this.e, {super.key});
  final Pendaftaran d;
  final EventB e;
  @override
  State<Tagihan> createState() => _TagihanState();
}

class _TagihanState extends State<Tagihan> {
  String _bukti = '';
  bool _sibuk = false, _salah = false;

  @override
  void initState() {
    super.initState();
    // Waktu 30 menit berjalan sejak tagihan dibuka.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) store.mulaiBayar(d);
    });
  }
  Pendaftaran get d => widget.d;
  EventB get e => widget.e;
  String get _inv => 'INV/EVENT/2026/${d.id.split('-').last}';

  Future<void> _bayar() async {
    if (_bukti.isEmpty) return setState(() => _salah = true);
    setState(() => _sibuk = true);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    try {
      await store.bayar(d, bukti: _bukti);
      if (mounted) showInfo(context, 'Bukti terkirim. Panitia akan mengecek pembayaranmu.');
    } on Galat catch (g) {
      if (!mounted) return;
      setState(() => _sibuk = false);
      showInfo(context, g.pesan);
    }
  }

  void _invoice() => bukaDialog<void>(context, padding: const EdgeInsets.all(16), isi: (c, _) {
        final p = e.paket.where((x) => x.nama == d.paket).firstOrNull;
        final ket = 'Sewa Booth ${d.zona.split(' — ').first}, ${d.paketTeks}${p == null ? '' : ', ${p.isi.join(', ')}'}';
        Widget sel(String t, {bool b = false, Color? w, TextAlign a = TextAlign.left}) => Padding(padding: const EdgeInsets.all(8), child: teks(t, b ? AppText.labelSm.semibold : AppText.labelSm, c: w, a: a));
        return [
          row([const Ic(Symbols.description, size: 20, color: AppColors.primary), Expanded(child: teks('Dokumen Invoice', AppText.titleMd)), IkonBulat(Symbols.close, icon2: 18, label: 'Tutup', onTap: () => Navigator.pop(c))]),
          Box(
            radius: 16,
            border: AppColors.outline,
            padding: const EdgeInsets.all(14),
            child: col([
              row([Expanded(child: col([teks('No: $_inv', AppText.labelSm.mono.semibold), teks('Hal: Invoice', AppText.labelSm, c: redup)], g: 0, min: true)), teks(tglTeks(store.sekarang), AppText.labelSm, c: redup)], top: true),
              const Hairline(),
              col([teks('Kepada:', AppText.labelSm, c: redup), teks('${d.usaha} (${d.jenis})', AppText.labelSm.semibold), teks('${e.nama} • ${e.tanggal}', AppText.labelSm, c: redup)], g: 0, min: true),
              Table(
                border: TableBorder.all(color: AppColors.outline),
                columnWidths: const {0: FlexColumnWidth(2.4), 1: FlexColumnWidth(4), 2: FlexColumnWidth(2.7)},
                children: [
                  TableRow(decoration: const BoxDecoration(color: AppColors.surfaceContainerLow), children: [sel('Item', b: true), sel('Deskripsi', b: true), sel('Total', b: true, a: TextAlign.right)]),
                  TableRow(children: [sel('BOOTH ${d.booth}', b: true), sel(ket), sel(rp(d.harga), b: true, a: TextAlign.right)]),
                  TableRow(decoration: const BoxDecoration(color: AppColors.surfaceContainerLow), children: [sel('TOTAL', b: true), sel(''), sel(rp(d.harga), b: true, w: AppColors.primary, a: TextAlign.right)]),
                ],
              ),
              teksTebal('*Pembayaran:* QRIS ${e.eo} (NMID: ID1026004819201)', AppText.labelSm.c(redup)),
            ], g: 10, min: true),
          ),
          PillButton(label: 'Simpan Invoice', leading: Symbols.download, iconSize: 18, expand: true, minHeight: 44, onTap: () {
            final f = Pdf('Invoice $_inv', sub: 'Tanggal ${tglTeks(store.sekarang)}')
              ..baris('Kepada', '${d.usaha} (${d.jenis})')
              ..baris('Event', e.nama)
              ..baris('Tanggal event', e.tanggal)
              ..baris('Booth', '${d.booth}, ${d.zona}')
              ..tabel(['Item', 'Deskripsi', 'Total'], [
                ['BOOTH ${d.booth}', ket, rp(d.harga)],
                ['TOTAL', '', rp(d.harga)],
              ], [.2, .55, .25])
              ..paragraf('Pembayaran melalui QRIS ${e.eo} (NMID: ID1026004819201).');
            unduh(context, 'Invoice_${d.id}.pdf', f.simpan(), mimePdf);
          }),
        ];
      });

  @override
  Widget build(BuildContext context) {
    final batas = d.batasBayar > 0 ? d.batasBayar : AppStore.ms + menitBayar * 60000;
    return col([
      if (d.alasanBayar.isNotEmpty) kotakAwas('Bukti bayar perlu diunggah ulang. Catatan panitia: ${d.alasanBayar}'),
      kartuStatus(
        Symbols.qr_code_2,
        'Tagihan Siap Dibayar',
        'Selesaikan Pembayaran Tagihan',
        'Pendaftaranmu sudah disetujui panitia. Bayar lewat QRIS dan kirim buktinya dalam *30 menit*. *Tiket Booth ${d.booth}* terbit setelah panitia mengecek pembayaranmu.',
        AppColors.primary,
        AppColors.primaryContainer,
        AppColors.primary,
        bawah: HitungMundur(
                batas: batas,
                habis: store.periksaWaktu,
                builder: (_, s) => Box(
                  radius: 14,
                  color: AppColors.warningContainer.withValues(alpha: .6),
                  border: AppColors.warning,
                  clip: true,
                  child: col([
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: row([const Ic(Symbols.timer, size: 18, color: AppColors.onWarningContainer), Expanded(child: teks('Batas Pembayaran', AppText.labelSm, c: AppColors.onWarningContainer)), teks(mmss(s), AppText.titleMd.mono, c: AppColors.onWarningContainer)], g: 6)),
                    Batang(s.inSeconds / (menitBayar * 60), tinggi: 6, warna: const Color(0xFFD97706)),
                  ], g: 0, min: true),
                ),
              ),
      ),
      _alur(2),
      Kartu([
        barisEvent(e, 'Booth ${d.booth} • ${d.paketTeks}'),
        const Hairline(),
        row([teks('Total Tagihan', AppText.labelLg), teks(rp(d.harga), AppText.headlineMd, c: AppColors.primary)], jb: true),
        Box(
          radius: 24,
          color: AppColors.surfaceContainerLow,
          border: AppColors.outlineVariant,
          padding: const EdgeInsets.all(12),
          child: col([
            row([const Box(width: 40, height: 40, radius: 16, color: AppColors.primaryContainer, alignment: Alignment.center, child: Ic(Symbols.description, size: 20, color: AppColors.primary)), Expanded(child: col([teks('Invoice Tagihan', AppText.labelLg), teks('$_inv • ${d.paket}', AppText.labelSm.mono, c: redup, max: 1)], g: 0, min: true))], g: 10),
            PillButton(label: 'Unduh Invoice', leading: Symbols.download, iconSize: 16, gap: 6, expand: true, minHeight: 44, textStyle: AppText.labelSm.semibold.c(AppColors.primary), variant: PillVariant.outline, onTap: _invoice),
          ], g: 10, min: true),
        ),
        col([
            Box(
              radius: 24,
              color: AppColors.surfaceContainerLow,
              border: AppColors.outlineVariant,
              padding: const EdgeInsets.all(16),
              child: col([
                row([const Ic(Symbols.qr_code_2, size: 20, color: AppColors.primary), Flexible(child: teks('QRIS • ${e.eo}', AppText.titleMd))], g: 6, tengah: true),
                Center(child: Chipi('Nominal Otomatis: ${rp(d.harga)}', icon: Symbols.lock, px: 20, py: 11)),
                teks('NMID: ID1026004819201', AppText.labelSm.mono, c: redup, a: TextAlign.center),
                Center(child: Box(radius: 24, color: Colors.white, border: AppColors.outlineVariant, padding: const EdgeInsets.all(20), child: KodeQr('BOOTHHUB-CONTOH|${d.id}|${d.harga}', size: 150))),
                teks('Nominal tagihan otomatis terkunci di kode QRIS. Scan melalui BCA mobile, Livin\' by Mandiri, GoPay, OVO, DANA, atau ShopeePay.', AppText.labelSm, c: redup, a: TextAlign.center),
                const Hairline(),
                row([const Ic(Symbols.lock, size: 15, color: AppColors.primary), Flexible(child: teks('Paket terkunci sesuai data pendaftaran', AppText.labelSm, c: redup))], g: 6, tengah: true),
              ], g: 10, min: true),
            ),
            Box(
              radius: 16,
              color: AppColors.warningContainer.withValues(alpha: .6),
              border: AppColors.warning,
              padding: const EdgeInsets.all(12),
              child: row([
                const Padding(padding: EdgeInsets.only(top: 2), child: Ic(Symbols.warning, size: 18, color: AppColors.onWarningContainer)),
                Expanded(
                  child: col([
                    teks('Bayar Sesuai Nominal', AppText.labelLg, c: AppColors.onWarningContainer),
                    teksTebal('Pastikan jumlah transfer tepat *${rp(d.harga)}*. Setelah bukti dikirim, panitia mengecek pembayaranmu, lalu tiket QR terbit.', AppText.bodyMd.c(AppColors.onWarningContainer)),
                    Hairline(color: AppColors.warning.withValues(alpha: .3)),
                    teksTebal('*Aturan uang hangus:* Dana yang sudah dibayarkan *hangus (tidak dapat dikembalikan)* jika kamu membatalkan pendaftaran atau melanggar ketentuan event.', AppText.bodyMd.c(AppColors.onWarningContainer)),
                  ], g: 4, min: true),
                ),
              ], top: true, g: 10),
            ),
            kolom(
              'Unggah Bukti Pembayaran',
              Tap(
                onTap: () async {
                  final f = await pilihFoto(context, judul: 'Unggah bukti pembayaran', contoh: Img.bukti);
                  if (f.isEmpty || !mounted) return;
                  setState(() {
                    _bukti = f;
                    _salah = false;
                  });
                },
                child: DashedBox(
                  radius: 24,
                  color: AppColors.outline,
                  fill: AppColors.surfaceContainerLow,
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: _bukti.isEmpty
                        ? col([const Ic(Symbols.upload_file, color: AppColors.primary), teks('Pilih foto bukti transfer QRIS', AppText.labelLg), teks('Format JPG atau PNG (maks. 5 MB)', AppText.labelSm, c: redup)], g: 6, center: true, min: true)
                        : col([RoundedImage(_bukti, height: 120, radius: 12), teks('Bukti terpilih. Ketuk untuk mengganti.', AppText.labelSm, c: AppColors.primary)], center: true, min: true),
                  ),
                ),
              ),
            ),
          ], g: 12, min: true),
      ], radius: 24),
      col([
        if (_salah) kotakSalah('Unggah bukti pembayaran dulu, lalu tekan Kirim Bukti Pembayaran.'),
        PillButton(label: _sibuk ? 'Mengirim bukti...' : 'Kirim Bukti Pembayaran', expand: true, minHeight: 44, onTap: _sibuk ? null : _bayar),
        _tombolBatal(context, d),
      ], min: true),
    ], g: 16, min: true);
  }
}

/// Deretan foto kecil dengan tombol tambah dan hapus.
class FotoFoto extends StatelessWidget {
  const FotoFoto(this.foto, {super.key, required this.ubah, this.maks = 3});
  final List<String> foto;
  final int maks;
  final ValueChanged<List<String>> ubah;
  @override
  Widget build(BuildContext context) => Wrap(spacing: 10, runSpacing: 10, children: [
        for (final f in foto)
          Stack(clipBehavior: Clip.none, children: [
            Tap(onTap: () => lihatGambar(context, f), child: RoundedImage(f, width: 72, height: 72, radius: 12)),
            Positioned(top: -8, right: -8, child: IkonBulat(Symbols.close, size: 26, icon2: 14, bg: AppColors.error, fg: AppColors.onError, label: 'Hapus foto', onTap: () => ubah([for (final x in foto) if (x != f) x]))),
          ]),
        if (foto.length < maks)
          Tap(
            onTap: () async {
              final f = await pilihFoto(context);
              if (f.isNotEmpty) ubah([...foto, f]);
            },
            child: const DashedBox(fill: AppColors.surfaceContainerLow, color: AppColors.outline, child: SizedBox(width: 72, height: 72, child: Center(child: Ic(Symbols.add_a_photo, size: 22, color: AppColors.primary)))),
          ),
      ]);
}

/// Event selesai: ringkasan dan formulir ulasan.
class Ulasan extends StatefulWidget {
  const Ulasan(this.d, this.e, {super.key});
  final Pendaftaran d;
  final EventB e;
  @override
  State<Ulasan> createState() => _UlasanState();
}

class _UlasanState extends State<Ulasan> {
  int _nilai = 4;
  final _t = TextEditingController();
  String _foto = '';
  bool _salah = false;
  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d, e = widget.e, selesai = d.tahap == Tahap.selesai;
    Widget k(String a, String b, {Color? w, IconData? i}) => Expanded(child: col([teks(a, AppText.labelSm, c: redup), row([if (i != null) Ic(i, size: 16, color: w), Flexible(child: teks(b, AppText.labelLg, c: w))], g: 4)], g: 0, min: true));
    return col([
      if (selesai) ...[
        kartuStatus(Symbols.task_alt, 'Event Selesai', 'Terima Kasih Telah Berpartisipasi!', 'Keikutsertaan Anda pada *${e.nama}* telah selesai. Cek ringkasan partisipasi dan kirim ulasan event Anda di bawah ini.', AppColors.success, AppColors.successContainer, AppColors.success),
        _alur(4, ikonAkhir: Symbols.check, hijau: true, akhir: 'Event Selesai', judul: 'Status Pendaftaran', kanan: 'Selesai (4/4)'),
      ],
      Kartu([
        barisEvent(e, 'Booth ${d.booth} • ${d.paketTeks} • ${e.tanggal}'),
        const Hairline(),
        row([k('Usaha Terdaftar', d.usaha), k('Kehadiran', d.hadir.isEmpty ? 'Belum tercatat' : (selesai ? 'Check-in Selesai' : 'Sudah Check-in'), w: d.hadir.isEmpty ? redup : AppColors.success, i: Symbols.verified)], g: 12, top: true),
        row([k('Pembayaran', 'Lunas • ${rp(d.harga)}'), k('Lokasi Booth', '${d.zona.split(' — ').first} • Booth ${d.booth}')], g: 12, top: true),
        const Hairline(),
        PillButton(label: 'Detail Event', leading: Symbols.info, iconSize: 16, gap: 6, expand: true, minHeight: 44, textStyle: AppText.labelSm, variant: PillVariant.tonal, onTap: () => context.push('/event/${e.id}')),
      ], radius: 24),
      if (d.sudahUlas)
        Reveal2(
          child: Box(
            radius: 24,
            color: AppColors.successContainer,
            border: AppColors.success,
            padding: const EdgeInsets.all(16),
            child: row([const Ic(Symbols.check_circle, color: AppColors.success), Expanded(child: col([teks('Ulasan Terkirim!', AppText.titleMd, c: AppColors.onSuccessContainer), teks('Terima kasih, rating dan ulasan Anda sudah masuk ke laporan evaluasi EO.', AppText.bodyMd, c: AppColors.onSuccessContainer)], g: 2, min: true))], top: true, g: 10),
          ),
        )
      else ...[
        row([Expanded(child: col([teks('Ulasan Event', AppText.titleMd), teks('Bagikan pengalaman berjualan Anda untuk membantu penyelenggara.', AppText.bodyMd, c: redup)], g: 0, min: true)), const Chipi('Opsional', bg: AppColors.surfaceContainer, fg: redup, border: AppColors.outlineVariant, px: 16, py: 9)]),
        Kartu([
          row([teks('Nilai Keseluruhan', AppText.titleMd), Chipi('$_nilai / 5 • ${const ['Buruk', 'Kurang', 'Cukup', 'Puas', 'Sangat Puas'][_nilai - 1]}', bg: AppColors.accentYellowContainer, fg: AppColors.onAccentYellowContainer, px: 18, py: 11)], jb: true),
          row([
            for (var i = 1; i <= 5; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  label: '$i bintang',
                  child: Tap(
                    onTap: () => setState(() => _nilai = i),
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: 140 + i * 50),
                      height: 48,
                      decoration: BoxDecoration(color: i <= _nilai ? AppColors.accentYellowContainer : AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(24), border: Border.all(color: i <= _nilai ? AppColors.accentYellow : AppColors.outlineVariant)),
                      child: Center(child: Ic(Symbols.star, size: 28, fill: i <= _nilai, color: i <= _nilai ? AppColors.accentYellow : AppColors.onSurface)),
                    ),
                  ),
                ),
              ),
          ]),
        ], radius: 24),
        Kartu([
          teks('Deskripsi Ulasan', AppText.titleMd),
          Isian(controller: _t, maxLines: 4, radius: 24, fill: AppColors.surfaceContainerLow, hint: 'Ceritakan pengalaman Anda selama mengikuti event ini...'),
          if (_foto.isNotEmpty) Align(alignment: Alignment.centerLeft, child: FotoFoto([_foto], maks: 1, ubah: (f) => setState(() => _foto = f.isEmpty ? '' : f.first))),
          if (_foto.isEmpty)
            Tap(
              onTap: () async {
                final f = await pilihFoto(context);
                if (f.isNotEmpty && mounted) setState(() => _foto = f);
              },
              child: DashedBox(radius: 24, color: AppColors.outline, fill: AppColors.surfaceContainerLow, padding: const EdgeInsets.symmetric(vertical: 12), child: row([const Ic(Symbols.add_a_photo, size: 20, color: AppColors.primary), teks('Upload Foto Event (Opsional)', AppText.labelSm, c: AppColors.primary)], tengah: true)),
            ),
        ], radius: 24),
        if (_salah) kotakSalah('Tuliskan deskripsi ulasan minimal 10 karakter sebelum mengirim.'),
      ],
      col([
        if (!d.sudahUlas)
          PillButton(label: 'Kirim Rating & Ulasan', leading: Symbols.send, expand: true, minHeight: 44, onTap: () {
            if (_t.text.trim().length < 10) return setState(() => _salah = true);
            store.kirimUlasan(d, _nilai, _t.text.trim(), _foto);
          }),
        PillButton(label: 'Kembali ke Riwayat Daftar', expand: true, minHeight: 44, variant: PillVariant.putih, onTap: () => context.go('/riwayat')),
      ], min: true),
    ], g: 16, min: true);
  }
}

/// Ulasan setelah check-in, sebelum event selesai.
class LayarUlasan extends StatelessWidget {
  const LayarUlasan(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) {
    final d = store.daftar(id);
    if (d == null || !d.lunas) return StatusDaftar(id);
    return MobilePage(fillHeight: false, topBar: kepalaStatus(context, 'Ulasan Event', () => balik(context, '/status/$id')), floating: const NavUmkm(2), child: Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 112), child: Ulasan(d, store.event(d.eventId)!)));
  }
}
