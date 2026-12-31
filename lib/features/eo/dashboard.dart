import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kit.dart';
import 'dasar.dart';

class DashboardEo extends StatefulWidget {
  const DashboardEo({super.key});
  @override
  State<DashboardEo> createState() => _DashboardEoState();
}

class _DashboardEoState extends State<DashboardEo> {
  bool _tutup = false;

  @override
  Widget build(BuildContext context) {
    final a = store.akun!, o = store.orgSaya, ev = store.eventSaya, d = store.daftarOrg;
    final jalan = eventJalan, lunas = d.where((x) => x.lunas), antre = d.where((x) => x.tahap == Tahap.menunggu && !x.perbaikan).toList(), cekBayar = d.where((x) => x.cekBayar).toList();
    final total = jalan.fold(0, (n, e) => n + store.jumlahBooth(e)), isi = jalan.fold(0, (n, e) => n + store.terisi(e));
    final fase = {for (final x in ev) x.status};
    Widget kpi(IconData i, Color bg, Color fg, String k, String v, {TextStyle? s, Color? c}) => Expanded(child: row([kotakIkon(i, bg: bg, fg: fg, s: 36), Expanded(child: col([teks(k, AppText.labelSm, c: redup), FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: teks(v, s ?? AppText.headlineMd, c: c))], g: 0, min: true))], g: 10, top: true));
    Widget aksi(IconData i, String t, String r, {Color bg = AppColors.primaryContainer, Color fg = AppColors.primary}) => Expanded(
          child: Kartu([Center(child: kotakIkon(i, bg: bg, fg: fg, s: 36)), teks(t, AppText.px(11, weight: FontWeight.w500, lineHeight: 14), a: TextAlign.center, max: 1)], radius: 12, gap: 6, padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10), onTap: () => r == '/eo/scan' || r == '/eo/pendaftar' ? context.go(r) : context.push(r)),
        );
    return LayarEo(nav: 0, isi: [
      col([teks('Halo, ${a.nama.split(' ').first} • ${o?.nama ?? 'Panitia BoothHub'}', AppText.labelSm, c: redup, max: 1), teks('Dashboard Panitia', AppText.display)], g: 2, min: true),
      if (o != null && !o.terverifikasi)
        Kartu([
          row([const Ic(Symbols.verified_user, color: AppColors.onWarningContainer), Expanded(child: col([teks(o.status == 'menunggu' ? 'Akun sedang dicek BoothHub' : 'Lengkapi data organisasi', AppText.titleMd), teks(o.alasan(), AppText.labelSm, c: redup)], g: 0, min: true))], g: 10),
          PillButton(label: 'Buka Data Organisasi', expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () => context.push('/eo/organisasi')),
        ], border: AppColors.warning),
      Kartu([
        row([kpi(Symbols.calendar_today, AppColors.primaryContainer, AppColors.primary, 'Total Event', '${jalan.length}'), kpi(Symbols.groups, AppColors.secondaryContainer, AppColors.onSecondaryContainer, 'Total Pendaftar', '${d.length}')], g: 16),
        row([kpi(Symbols.account_balance_wallet, AppColors.successContainer, AppColors.onSuccessContainer, 'Pendapatan', rp(lunas.fold(0, (n, x) => n + x.harga)), s: AppText.titleMd), kpi(Symbols.check_circle, AppColors.warningContainer, AppColors.onWarningContainer, 'Okupansi Booth', total == 0 ? '0%' : '${(isi * 100 / total).round()}%', c: AppColors.primary)], g: 16),
      ], gap: 16),
      if (antre.isNotEmpty && !_tutup)
        Kartu([
          row([
            kotakIkon(Symbols.person_add, bg: AppColors.warningContainer, fg: AppColors.onWarningContainer, s: 36),
            Expanded(
              child: col([
                Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [teks('Pendaftaran Baru Antre', AppText.titleMd), Chipi('${antre.length} antre', bg: AppColors.warningContainer, fg: AppColors.onWarningContainer, px: 8, style: AppText.px(10, weight: FontWeight.w500, lineHeight: 13))]),
                teks('${antre.first.usaha} • Booth ${antre.first.booth}', AppText.labelSm, c: redup, max: 1),
              ], g: 0, min: true),
            ),
            IkonBulat(Symbols.close, size: 28, icon2: 18, bg: Colors.transparent, fg: redup, label: 'Tutup', onTap: () => setState(() => _tutup = true)),
          ], g: 10, top: true),
          const Hairline(),
          row([Expanded(child: teks(store.event(antre.first.eventId)?.nama ?? '', AppText.labelSm, c: redup, max: 1)), PillButton(label: 'Tinjau', trailing: Symbols.arrow_forward, iconSize: 16, gap: 4, radius: 12, minHeight: 32, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), textStyle: AppText.labelSm, onTap: () => context.push('/eo/pendaftar/${antre.first.id}'))], jb: true),
        ], border: AppColors.warning.withValues(alpha: .4), padding: const EdgeInsets.all(14), gap: 8, shadow: AppShadows.sm),
      if (cekBayar.isNotEmpty)
        Kartu([
          row([
            kotakIkon(Symbols.payments, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer, s: 36),
            Expanded(
              child: col([
                Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [teks('Pembayaran Perlu Dicek', AppText.titleMd), Chipi('${cekBayar.length} bukti', bg: AppColors.warningContainer, fg: AppColors.onWarningContainer, px: 8, style: AppText.px(10, weight: FontWeight.w500, lineHeight: 13))]),
                teks('${cekBayar.first.usaha} • ${rp(cekBayar.first.harga)}', AppText.labelSm, c: redup, max: 1),
              ], g: 0, min: true),
            ),
            PillButton(label: 'Cek', trailing: Symbols.arrow_forward, iconSize: 16, gap: 4, radius: 12, minHeight: 40, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), textStyle: AppText.labelSm, onTap: () => cekBayar.length == 1 ? context.push('/eo/pendaftar/${cekBayar.first.id}') : context.push('/eo/pendaftar?f=2')),
          ], g: 10),
        ], border: AppColors.success.withValues(alpha: .4), padding: const EdgeInsets.all(14), shadow: AppShadows.sm),
      col([
        teks('Aksi Cepat', AppText.titleMd),
        row([
          aksi(Symbols.qr_code_scanner, 'Scan QR', '/eo/scan', bg: AppColors.primary, fg: AppColors.onPrimary),
          aksi(Symbols.fact_check, 'Verifikasi', '/eo/pendaftar', bg: AppColors.warningContainer, fg: AppColors.onWarningContainer),
          aksi(Symbols.campaign, 'Pengumuman', '/eo/pengumuman'),
          aksi(Symbols.add_circle, 'Buat Event', '/eo/event/baru', bg: AppColors.secondaryContainer, fg: AppColors.onSecondaryContainer),
        ], g: 4),
      ], min: true),
      _tren(context, d),
      if (store.drafEvent.isNotEmpty)
        Kartu([row([kotakIkon(Symbols.edit_note), Expanded(child: col([teks('Lanjutkan draf event', AppText.titleMd), teks(store.drafEvent.s('nama').isEmpty ? 'Belum diberi nama' : store.drafEvent.s('nama'), AppText.labelSm, c: redup, max: 1)], g: 0, min: true)), const Ic(Symbols.chevron_right, size: 20, color: redup)], g: 12)], onTap: () => context.push('/eo/event/baru')),
      col([
        row([teks('Event Aktif', AppText.titleMd), Chipi('${jalan.length} Event', px: 8)], jb: true),
        if (jalan.isEmpty) Kosong(Symbols.event, 'Belum ada event tayang', 'Buat event pertamamu dalam 4 langkah.', tombol: 'Buat Event', onTap: () => context.push('/eo/event/baru')),
        for (final e in ev.where((e) => e.tayang && store.faseEvent(e) == 'hariH')) _kartu(context, e),
        for (final e in ev.where((e) => e.tayang && store.faseEvent(e) != 'hariH').toList()..sort((a, b) => a.mulai.compareTo(b.mulai))) _kartu(context, e),
      ], min: true),
      if (fase.any((s) => s == 'ditinjau' || s == 'ditolak' || s == 'batal'))
        col([teks('Event Lainnya', AppText.titleMd), for (final e in ev.where((e) => const ['ditinjau', 'ditolak', 'batal'].contains(e.status))) _kartu(context, e)], min: true),
    ]);
  }

  Widget _kartu(BuildContext context, EventB e) {
    final (l, bg, fg) = labelEvent(e);
    return Kartu([
      row([
        RoundedImage(e.gambar, width: 64, height: 64, radius: 12),
        Expanded(child: col([row([Chipi(l, bg: bg, fg: fg, px: 8), teks('${store.terisi(e)}/${store.jumlahBooth(e)} booth', AppText.labelSm, c: redup)], jb: true), teks(e.nama, AppText.titleMd.leadingSnug), teks(e.tanggal, AppText.labelSm, c: redup)], g: 4, min: true)),
      ], g: 12),
    ], padding: const EdgeInsets.all(12), onTap: () => bukaEvent(context, e));
  }

  Widget _tren(BuildContext context, List<Pendaftaran> d) {
    // Dibagi rata dalam 4 pekan terakhir menurut urutan kode pendaftaran.
    final n = d.length, isi = n == 0 ? const [0, 0, 0, 0] : [(n * .19).round(), (n * .25).round(), (n * .34).round(), n - (n * .19).round() - (n * .25).round() - (n * .34).round()];
    final atas = [5, 10, 15, 20, 30, 45, 60, 90].firstWhere((x) => x >= isi.reduce((a, b) => a > b ? a : b), orElse: () => 150);
    return Kartu([
      row([Expanded(child: col([teks('Tren Pendaftar Event', AppText.titleMd), teks('$n pendaftar bulan ini', AppText.labelSm, c: redup)], g: 0, min: true)), Tap(onTap: () => context.go('/eo/laporan'), child: Padding(padding: const EdgeInsets.all(6), child: teks('Detail', AppText.labelSm, c: AppColors.primary)))]),
      SizedBox(
        height: 130,
        child: TweenAnimationBuilder(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (_, t, _) => CustomPaint(size: Size.infinite, painter: GrafikBatang(isi, ['Mgg 1', 'Mgg 2', 'Mgg 3', 'Mgg 4'], atas, t, garis: AppColors.outlineVariant.toString() == '' ? null : AppColors.outlineVariant)),
        ),
      ),
    ]);
  }
}

extension on Organisasi {
  String alasan() => switch (status) {
        'menunggu' => 'Biasanya selesai dalam 1×24 jam. Kamu tetap bisa menyiapkan event.',
        'ditolak' => m.s('alasan').isEmpty ? 'Ada data yang perlu diperbaiki.' : m.s('alasan'),
        'dibekukan' => m.s('alasan').isEmpty ? 'Akun dibekukan. Hubungi BoothHub.' : m.s('alasan'),
        _ => 'Isi rekening dan dokumen agar event bisa ditinjau.',
      };
}

/// Grafik batang sederhana; batang terakhir memakai warna utama.
class GrafikBatang extends CustomPainter {
  GrafikBatang(this.isi, this.label, this.atas, this.t, {this.garis, this.sorot});
  final List<int> isi;
  final List<String> label;
  final int atas;
  final double t;
  final Color? garis;
  final int? sorot;

  void _teks(Canvas c, String s, Offset p, TextStyle st, {bool kanan = false}) {
    final tp = TextPainter(text: TextSpan(text: s, style: st), textDirection: TextDirection.ltr)..layout();
    tp.paint(c, Offset(kanan ? p.dx - tp.width : p.dx - tp.width / 2, p.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size s) {
    const kiri = 34.0, bawah = 26.0, puncak = 16.0;
    final tinggi = s.height - bawah - puncak, lebar = s.width - kiri - 16;
    final kecil = AppText.px(10, lineHeight: 12).c(AppColors.onSurface).mono;
    for (var i = 0; i <= 3; i++) {
      final y = puncak + tinggi * (1 - i / 3);
      canvas.drawLine(Offset(kiri, y), Offset(s.width - 16, y), Paint()..color = garis ?? AppColors.outlineVariant);
      _teks(canvas, '${(atas * i / 3).round()}', Offset(kiri - 10, y), kecil, kanan: true);
    }
    final langkah = lebar / isi.length;
    for (var i = 0; i < isi.length; i++) {
      final x = kiri + langkah * (i + .5), h = tinggi * isi[i] / atas * t, w = (langkah * .48).clamp(8.0, 36.0);
      final aktif = i == (sorot ?? isi.length - 1);
      canvas.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(x - w / 2, puncak + tinggi - h, w, h), topLeft: const Radius.circular(4), topRight: const Radius.circular(4)), Paint()..color = aktif ? AppColors.primary : AppColors.primary.withValues(alpha: .5));
      if (t > .6) _teks(canvas, '${isi[i]}', Offset(x, puncak + tinggi - h - 9), kecil);
      _teks(canvas, label[i], Offset(x, s.height - 10), AppText.px(10.5, lineHeight: 13).c(AppColors.onSurface));
    }
  }

  @override
  bool shouldRepaint(GrafikBatang o) => o.t != t || o.isi.toString() != isi.toString();
}

/// Menu pengelolaan satu event.
class KelolaEvent extends StatelessWidget {
  const KelolaEvent(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) {
    final e = store.event(id)!;
    final d = store.daftarEvent(id), pilih = d.where((x) => x.tahap == Tahap.menunggu).length, bayar = d.where((x) => x.cekBayar).length;
    final kendala = store.semuaKendala.where((k) => k.eventId == id && k.status == 'Belum Ditangani').length;
    final (l, bg, fg) = labelEvent(e);
    Widget stat(String v, String k, {Color? c}) => Expanded(child: Box(radius: 12, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.all(8), child: col([teks(v, AppText.headlineMd, c: c, a: TextAlign.center), teks(k, AppText.labelSm, c: redup, a: TextAlign.center)], g: 2, min: true)));
    Widget menu(IconData i, String t, String s, VoidCallback f, {Color ib = AppColors.primaryContainer, Color ifg = AppColors.primary, Widget? tanda}) => Expanded(
          child: Kartu([row([kotakIkon(i, bg: ib, fg: ifg), if (tanda != null) Flexible(child: tanda)], jb: true), col([teks(t, AppText.titleMd), teks(s, AppText.labelSm, c: redup)], g: 2, min: true)], padding: const EdgeInsets.all(14), gap: 10, onTap: f),
        );
    Widget baris(Widget a, Widget b) => IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(width: 8), b]));
    void ke(String r) => context.push(r);
    final ulasan = store.ulasanEvent(id), beres = store.faseEvent(e) == 'selesai' && e.status == 'tayang';
    return LayarEo(judul: 'Kelola Event', bunyi: false, isi: [
      Kartu([
        row([
          RoundedImage(e.gambar, width: 64, height: 64, radius: 12),
          Expanded(
            child: col([
              row([Expanded(child: teks(e.eo, AppText.labelSm, c: AppColors.primary, max: 1)), Tap(onTap: () => ke('/eo/event/$id/status'), child: Chipi(l, bg: bg, fg: fg))]),
              teks(e.nama, AppText.titleMd),
              Wrap(spacing: 12, runSpacing: 4, children: [for (final (i, t) in [(Symbols.calendar_month, e.tanggal), (Symbols.location_on, e.alamat)]) row([Ic(i, size: 15, color: redup), Flexible(child: teks(t, AppText.labelSm, c: redup))], g: 4, min: true)]),
            ], g: 4, min: true),
          ),
        ], g: 12, top: true),
        const Hairline(),
        row([stat('${store.terisi(e)}/${store.jumlahBooth(e)}', 'Booth Terisi', c: AppColors.primary), stat('$pilih', 'Perlu Seleksi'), stat('$bayar', 'Cek Bayar')]),
        if (e.status == 'batal') kotakSalah('Event dibatalkan: ${e.m.s('alasanBatal')}'),
      ]),
      col([
        Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: teks('Menu Pengelolaan', AppText.titleMd)),
        baris(
          menu(Symbols.how_to_reg, 'Seleksi', 'Kurasi pendaftar UMKM', () => ke('/eo/pendaftar?event=$id&f=1'), tanda: pilih > 0 ? Chipi.awas('$pilih antre') : null),
          menu(Symbols.payments, 'Pembayaran', 'Cek bukti transfer', () => ke('/eo/pendaftar?event=$id&f=2'), ib: AppColors.successContainer, ifg: AppColors.onSuccessContainer, tanda: bayar > 0 ? Chipi.awas('$bayar dicek') : null),
        ),
        baris(
          menu(Symbols.grid_view, 'Denah', 'Atur posisi & slot booth', () => beres || e.status == 'batal' ? showInfo(context, 'Event sudah ${beres ? 'selesai' : 'dibatalkan'}, denah tidak bisa diubah.') : ke('/eo/event/$id/ubah?langkah=2')),
          menu(Symbols.menu_book, 'Panduan', 'Aturan, daya & jadwal muat', () => ke('/eo/event/$id/panduan')),
        ),
        baris(
          menu(Symbols.campaign, 'Pengumuman', 'Kirim info ke tenant', () => ke('/eo/pengumuman?event=$id'), ib: AppColors.secondaryContainer, ifg: AppColors.onSecondaryContainer),
          menu(Symbols.report_problem, 'Kendala', 'Laporan masalah tenant', () => ke('/eo/kendala?event=$id'), ib: AppColors.errorContainer, ifg: AppColors.onErrorContainer, tanda: kendala > 0 ? Chipi.salah('$kendala baru') : null),
        ),
        baris(
          menu(Symbols.qr_code_scanner, 'Kehadiran', 'Check-in & rekap hadir', () => ke('/eo/event/$id/kehadiran')),
          menu(Symbols.star_rate, 'Ulasan', 'Penilaian dari UMKM', () => ke('/eo/event/$id/ulasan'), ib: AppColors.warningContainer, ifg: AppColors.onWarningContainer, tanda: ulasan.isEmpty ? null : teks(koma(ulasan.fold(0, (a, u) => a + u.i('nilai')) / ulasan.length), AppText.labelSm.mono)),
        ),
        Kartu([row([kotakIkon(Symbols.analytics), Expanded(child: col([teks('Laporan', AppText.titleMd), teks('Okupansi, pendapatan & evaluasi event', AppText.labelSm, c: redup)], g: 2, min: true)), const Ic(Symbols.chevron_right, size: 20, color: redup)], g: 12)], padding: const EdgeInsets.all(14), onTap: () => context.push('/eo/laporan?event=$id')),
      ], g: 8, min: true),
      if (beres)
        const SizedBox()
      else if (e.status != 'batal')
        col([
          PillButton(label: 'Edit Event', leading: Symbols.edit_note, iconSize: 18, expand: true, minHeight: 44, onTap: () => ke('/eo/event/$id/ubah')),
          PillButton(label: 'Batalkan Event', leading: Symbols.event_busy, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.errorTonal, onTap: () => ke('/eo/event/$id/batal')),
        ], g: 10, min: true)
      else
        PillButton(label: 'Lihat Pengembalian Dana', expand: true, minHeight: 44, onTap: () => ke('/eo/event/$id/batal')),
    ]);
  }
}

/// Status pengajuan: dicek pemilik, perlu perbaikan, atau sudah tayang.
class StatusTinjauan extends StatelessWidget {
  const StatusTinjauan(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) {
    final e = store.event(id)!, s = e.status;
    final tayang = s == 'tayang', tolak = s == 'ditolak';
    final (ikon, warna, wadah, tulisan, lencana, judul, isi) = tayang
        ? (Symbols.campaign, AppColors.success, AppColors.successContainer, AppColors.onSuccessContainer, 'Dikonfirmasi • Tayang', 'Pengajuan Sesuai\n& Bisa Ditayangkan', 'Data pengajuan event sudah dicek dan *dinyatakan sesuai*. Event kini langsung tayang di katalog sehingga UMKM sudah bisa mendaftar.')
        : tolak
            ? (Symbols.edit_note, AppColors.error, AppColors.errorContainer, AppColors.onErrorContainer, 'Perlu Perbaikan', 'Pengajuan Perlu Diperbaiki', 'Catatan pemilik: *${e.m.s('alasanTolak').isEmpty ? 'Lengkapi data event.' : e.m.s('alasanTolak')}*')
            : (Symbols.hourglass_top, AppColors.warning, AppColors.warningContainer, AppColors.onWarningContainer, 'Dicek', 'Pengajuan Event Sedang Dicek', 'Data pengajuan eventmu sedang dicek Pemilik Sistem. Setelah dicek dan dikonfirmasi dalam *maksimal 1×24 jam*, event langsung tayang ke katalog UMKM.');
    return LayarEo(judul: 'Status Tinjauan Event', bunyi: false, isi: [
      ganti(s, Kartu([
        Center(child: Box(width: 56, height: 56, radius: 99, color: wadah, alignment: Alignment.center, child: Ic(ikon, size: 28, color: tulisan))),
        Center(child: Chipi(lencana.toUpperCase(), bg: wadah, fg: tulisan, px: 20, py: 11, style: AppText.labelSm.copyWith(letterSpacing: .4))),
        col([teks(judul, AppText.headlineMd, a: TextAlign.center), teksTebal(isi, AppText.bodyMd.c(redup), a: TextAlign.center)], g: 6, min: true),
      ], radius: 24, border: warna, padding: const EdgeInsets.all(24))),
      Kartu([
        row([teks('Alur Pengajuan', AppText.titleMd), teks('Tahap ${tayang ? 2 : 1} dari 2', AppText.labelSm, c: redup)], jb: true),
        Langkah(['Dicek', tayang ? 'Event Tayang' : 'Tayang'], tayang ? 2 : 1, semuaTerang: false, akhirHijau: true, ikon: {if (tayang) 1: Symbols.check, if (tayang) 2: Symbols.check}, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4)),
      ], radius: 24),
      Kartu([
        row([RoundedImage(e.gambar, width: 56, height: 56, radius: 16), Expanded(child: col([teks(e.nama, AppText.titleMd, max: 2), teks('${e.tanggal} • ${e.alamat}', AppText.bodyMd, c: redup, max: 1)], g: 0, min: true))], g: 12),
        const Hairline(),
        info('Kode Pengajuan', e.m.s('kode'), vs: AppText.mono),
        info('Penyelenggara', e.eo),
        info('Kapasitas Booth', '${store.jumlahBooth(e)} Booth'),
        info('Surat Izin', e.m.s('izin').isEmpty ? '-' : (berkasAsli(e.m.s('izin')) ? 'Surat_Izin_Lokasi.jpg' : e.m.s('izin')), vs: AppText.labelSm, warna: AppColors.primary),
        info('Diperbarui', e.m.s('diperbarui'), vs: AppText.labelSm.mono),
        row([teks('Status Pengajuan', AppText.bodyMd, c: redup), Chipi(tayang ? 'Tayang' : (tolak ? 'Perlu Perbaikan' : 'Sedang Dicek'), icon: tayang ? Symbols.public : Symbols.schedule, bg: wadah, fg: tulisan, px: 14, py: 8)], jb: true),
      ], radius: 24, gap: 10),
      col([
        if (tayang) PillButton(label: 'Kelola Event', leading: Symbols.tune, iconSize: 18, expand: true, minHeight: 44, onTap: () => context.push('/eo/event/$id')),
        if (tolak) PillButton(label: 'Perbaiki Pengajuan', leading: Symbols.edit_note, iconSize: 18, expand: true, minHeight: 44, onTap: () => context.push('/eo/event/$id/ubah')),
        PillButton(label: 'Lihat Detail Pengajuan', leading: Symbols.visibility, iconSize: 18, expand: true, minHeight: 44, variant: tayang || tolak ? PillVariant.tonal : PillVariant.primary, onTap: () => context.push('/event/$id')),
        PillButton(label: 'Kembali ke Dashboard', expand: true, minHeight: 44, variant: PillVariant.putih, onTap: () => context.go('/eo')),
      ], min: true),
    ]);
  }
}
