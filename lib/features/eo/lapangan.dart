import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../util/contact.dart';
import '../../widgets/kit.dart';
import '../umkm/riwayat.dart' show chipKendala, kategoriKendala;
import 'dasar.dart';

List<String> _hariEvent(EventB e) => [for (var i = 0; i <= e.akhir.difference(e.mulai).inDays; i++) 'Hari ${i + 1} — ${tglTeks(e.mulai.add(Duration(days: i)))}'];

/// Event yang paling mungkin sedang dijaga: yang berlangsung lebih dulu.
List<EventB> _eventJaga() => [...eventJalan.where((e) => store.faseEvent(e) == 'hariH'), ...eventJalan.where((e) => store.faseEvent(e) != 'hariH')];

AudioPlayer? _pemutar;

Future<void> _bunyi(String berkas) async {
  try {
    final p = _pemutar ??= AudioPlayer();
    await p.stop();
    await p.play(AssetSource(berkas));
  } catch (_) {
    // Tanpa suara pun hasil scan tetap tampil di layar.
  }
}

void _peringatan(BuildContext context, _Tolakan tolak) => showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup',
      barrierColor: Colors.black.withValues(alpha: .45),
      transitionDuration: const Duration(milliseconds: 220),
      transitionBuilder: (_, a, _, child) {
        final v = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(opacity: v, child: ScaleTransition(scale: Tween(begin: .92, end: 1.0).animate(v), child: child));
      },
      pageBuilder: (_, _, _) => _Peringatan(tolak),
    );

/// Peringatan tiket ditolak. Menutup sendiri, atau langsung saat diketuk.
class _Peringatan extends StatefulWidget {
  const _Peringatan(this.tolak);
  final _Tolakan tolak;
  @override
  State<_Peringatan> createState() => _PeringatanState();
}

class _PeringatanState extends State<_Peringatan> {
  static const _lama = Duration(milliseconds: 2800);
  late final Timer _waktu = Timer(_lama, _tutup);

  @override
  void initState() {
    super.initState();
    _waktu;
  }

  void _tutup() {
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.pop(context);
  }

  @override
  void dispose() {
    _waktu.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (latar, warna, ikon, judul) = widget.tolak.kuning
        ? (AppColors.warningContainer, AppColors.warning, Symbols.priority_high, widget.tolak.judul)
        : (AppColors.errorContainer, AppColors.error, Symbols.close, widget.tolak.judul);
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Material(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(28),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _tutup,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(color: latar, shape: BoxShape.circle),
                        child: Ic(ikon, size: 38, color: warna, weight: 600),
                      ),
                      const SizedBox(height: 16),
                      Text(judul, style: AppText.headlineMd, textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      Text(widget.tolak.pesan, style: AppText.bodyMd.copyWith(color: AppColors.onSurfaceVariant), textAlign: TextAlign.center),
                    ]),
                  ),
                  // Garis hitung mundur sampai peringatan tertutup.
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 1, end: 0),
                    duration: _lama,
                    builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 4, color: warna, backgroundColor: latar),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

typedef _Tolakan = ({String judul, String pesan, bool kuning});

String _bersih(String kode) => kode.trim().toUpperCase().replaceFirst('TKT-', '');

/// Menyaring isi yang jelas bukan tiket, sebelum dicek ke data.
/// Kode booth (mis. A3) hanya diterima kalau diketik manual.
_Tolakan? _cekBentuk(String kode, {required bool manual}) {
  final k = _bersih(kode);
  if (RegExp(r'^BTH-\d{4}-\d+$').hasMatch(k) || (manual && RegExp(r'^[A-Z]{1,3}-?\d{1,3}$').hasMatch(k))) return null;
  if (kode.contains('QRIS') || kode.startsWith('BOOTHHUB-CONTOH|')) return (judul: 'Ini QR Pembayaran', pesan: 'Yang dipindai QR pembayaran, bukan tiket booth. Minta peserta membuka Tiket QR.', kuning: false);
  return manual
      ? (judul: 'Kode Tidak Valid', pesan: 'Tulis kode tiket seperti BTH-2026-0165 atau nomor booth seperti A3.', kuning: false)
      : (judul: 'QR Tidak Valid', pesan: 'Ini bukan QR tiket BoothHub. Minta peserta membuka tiketnya di aplikasi.', kuning: false);
}

/// Menjelaskan kenapa check-in ditolak. [galat] adalah jawaban `checkIn`.
_Tolakan _jelaskan(String kode, String galat, EventB e) {
  if (galat.contains('sudah check-in')) return (judul: 'Sudah Check-in', pesan: galat, kuning: true);
  if (galat.startsWith('Tiket ini untuk event')) return (judul: 'Salah Event', pesan: galat, kuning: true);
  if (galat.startsWith('Check-in baru dibuka')) return (judul: 'Belum Waktunya', pesan: galat, kuning: true);
  // Galat lain (internet, sesi) bukan salah tiketnya.
  if (!galat.contains('tidak ditemukan atau belum lunas')) return (judul: 'Check-in Gagal', pesan: galat, kuning: true);

  final k = _bersih(kode);
  final cocok = store.semuaDaftar.where((x) => x.id == k || (x.eventId == e.id && x.booth == k)).toList();
  // Satu booth bisa punya riwayat lama; dahulukan pendaftaran yang masih berjalan.
  final d = cocok.where((x) => x.tahap == Tahap.tagihan || x.tahap == Tahap.menunggu).firstOrNull ?? cocok.firstOrNull;
  if (d == null || d.lunas) return (judul: 'Tiket Tidak Ditemukan', pesan: 'Tidak ada tiket dengan kode $k. Cek lagi kodenya.', kuning: false);
  return switch (d.tahap) {
    Tahap.tagihan when d.cekBayar => (judul: 'Pembayaran Belum Dicek', pesan: '${d.usaha} sudah kirim bukti bayar. Konfirmasi dulu pembayarannya.', kuning: true),
    Tahap.tagihan => (judul: 'Belum Dibayar', pesan: 'Tagihan ${d.usaha} belum lunas, jadi tiketnya belum berlaku.', kuning: true),
    Tahap.menunggu => (judul: 'Belum Disetujui', pesan: 'Pendaftaran ${d.usaha} masih menunggu diperiksa.', kuning: true),
    Tahap.ditolak => (judul: 'Tiket Tidak Berlaku', pesan: 'Pendaftaran ${d.usaha} ditolak.', kuning: false),
    Tahap.kedaluwarsa => (judul: 'Tiket Tidak Berlaku', pesan: 'Tagihan ${d.usaha} kedaluwarsa.', kuning: false),
    Tahap.eventBatal => (judul: 'Tiket Tidak Berlaku', pesan: 'Event untuk tiket ini dibatalkan.', kuning: false),
    _ => (judul: 'Tiket Tidak Berlaku', pesan: 'Pendaftaran ${d.usaha} sudah dibatalkan.', kuning: false),
  };
}

class ScanQr extends StatefulWidget {
  const ScanQr({super.key});
  @override
  State<ScanQr> createState() => _ScanQrState();
}

class _ScanQrState extends State<ScanQr> {
  final _kode = TextEditingController();
  MobileScannerController? _kamera;
  bool _izin = false;
  String? _ev;
  int? _hari;
  Pendaftaran? _hasil;
  String? _galat;
  String _cara = '';
  String _judul = '';
  bool _kuning = false;

  @override
  void dispose() {
    _kamera?.dispose().catchError((_) {});
    _kode.dispose();
    super.dispose();
  }

  Future<void> _proses(String kode, String cara) async {
    if (kode.trim().isEmpty) {
      return setState(() {
        _judul = 'Kode Kosong';
        _kuning = true;
        _hasil = null;
        _galat = 'Masukkan kode tiketnya dulu.';
      });
    }
    final e = store.event(_ev!)!;
    _tutup();
    var tolak = _cekBentuk(kode, manual: cara == 'Kode Manual');
    if (tolak == null) {
      final g = await store.checkIn(kode, e.id, hari: _hari);
      if (!mounted) return;
      if (g != null) tolak = _jelaskan(kode, g, e);
    }
    final k = _bersih(kode);
    _tampilkan(tolak, cara, store.daftarEvent(e.id).where((d) => d.lunas && (d.id == k || d.booth == k)).firstOrNull);
  }

  /// Memperbarui kartu hasil, membunyikan suara, dan memunculkan peringatan bila ditolak.
  void _tampilkan(_Tolakan? tolak, String cara, Pendaftaran? d) {
    setState(() {
      _judul = tolak?.judul ?? '';
      _kuning = tolak?.kuning ?? false;
      _galat = tolak?.pesan;
      _cara = cara;
      _hasil = d;
    });
    FocusScope.of(context).unfocus();
    unawaited(_bunyi(tolak == null ? 'sounds/qr_benar.mp3' : 'sounds/qr_salah.mp3'));
    if (tolak != null) _peringatan(context, tolak);
  }

  void _tutup() {
    final k = _kamera;
    if (k == null) return;
    setState(() => _kamera = null);
    WidgetsBinding.instance.addPostFrameCallback((_) => k.dispose().catchError((_) {}));
  }

  void _buka() => setState(() {
        _izin = false;
        _kamera = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
      });

  Future<void> _galeri() async {
    final c = MobileScannerController(autoStart: false);
    try {
      final f = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (f == null || !mounted) return;
      final h = await c.analyzeImage(f.path);
      final isi = h?.barcodes.firstOrNull?.rawValue;
      if (!mounted) return;
      isi == null ? _tampilkan((judul: 'QR Tidak Terbaca', pesan: 'Tidak ada QR yang terbaca di foto itu. Coba foto lain yang lebih jelas.', kuning: false), 'Galeri', null) : _proses(isi, 'Galeri');
    } catch (_) {
      if (mounted) _tampilkan((judul: 'Foto Tidak Terbaca', pesan: 'Foto tidak bisa dibaca di perangkat ini. Ketik kode tiketnya di bawah.', kuning: false), 'Galeri', null);
    } finally {
      c.dispose().catchError((_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = _eventJaga();
    if (l.isEmpty) return LayarEo(judul: 'Check-in Peserta', nav: 2, isi: [Kosong(Symbols.qr_code_scanner, 'Belum ada event tayang', 'Check-in tersedia setelah eventmu tayang.', tombol: 'Buat Event', onTap: () => context.push('/eo/event/baru'))]);
    if (!l.any((e) => e.id == _ev)) _ev = l.first.id;
    final e = l.firstWhere((x) => x.id == _ev), hari = _hariEvent(e), h = _hari ?? store.hariKe(e);
    final lunas = store.daftarEvent(e.id).where((d) => d.lunas).toList(), hadir = lunas.where((d) => d.hadir['$h'] != null).length;
    final belum = lunas.where((d) => d.hadir['$h'] == null).firstOrNull, sudah = lunas.where((d) => d.hadir['$h'] != null).firstOrNull;
    const terang = Color(0xFFF7F8FF), gelap = Color(0xFF1A1936), lav = Color(0xFF9C9AF4), mist = Color(0xFFE9EAFF);
    return LayarEo(judul: 'Check-in Peserta', nav: 2, atas: 24, gap: 24, isi: [
      judulBesar('Check-in Peserta (QR)'),
      Box(
        radius: 24,
        color: gelap,
        padding: const EdgeInsets.all(20),
        shadow: AppShadows.sm,
        child: col([
          AspectRatio(
            aspectRatio: 4 / 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ColoredBox(
                color: const Color(0xFF1F1E3C),
                child: Stack(fit: StackFit.expand, alignment: Alignment.center, children: [
                  if (_kamera != null)
                    MobileScanner(
                      controller: _kamera,
                      onDetect: (b) {
                        final v = b.barcodes.firstOrNull?.rawValue;
                        if (v != null && _kamera != null) _proses(v, 'Pindai QR');
                      },
                      errorBuilder: (_, _) => Center(child: Padding(padding: const EdgeInsets.all(16), child: teks('Kamera tidak tersedia. Pakai foto dari galeri atau ketik kode tiket.', AppText.labelSm, c: terang, a: TextAlign.center))),
                    ),
                  Center(
                    child: Tap(
                      onTap: () => _kamera == null ? setState(() => _izin = true) : _tutup(),
                      child: SizedBox(
                        width: 224,
                        height: 176,
                        child: CustomPaint(
                          painter: const _Bingkai(lav),
                          child: _kamera != null ? null : Center(child: col([const Ic(Symbols.qr_code_2, size: 44, color: lav), teks('Ketuk untuk scan QR', AppText.labelSm, c: terang)], center: true, min: true)),
                        ),
                      ),
                    ),
                  ),
                  if (_izin)
                    Positioned.fill(
                      child: Reveal2(
                        child: ColoredBox(
                          color: gelap.withValues(alpha: .96),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: 290,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: col([
                                  Center(child: Box(width: 40, height: 40, radius: 99, color: lav.withValues(alpha: .2), alignment: Alignment.center, child: const Ic(Symbols.photo_camera, color: lav))),
                                  teks('Izinkan Akses Kamera', AppText.titleMd, c: terang, a: TextAlign.center),
                                  teks('BoothHub EO memerlukan izin kamera untuk memindai QR Code peserta.', AppText.labelSm, c: mist, a: TextAlign.center),
                                  row([
                                    Expanded(child: Tap(onTap: () => setState(() => _izin = false), child: Box(height: 44, radius: 99, border: mist.withValues(alpha: .4), alignment: Alignment.center, child: teks('Nanti', AppText.labelSm, c: terang)))),
                                    Expanded(child: PillButton(label: 'Izinkan', expand: true, minHeight: 44, textStyle: AppText.labelSm, onTap: _buka)),
                                  ]),
                                ], g: 10, min: true),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ),
          teks(_kamera == null ? 'Ketuk area scan untuk mengizinkan kamera dan memindai QR Code peserta, atau unggah gambar dari galeri.' : 'Arahkan kamera ke QR tiket peserta. Ketuk bingkai untuk menutup kamera.', AppText.labelSm, c: mist, a: TextAlign.center),
          PillButton(label: 'Upload QR dari Galeri', leading: Symbols.upload_file, iconSize: 18, gap: 6, expand: true, minHeight: 46, textStyle: AppText.labelSm, variant: PillVariant.outline, onTap: _galeri),
        ], g: 16, min: true),
      ),
      Kartu([
        row([teks('Catat kehadiran untuk hari', AppText.labelSm), Chipi('$hadir/${lunas.length} hadir')], jb: true),
        if (l.length > 1)
          DesignSelect(options: [for (final x in l) x.nama], value: l.indexOf(e), fill: AppColors.surfaceContainerLow, radius: 16, minHeight: 46, onChanged: (v) => setState(() {
                _ev = l[v].id;
                _hari = null;
                _hasil = null;
                _galat = null;
              })),
        DesignSelect(options: hari, value: h - 1, fill: AppColors.surfaceContainerLow, radius: 16, minHeight: 46, onChanged: (v) => setState(() => _hari = v + 1)),
      ], radius: 24, gap: 8, shadow: AppShadows.sm),
      Kartu([
        col([
          teks('Atau masukkan kode tiket UMKM', AppText.labelSm),
          row([
            Expanded(child: Isian(controller: _kode, hint: belum?.id ?? 'BTH-2026-0165', radius: 16, fill: AppColors.surfaceContainerLow, style: AppText.mono)),
            PillButton(label: 'Cek Kode', minHeight: 46, textStyle: AppText.labelSm, onTap: () => _proses(_kode.text, 'Kode Manual')),
          ]),
          if (belum != null || sudah != null)
            Wrap(spacing: 4, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
              teks('Contoh:', AppText.labelSm, c: redup),
              for (final (d, t) in [(belum, '(belum check-in)'), (sudah, '(sudah hadir)')])
                if (d != null) Tap(onTap: () => setState(() => _kode.text = d.id), child: Text.rich(TextSpan(children: [TextSpan(text: d.id, style: AppText.labelSm.mono.c(AppColors.primary)), TextSpan(text: ' $t', style: AppText.labelSm.c(redup))]))),
            ]),
        ], min: true),
        if (_galat != null || _hasil != null) ganti('$_galat${_hasil?.id}$h', _kartuHasil(e, h)),
      ], radius: 24, shadow: AppShadows.sm),
      Kartu([
        row([
          kotakIkon(Symbols.fact_check, r: 99),
          Expanded(child: col([teks('Rekap Kehadiran Peserta', AppText.labelLg), teks('Hari $h: $hadir hadir • ${lunas.length - hadir} belum datang • Catat manual', AppText.labelSm, c: redup)], g: 0, min: true)),
          const Ic(Symbols.chevron_right, size: 20, color: redup),
        ], g: 12),
      ], radius: 24, shadow: AppShadows.sm, onTap: () => context.push('/eo/event/${e.id}/kehadiran')),
    ]);
  }

  Widget _kartuHasil(EventB e, int h) {
    final d = _hasil, ok = _galat == null;
    final (bg, fg, ikon) = ok ? (AppColors.successContainer, AppColors.onSuccessContainer, Symbols.check_circle) : (_kuning ? (AppColors.warningContainer, AppColors.onWarningContainer, Symbols.info) : (AppColors.errorContainer, AppColors.onErrorContainer, Symbols.error));
    Widget k(String a, String b, {bool m = false}) => Expanded(child: col([teks(a, AppText.labelSm, c: fg.withValues(alpha: .75)), teks(b, m ? AppText.labelSm.mono.semibold : AppText.labelSm.semibold, c: fg)], g: 0, min: true));
    return Box(
      radius: 16,
      color: bg,
      padding: const EdgeInsets.all(14),
      child: col([
        row([Ic(ikon, size: 22, color: fg), Expanded(child: col([teks(ok ? 'Peserta Hadir — ${d?.usaha}' : _judul, AppText.labelLg, c: fg), teks(ok ? '$_cara • Check-in Hari $h (${tglTeks(e.mulai.add(Duration(days: h - 1)))}) pukul ${d?.hadir['$h'] ?? '-'} WIB.' : _galat!, AppText.labelSm, c: fg)], g: 2, min: true))], g: 10, top: true),
        if (d != null) ...[
          Hairline(color: fg.withValues(alpha: .15)),
          row([k('Event Terdeteksi', e.nama)]),
          row([k('UMKM / Usaha', d.usaha), k('Kode Tiket', d.id, m: true)], g: 12, top: true),
          row([k('Nomor Booth', 'Booth ${d.booth}'), k('Paket Daya', d.paketTeks)], g: 12, top: true),
        ],
      ], min: true),
    );
  }
}

class _Bingkai extends CustomPainter {
  const _Bingkai(this.warna);
  final Color warna;
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    const n = 27.0, r = 10.0;
    for (final (x, y) in [(0, 0), (1, 0), (0, 1), (1, 1)]) {
      c.save();
      c.translate(x * s.width, y * s.height);
      c.scale(x == 0 ? 1 : -1, y == 0 ? 1 : -1);
      c.drawPath(Path()..moveTo(2, n)..lineTo(2, r)..quadraticBezierTo(2, 2, r, 2)..lineTo(n, 2), p);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Bingkai o) => false;
}

/// Rekap hadir per hari, lengkap dengan pencatatan manual.
class Kehadiran extends StatefulWidget {
  const Kehadiran(this.id, {super.key});
  final String id;
  @override
  State<Kehadiran> createState() => _KehadiranState();
}

class _KehadiranState extends State<Kehadiran> {
  int? _hari;
  int _f = 0;
  @override
  Widget build(BuildContext context) {
    final e = store.event(widget.id)!, h = _hari ?? store.hariKe(e);
    final l = store.daftarEvent(e.id).where((d) => d.lunas).toList()..sort((a, b) => a.booth.compareTo(b.booth));
    final hadir = l.where((d) => d.hadir['$h'] != null).toList(), belum = l.where((d) => d.hadir['$h'] == null).toList();
    Widget kpi(String a, int n, String b, Color c) => Expanded(
          child: Box(radius: 12, color: AppColors.surfaceContainerLowest, border: c, borderWidth: 1.4, child: col([Padding(padding: const EdgeInsets.fromLTRB(12, 10, 8, 12), child: col([teks(a, AppText.labelSm, c: c), teks('$n', AppText.headlineLg), teks(b, AppText.labelSm, c: redup, max: 1)], g: 6, min: true))], g: 0, min: true)),
        );
    Widget baris(Pendaftaran d, Widget k, [String x = '']) => Kartu([row([Expanded(child: col([teks(d.usaha, AppText.labelLg), teks('Booth ${d.booth} • ${d.id}$x', AppText.labelSm, c: redup)], g: 0, min: true)), k], g: 12)], radius: 12);
    return LayarEo(judul: 'Rekap Kehadiran', kembali: '/eo/scan', nav: 2, atas: 24, gap: 24, isi: [
      judulBesar('Rekap Kehadiran', '${e.nama} • ${l.length} tenant terkonfirmasi'),
      Kartu([
        row([teks('Pilih hari acara', AppText.labelSm), Chipi('Hari $h')], jb: true),
        DesignSelect(options: _hariEvent(e), value: h - 1, onChanged: (v) => setState(() => _hari = v + 1)),
      ], gap: 8),
      row([kpi('HADIR', hadir.length, 'Sudah tiba', AppColors.success), kpi('BELUM', belum.length, 'Menunggu', AppColors.warning), kpi('TOTAL', l.length, 'Semua tenant', AppColors.primary)]),
      barisSaring(const ['Semua', 'Belum Hadir', 'Sudah Hadir'], _f, (i) => setState(() => _f = i), pad: 0, bg: AppColors.surfaceContainerLowest),
      if (l.isEmpty) const Kosong(Symbols.groups, 'Belum ada tenant lunas', 'Tenant muncul di sini setelah membayar.'),
      if (_f != 2 && belum.isNotEmpty)
        col([
          teks('Belum Datang', AppText.titleMd),
          for (final d in belum)
            baris(d, PillButton(label: 'Catat Hadir', minHeight: 44, variant: PillVariant.tonal, textStyle: AppText.labelSm, onTap: () async {
              final g = await store.checkIn(d.id, e.id, hari: h);
              if (context.mounted) showInfo(context, g ?? '${d.usaha} tercatat hadir.');
            })),
        ], g: 10, min: true),
      if (_f != 1 && hadir.isNotEmpty)
        col([
          teks('Sudah Hadir', AppText.titleMd),
          for (final d in hadir)
            baris(d, Tap(
              onTap: () async {
                if (await tanya(context, 'Batalkan catatan hadir?', '${d.usaha} akan kembali ke daftar belum datang.', ya: 'Ya, batalkan')) store.batalHadir(d, h);
              },
              child: Chipi('Hadir', icon: Symbols.check_circle, iconSize: 16, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer, px: 20, py: 12),
            ), ' • ${d.hadir['$h']} WIB'),
        ], g: 10, min: true),
    ]);
  }
}

/// Tim korlap untuk pilihan, dengan nomor WhatsApp-nya.
List<Json> get _tim => store.korlap;

class KendalaEo extends StatefulWidget {
  const KendalaEo({super.key, this.eventId});
  final String? eventId;
  @override
  State<KendalaEo> createState() => _KendalaEoState();
}

class _KendalaEoState extends State<KendalaEo> {
  final _cari = TextEditingController();
  String _st = 'Semua', _kat = 'Semua';
  late String _ev = widget.eventId ?? '';
  String _booth = '';
  String? _ubah;
  int _sPilih = 0;
  final _cat = TextEditingController();
  @override
  void dispose() {
    _cari.dispose();
    _cat.dispose();
    super.dispose();
  }

  int get _nFilter => [_st != 'Semua', _kat != 'Semua', _ev.isNotEmpty, _booth.isNotEmpty].where((x) => x).length;
  void _reset() {
    _st = _kat = 'Semua';
    _ev = _booth = '';
  }

  void _saring() => bukaLembar<void>(context, judul: 'Filter Laporan Kendala', ikon: Symbols.tune, isi: (c, set) {
        final ids = {for (final k in store.kendalaOrg) k.eventId}.toList(), booth = {for (final k in store.kendalaOrg) k.booth}.toList()..sort();
        void u(VoidCallback f) {
          setState(f);
          set(() {});
        }

        Widget chips(List<String> l, String a, ValueChanged<String> f) => Wrap(spacing: 6, runSpacing: 6, children: [for (final x in l) Saring(x, x == a, () => u(() => f(x)))]);
        return [
          kolom('Status penanganan', chips(const ['Semua', 'Belum Ditangani', 'Sedang Ditangani', 'Selesai'], _st, (v) => _st = v)),
          kolom('Kategori kendala', chips(['Semua', ...kategoriKendala], _kat, (v) => _kat = v)),
          row([
            Expanded(child: kolom('Event', DesignSelect(options: ['Semua Event', for (final i in ids) store.event(i)?.nama ?? i], value: ids.indexOf(_ev) + 1, style: AppText.labelSm, onChanged: (v) => u(() => _ev = v == 0 ? '' : ids[v - 1])))),
            Expanded(child: kolom('Nomor Booth', DesignSelect(options: ['Semua Booth', for (final b in booth) 'Booth $b'], value: booth.indexOf(_booth) + 1, style: AppText.labelSm, onChanged: (v) => u(() => _booth = v == 0 ? '' : booth[v - 1])))),
          ]),
          row([
            Expanded(child: PillButton(label: 'Reset', expand: true, minHeight: 44, variant: PillVariant.neutral, onTap: () => u(_reset))),
            Expanded(child: PillButton(label: 'Terapkan', expand: true, minHeight: 44, onTap: () => Navigator.pop(c))),
          ]),
        ];
      });

  @override
  Widget build(BuildContext context) {
    final q = _cari.text.toLowerCase();
    const urut = ['Belum Ditangani', 'Sedang Ditangani', 'Selesai'];
    final l = [
      for (final k in store.kendalaOrg)
        if ((_st == 'Semua' || k.status == _st) && (_kat == 'Semua' || k.kategori.contains(_kat)) && (_ev.isEmpty || k.eventId == _ev) && (_booth.isEmpty || k.booth == _booth) && 'booth ${k.booth} ${k.usaha} ${k.isi}'.toLowerCase().contains(q)) k,
    ]..sort((a, b) => urut.indexOf(a.status) - urut.indexOf(b.status));
    return LayarEo(nav: 3, isi: [
      judulBesar('Kendala Lapangan', 'Laporan kendala tenant UMKM yang masuk ke panitia penyelenggara event.', AppText.labelSm),
      col([
        row([
          Expanded(child: Isian(controller: _cari, hint: 'Cari booth, tenant, atau kendala...', radius: 24, awalan: const Ic(Symbols.search, size: 20, color: redup), onChanged: (_) => setState(() {}), akhiran: q.isEmpty ? null : IkonBulat(Symbols.close, size: 28, icon2: 16, bg: Colors.transparent, fg: redup, label: 'Hapus pencarian', onTap: () => setState(_cari.clear)))),
          Tap(onTap: _saring, child: Box(height: 46, radius: 99, color: AppColors.surfaceContainerLowest, border: AppColors.outlineVariant, padding: const EdgeInsets.symmetric(horizontal: 20), alignment: null, child: row([const Ic(Symbols.tune, size: 20, color: AppColors.primary), if (_nFilter > 0) Box(width: 20, height: 20, radius: 9, color: AppColors.primary, alignment: Alignment.center, child: teks('$_nFilter', AppText.px(11, lineHeight: 14), c: AppColors.onPrimary))], g: 4, min: true))),
        ]),
        if (_nFilter > 0)
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (t, f) in [if (_st != 'Semua') (_st, () => _st = 'Semua'), if (_kat != 'Semua') (_kat, () => _kat = 'Semua'), if (_ev.isNotEmpty) (store.event(_ev)?.nama ?? _ev, () => _ev = ''), if (_booth.isNotEmpty) ('Booth $_booth', () => _booth = '')])
              Tap(onTap: () => setState(f), child: Box(radius: 99, color: AppColors.primaryContainer, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: row([Flexible(child: teks(t, AppText.labelSm, c: AppColors.onPrimaryContainer, max: 1)), const Ic(Symbols.close, size: 14, color: AppColors.onPrimaryContainer)], g: 4, min: true))),
          ]),
      ], min: true),
      row([
        Expanded(child: col([teks('Menampilkan ${l.length} laporan kendala', AppText.labelSm, c: redup), teks('Urutan: Paling lama menunggu', AppText.labelSm, c: AppColors.primary)], g: 0, min: true)),
        if (_nFilter > 0) Saring('Reset', false, () => setState(_reset)),
      ]),
      if (l.isEmpty) const Kosong(Symbols.inbox, 'Tidak ada laporan yang cocok', 'Ubah kata kunci pencarian atau filter untuk melihat laporan lainnya.'),
      for (final k in l) _kartu(k),
    ]);
  }

  Widget _kartu(Kendala k) {
    final belum = k.status == 'Belum Ditangani';
    final wa = _tim.where((x) => x.s('nama') == k.korlap).firstOrNull?.s('hp') ?? '';
    Widget kecil(String t, PillVariant v, VoidCallback f, {IconData? i}) => PillButton(label: t, leading: i, iconSize: 16, gap: 4, minHeight: 44, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), textStyle: AppText.labelSm, variant: v, onTap: f);
    return Kartu([
      Tap(
        onTap: () => context.push('/eo/kendala/${k.id}'),
        child: col([
          row([
            Box(radius: 8, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3), child: teks('Booth ${k.booth}', AppText.mono, c: AppColors.primary)),
            Expanded(child: teks(k.usaha, AppText.titleMd, max: 1)),
            chipKendala(k.status),
          ]),
          teks('${k.lama} • ${k.waktu}', AppText.labelSm, c: belum ? AppColors.error : AppColors.onSurface),
          Wrap(spacing: 6, runSpacing: 6, children: [for (final x in k.kategori) Chipi(x)]),
          teks(k.isi, AppText.bodyMd.copyWith(height: 23 / 16), max: 3),
        ], min: true),
      ),
      if (k.foto.isNotEmpty) Align(alignment: Alignment.centerLeft, child: Tap(onTap: () => lihatGambar(context, k.foto.first, judul: 'Foto Kondisi Kendala'), child: Chipi('Lihat foto (${k.foto.length})', icon: Symbols.photo_library, iconSize: 16, bg: AppColors.surfaceContainerLow, fg: AppColors.primary, border: AppColors.outlineVariant, px: 18, py: 9))),
      const Hairline(),
      teks(k.korlap.isEmpty ? 'Belum ditugaskan ke Korlap' : 'Korlap: ${k.korlap}${wa.isEmpty ? '' : ' • $wa'}', AppText.labelSm),
      Align(
        alignment: Alignment.centerRight,
        child: Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.end, children: [
          kecil(k.korlap.isEmpty ? 'Tugaskan Korlap' : 'Ganti Korlap', PillVariant.primary, () => tugaskan(context, k)),
          if (wa.isNotEmpty) kecil('Hubungi WA', PillVariant.successTonal, () => openWhatsApp(context, wa, text: pesanKorlap(k, '')), i: Symbols.chat),
          kecil('Update', PillVariant.neutral, () => setState(() {
                _ubah = _ubah == k.id ? null : k.id;
                _sPilih = const ['Belum Ditangani', 'Sedang Ditangani', 'Selesai'].indexOf(k.status);
                _cat.text = k.catatan;
              })),
        ]),
      ),
      Buka(
        _ubah == k.id,
        kotakLembut([
          kolom('Status penanganan', DesignSelect(options: const ['Belum Ditangani', 'Sedang Ditangani', 'Selesai'], value: _sPilih, onChanged: (v) => setState(() => _sPilih = v))),
          kolom('Catatan untuk UMKM', Isian(controller: _ubah == k.id ? _cat : null, maxLines: 2, hint: 'Contoh: Keran sudah diganti.')),
          PillButton(label: 'Simpan', expand: true, minHeight: 44, onTap: () {
            store.ubahKendala(k, status: const ['Belum Ditangani', 'Sedang Ditangani', 'Selesai'][_sPilih], catatan: _cat.text.trim());
            setState(() => _ubah = null);
            showInfo(context, 'Status diperbarui. UMKM sudah diberi tahu.');
          }),
        ]),
      ),
    ], radius: 12, gap: 10, padding: const EdgeInsets.all(14), border: belum ? AppColors.primary : AppColors.outlineVariant, borderWidth: belum ? 2 : 1);
  }
}

String pesanKorlap(Kendala k, String catatan) => 'Halo, mohon tangani kendala Booth ${k.booth} (${k.usaha}).\nKategori: ${k.kategori.join(', ')}\n${k.isi}${catatan.isEmpty ? '' : '\nCatatan: $catatan'}';

/// Lembar pilih korlap. Korlap hanya data (nama & WhatsApp), tanpa akun.
Future<void> tugaskan(BuildContext context, Kendala k) {
  final tim = _tim;
  if (tim.isEmpty) {
    return bukaDialog<void>(context, isi: (c, _) => [
          Kosong(Symbols.groups, 'Belum ada Korlap', 'Tambahkan nama dan WhatsApp korlap di Organisasi & Anggota.', tombol: 'Tambah Korlap', onTap: () {
            Navigator.pop(c);
            context.push('/eo/organisasi');
          }),
        ]);
  }
  var i = tim.indexWhere((x) => x.s('nama') == k.korlap).clamp(0, 99);
  final cat = TextEditingController(text: k.catatan);
  return bukaLembar<void>(context, judul: 'Tugaskan ke Korlap', ikon: Symbols.person_pin_circle, isi: (c, set) {
    void simpan() {
      store.ubahKendala(k, korlap: tim[i].s('nama'), catatan: cat.text.trim());
      Navigator.pop(c);
    }

    return [
      teks('Booth ${k.booth} • ${k.usaha}', AppText.labelSm, c: redup),
      kolom('Pilih Korlap', DesignSelect(options: [for (final x in tim) '${x.s('nama')} (Korlap)'], value: i, onChanged: (v) => set(() => i = v))),
      info('Nomor WhatsApp Korlap', tim[i].s('hp'), ks: AppText.labelSm.c(redup), vs: AppText.mono, warna: AppColors.onSuccessContainer),
      kolom('Instruksi singkat untuk Korlap (opsional)', Isian(controller: cat, maxLines: 2, hint: 'Contoh: Cek keran air booth ${k.booth} dan bawa cadangan.')),
      PillButton(label: 'Simpan & Hubungi WhatsApp', leading: Symbols.chat, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.success, onTap: () {
        simpan();
        openWhatsApp(context, tim[i].s('hp'), text: pesanKorlap(k, cat.text.trim()));
      }),
      row([
        Expanded(child: PillButton(label: 'Batal', expand: true, minHeight: 44, variant: PillVariant.neutral, onTap: () => Navigator.pop(c))),
        Expanded(child: PillButton(label: 'Simpan Tugas', expand: true, minHeight: 44, onTap: simpan)),
      ]),
    ];
  });
}

class DetailKendala extends StatefulWidget {
  const DetailKendala(this.id, {super.key});
  final String id;
  @override
  State<DetailKendala> createState() => _DetailKendalaState();
}

class _DetailKendalaState extends State<DetailKendala> {
  Kendala? get k => store.kendala(widget.id);
  late int _i = _tim.indexWhere((x) => x.s('nama') == k?.korlap).clamp(0, 99);
  late String _st = k?.status ?? '';
  late final _cat = TextEditingController(text: k?.catatan ?? '');
  bool _ok = false;
  @override
  void dispose() {
    _cat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = this.k, tim = _tim;
    if (k == null) return const LayarEo(judul: 'Detail Kendala', kembali: '/eo/kendala', isi: [Kosong(Symbols.search_off, 'Laporan tidak ditemukan', 'Laporan ini sudah tidak ada.')]);
    return LayarEo(judul: 'Detail Kendala', kembali: '/eo/kendala', nav: 3, isi: [
      Kartu([
        row([
          Box(radius: 8, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3), child: teks('Booth ${k.booth}', AppText.mono, c: AppColors.primary)),
          Expanded(child: teks(k.usaha, AppText.titleMd, max: 1)),
          chipKendala(k.status),
        ]),
        col([teks(store.event(k.eventId)?.nama ?? '', AppText.labelSm, c: AppColors.primary), teks('${k.lama} • ${k.waktu}', AppText.labelSm, c: k.status == 'Belum Ditangani' ? AppColors.error : redup)], g: 2, min: true),
        Wrap(spacing: 6, runSpacing: 6, children: [for (final x in k.kategori) Chipi(x)]),
        const Hairline(),
        col([teks('Deskripsi kendala', AppText.labelSm, c: redup), teks(k.isi, AppText.bodyMd.copyWith(height: 1.65))], g: 4, min: true),
        if (k.foto.isNotEmpty)
          col([
            teks('Foto kondisi (${k.foto.length} lampiran)', AppText.labelSm, c: redup),
            row([for (final f in k.foto.take(3)) Expanded(child: Tap(onTap: () => lihatGambar(context, f, judul: 'Foto Kondisi Kendala'), child: RoundedImage(f, height: 96, radius: 12))), if (k.foto.length == 1) const Expanded(child: SizedBox())]),
          ], g: 6, min: true),
      ]),
      Kartu([
        col([teks('Tugaskan Korlap', AppText.titleMd), teks('Pilih korlap lapangan lalu kirim detail kendala via WhatsApp.', AppText.labelSm, c: redup)], g: 2, min: true),
        if (tim.isEmpty)
          PillButton(label: 'Tambah Data Korlap', expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () => context.push('/eo/organisasi'))
        else ...[
          kolom('Pilih Korlap', DesignSelect(options: [for (final x in tim) '${x.s('nama')} (Korlap) — ${x.s('hp')}'], value: _i, onChanged: (v) => setState(() => _i = v))),
          kolom('Catatan untuk Korlap', Isian(controller: _cat, maxLines: 3, hint: 'Contoh: Cek keran air Booth ${k.booth}.')),
          PillButton(label: 'Kirim ke WhatsApp Korlap', leading: Symbols.chat, expand: true, minHeight: 44, variant: PillVariant.success, onTap: () {
            store.ubahKendala(k, korlap: tim[_i].s('nama'), catatan: _cat.text.trim());
            setState(() => _st = k.status);
            openWhatsApp(context, tim[_i].s('hp'), text: pesanKorlap(k, _cat.text.trim()));
          }),
        ],
      ]),
      Kartu([
        col([teks('Status Penanganan', AppText.titleMd), teks('Perbarui progres hingga kendala selesai ditangani.', AppText.labelSm, c: redup)], g: 2, min: true),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (i, s) in const ['Belum Ditangani', 'Sedang Ditangani', 'Selesai'].indexed) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Tap(
                  onTap: () => setState(() {
                    _st = s;
                    _ok = false;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: _st == s ? AppColors.primaryContainer : AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(12), border: Border.all(color: _st == s ? AppColors.primary : AppColors.outlineVariant, width: _st == s ? 2 : 1)),
                    child: teks(s, AppText.labelSm, a: TextAlign.center),
                  ),
                ),
              ),
            ],
          ]),
        ),
        PillButton(label: 'Simpan Status', expand: true, minHeight: 44, onTap: () {
          store.ubahKendala(k, status: _st, catatan: _cat.text.trim());
          setState(() => _ok = true);
        }),
        if (_ok) Reveal2(child: catatanKotak('Status kendala diperbarui. UMKM sudah diberi tahu.', icon: Symbols.check_circle, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer, border: AppColors.success)),
      ]),
    ]);
  }
}
