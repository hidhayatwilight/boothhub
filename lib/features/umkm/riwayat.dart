import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../util/contact.dart';
import '../../widgets/kit.dart';
import '../../widgets/nav.dart';
import '../auth/presentasi.dart';
import 'detail_event.dart';
import 'status.dart';

/// Kepala dengan logo BoothHub (Riwayat, Profil).
Widget kepalaLogo(BuildContext context, {String teksnya = 'BoothHub', Widget? aksi}) => Box(
      color: AppColors.brandMist,
      customBorder: const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: row([
        Expanded(child: GestureDetector(onLongPress: () => bukaPresentasi(context), child: row([const RoundedImage(Img.logo, width: 40, height: 40, radius: 20), Flexible(child: teks(teksnya, AppText.headlineMd, max: 1))]))),
        aksi ?? lonceng(context),
      ]),
    );

class Riwayat extends StatefulWidget {
  const Riwayat({super.key});
  @override
  State<Riwayat> createState() => _RiwayatState();
}

class _RiwayatState extends State<Riwayat> {
  int _f = 0;
  static const _tab = ['Semua', 'Menunggu', 'Dikonfirmasi', 'Event Selesai', 'Batal/Kedaluwarsa'];

  bool _masuk(Pendaftaran d) => switch (_f) {
        0 => true,
        1 => d.tahap == Tahap.menunggu || d.tahap == Tahap.tagihan,
        2 => d.tahap == Tahap.lunas,
        3 => d.tahap == Tahap.selesai,
        _ => const [Tahap.batal, Tahap.kedaluwarsa, Tahap.ditolak, Tahap.eventBatal].contains(d.tahap),
      };

  @override
  Widget build(BuildContext context) {
    final l = store.daftarSaya.where(_masuk).toList();
    return MobilePage(
      fillHeight: false,
      decoration: latarHalaman,
      topBar: kepalaLogo(context),
      floating: const NavUmkm(2),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 16, 0, 112),
        child: col([
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: teks('Riwayat Pendaftaran', AppText.display)),
          barisSaring(_tab, _f, (i) => setState(() => _f = i), bg: AppColors.surfaceContainerLowest),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: l.isEmpty
                ? Kosong(Symbols.assignment, 'Belum ada pendaftaran', 'Pilih event yang cocok, lalu daftar booth dalam 3 langkah.', tombol: 'Cari Event', onTap: () => context.go('/jelajahi'))
                : col([for (var i = 0; i < l.length; i++) Reveal.stagger(i, key: ValueKey('$_f${l[i].id}${l[i].tahap}${l[i].cekBayar}'), child: _kartu(l[i]))], g: 10, min: true),
          ),
        ], g: 16, min: true),
      ),
    );
  }

  Widget _kartu(Pendaftaran d) {
    final e = store.event(d.eventId)!;
    void status() => context.push('/status/${d.id}');
    Widget tombol(String t, PillVariant v, VoidCallback f) => Expanded(child: PillButton(label: t, expand: true, minHeight: 40, textStyle: AppText.labelSm, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), variant: v, onTap: f));
    final batal = tombol('Batalkan', PillVariant.errorTonal, () => batalkanDaftar(context, d));
    final detail = tombol('Detail Event', PillVariant.tonal, () => context.push('/event/${e.id}'));
    final (String label, Color bg, Color fg, String kanan, List<Widget> aksi) = switch (d.tahap) {
      Tahap.menunggu => (d.perbaikan ? 'Perlu Perbaikan' : 'Menunggu Verifikasi', AppColors.warningContainer, AppColors.onWarningContainer, 'Tahap 1', [batal, tombol(d.perbaikan ? 'Perbaiki Data' : 'Lihat Status', PillVariant.tonal, status)]),
      Tahap.tagihan when d.cekBayar => ('Pembayaran Dicek', AppColors.warningContainer, AppColors.onWarningContainer, 'Tahap 3', [batal, tombol('Lihat Status', PillVariant.tonal, status)]),
      Tahap.tagihan => (d.alasanBayar.isEmpty ? 'Tagihan Masuk' : 'Unggah Ulang Bukti', AppColors.primaryContainer, AppColors.onPrimaryContainer, '${rpSingkat(d.harga)} • 30 mnt', [batal, tombol('Bayar Tagihan', PillVariant.primary, status)]),
      Tahap.lunas => ('Dikonfirmasi', AppColors.successContainer, AppColors.onSuccessContainer, 'Tahap 4', [batal, tombol('Panduan & QR', PillVariant.primary, status)]),
      Tahap.selesai => ('Event Selesai', AppColors.successContainer, AppColors.onSuccessContainer, 'Ulasan', [detail, tombol(d.sudahUlas ? 'Lihat Ringkasan' : 'Ulasan Event', PillVariant.primary, status)]),
      _ => (labelTahap(d).$1, AppColors.surfaceContainerHigh, redup, d.id, [detail, store.bisaDaftar(e) ? tombol('Daftar Ulang', PillVariant.primary, () => context.push('/daftar-event/${e.id}')) : tombol('Lihat Status', PillVariant.primary, status)]),
    };
    return Kartu([
      Tap(
        onTap: status,
        child: row([
          RoundedImage(e.gambar, width: 48, height: 48, radius: 16),
          Expanded(
            child: col([
              row([Chipi(label, bg: bg, fg: fg, px: 8), Flexible(child: row([Flexible(child: teks(kanan, d.belumBayar || kanan == d.id ? AppText.labelSm.mono : AppText.labelSm, c: kanan == d.id ? redup : AppColors.primary, max: 1)), Ic(Symbols.chevron_right, size: 16, color: kanan == d.id ? redup : AppColors.primary)], g: 2, min: true))], jb: true),
              teks(e.nama, AppText.titleMd.leadingSnug),
              row([const Ic(Symbols.storefront, size: 14, color: AppColors.primary), Expanded(child: teks('UMKM: ${d.usaha} (${d.jenis.split(',').first})', AppText.labelSm, max: 1))], g: 4),
              teks('${e.tanggal} • Booth ${d.booth} • ${d.paket}', AppText.labelSm, c: redup, max: 1),
            ], g: 2, min: true),
          ),
        ], top: true, g: 10),
      ),
      if (d.alasan.isNotEmpty) Box(radius: 14, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), child: row([const Ic(Symbols.schedule, size: 15, color: redup), Expanded(child: teks('Alasan: ${d.alasan}', AppText.labelSm, c: redup))], g: 6)),
      const Hairline(),
      row(aksi),
    ], radius: 24, padding: const EdgeInsets.all(12), gap: 8);
  }
}

/// Panduan lengkap yang ditulis panitia.
class PanduanEvent extends StatefulWidget {
  const PanduanEvent(this.id, {super.key});
  final String id;
  @override
  State<PanduanEvent> createState() => _PanduanEventState();
}

class _PanduanEventState extends State<PanduanEvent> {
  static const _siap = ['Siapkan QR Tanda Terima untuk check-in di pos panitia', 'Bawa kabel rol standar SNI minimal 5 meter', 'Bawa taplak meja, banner harga & perlengkapan display (2×2 m)', 'Siapkan QRIS usaha & uang kembalian pecahan kecil', 'Bawa kantong sampah pribadi, tisu & lap bersih'];
  final _t = TextEditingController();
  bool _tanya = false, _kirim = false;
  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  Widget _lipat(String j, String t, [IconData? i]) => Box(
        radius: 8,
        color: AppColors.surfaceContainerLow,
        border: AppColors.outlineVariant,
        padding: const EdgeInsets.all(12),
        child: Lipat(kepala: (_) => row([if (i != null) Ic(i, size: 22, color: AppColors.primary), Expanded(child: teks(j, AppText.labelLg))], g: 12), child: Padding(padding: EdgeInsets.only(top: 6, left: i == null ? 0 : 34), child: teks(t, AppText.bodyMd, c: redup))),
      );

  @override
  Widget build(BuildContext context) {
    final d = store.daftar(widget.id)!, e = store.event(d.eventId)!, p = e.panduan;
    final cek = {...?(d.m['siap'] as List?)?.cast<int>(), if (d.m['siap'] == null) 0};
    String j(String k) => p.s(k).replaceAll(':', '.');
    Widget jadwal(String a, String b, String c) => row([Expanded(child: col([teks(a, AppText.labelLg), teks(b, AppText.bodyMd, c: redup)], g: 0, min: true)), ConstrainedBox(constraints: const BoxConstraints(maxWidth: 140), child: teks(c, AppText.labelLg, a: TextAlign.right))], top: true);
    return MobilePage(
      fillHeight: false,
      decoration: latarHalaman,
      topBar: Kepala('Panduan Event', kembali: () => balik(context, '/status/${d.id}')),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
        child: col(staggered([
          Kartu([
            Align(alignment: Alignment.centerLeft, child: Chipi('Tenant Terkonfirmasi', bg: AppColors.successContainer, fg: AppColors.onSuccessContainer, style: AppText.labelLg, px: 12)),
            teks(e.nama, AppText.display),
            teks('${e.venue}, ${e.kota} • ${e.tanggal}', AppText.bodyMd, c: redup),
            const Hairline(),
            row([
              for (final (a, b, w) in [('Lokasi (${d.zona.split(' — ').first})', 'Booth ${d.booth}', AppColors.primary), ('Batas Daya Listrik', '${d.watt} W (Aktif)', AppColors.onSurface)])
                Expanded(child: Box(radius: 8, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: col([teks(a, AppText.labelSm, c: redup), teks(b, AppText.titleMd, c: w)], g: 0, min: true))),
            ]),
          ], gap: 8),
          Kartu([
            row([teks('Checklist Hari-H', AppText.titleMd), Chipi('${cek.length} / ${_siap.length} siap')], jb: true),
            for (var i = 0; i < _siap.length; i++)
              Tap(
                onTap: () => store.tandaiSiap(d, [for (final x in cek) if (x != i) x, if (!cek.contains(i)) i]),
                child: Box(radius: 8, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: row([Padding(padding: const EdgeInsets.only(top: 2), child: DesignCheck(cek.contains(i))), Expanded(child: teks(_siap[i], AppText.bodyMd))], top: true, g: 12)),
              ),
          ], gap: 8),
          Kartu([
            row([const Ic(Symbols.schedule, size: 20, color: AppColors.primary), Expanded(child: teks('Jadwal Penting & Operasional', AppText.titleMd))]),
            const Hairline(),
            jadwal('Briefing Tenant', '${p.s('brfLokasi')}${p.s('brfCatatan').isEmpty ? '' : ' • ${p.s('brfCatatan')}'}', '${DateTime.tryParse(p.s('brfTanggal')) == null ? p.s('brfTanggal') : tglTeks(DateTime.parse(p.s('brfTanggal'))).substring(0, 6)} • ${j('brfJam')}'),
            const Hairline(),
            jadwal('Loading-In & Cek Daya', 'Penataan booth & uji stopkontak', '${j('ldMulai')} – ${j('ldSelesai')} WIB'),
            const Hairline(),
            jadwal('Jam Buka Bazar Harian', 'Booth wajib siap sebelum buka', '${e.jam} WIB'),
            const Hairline(),
            jadwal('Loading-Out / Bongkar', p.s('bkCatatan'), '${j('bkMulai')} – ${j('bkSelesai')} WIB'),
          ], gap: 10),
          Kartu([
            teks('Akses & Fasilitas Lapangan', AppText.titleMd),
            _lipat('Jalur Loading ${p.s('ldGerbang').split(' (').first}', p.s('ldCatatan'), Symbols.local_shipping),
            _lipat('Titik Listrik & Air Bersih', '${p.s('listrik')} ${p.s('air')}', Symbols.bolt),
            _lipat('Parkir Khusus Tenant', 'Gratis dengan menunjukkan tiket QR booth di pos registrasi.', Symbols.local_parking),
            Tap(onTap: () => bukaPeta(context, '${e.venue}, ${e.alamat}'), child: Box(radius: 8, color: AppColors.primaryContainer, padding: const EdgeInsets.all(12), child: row([const Ic(Symbols.map, size: 22, color: AppColors.primary), Expanded(child: teks('Buka lokasi di Maps', AppText.labelLg, c: AppColors.primary)), const Ic(Symbols.open_in_new, size: 18, color: AppColors.primary)], g: 12))),
          ], gap: 8),
          Kartu([
            row([const Ic(Symbols.gavel, size: 20, color: AppColors.primary), teks('Tata Tertib & Keamanan', AppText.titleMd)]),
            _lipat('Batas Daya & Gas', 'Penggunaan alat listrik wajib sesuai paket ${d.watt} W. Pemakaian kompor gas wajib memakai selang & regulator standar SNI.'),
            _lipat('Aturan dari Panitia', p.s('tataTertib')),
            _lipat('Kebersihan & Limbah', 'Sampah basah dan kering wajib dipisah. Dilarang membuang sisa minyak atau kuah ke saluran air.'),
            _lipat('Ketertiban Acara', 'Dilarang memutar pengeras suara pribadi dan tidak merusak fasilitas tenda/lantai area event.'),
          ], gap: 8),
          Kartu([
            teks('Kontak Panitia', AppText.titleMd, c: AppColors.onPrimaryContainer),
            Tap(onTap: () => telepon(context, e.wa), child: Box(radius: 8, color: AppColors.surfaceContainerLowest, border: AppColors.outlineVariant, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: row([Expanded(child: col([teks('Koordinator Lapangan', AppText.labelLg), teks('${e.pic.split(' (').first} • ${hpRapi(e.wa)}', AppText.bodyMd, c: redup)], g: 0, min: true)), const Ic(Symbols.call, size: 22, color: AppColors.primary)]))),
            if (!_tanya && !_kirim) PillButton(label: 'Tanya Panitia', leading: Symbols.chat, expand: true, minHeight: 44, onTap: () => setState(() => _tanya = true)),
            Buka(
              _tanya,
              Box(
                radius: 8,
                color: AppColors.surfaceContainerLowest,
                border: AppColors.outlineVariant,
                padding: const EdgeInsets.all(12),
                child: col([
                  teks('Tulis pertanyaan untuk panitia', AppText.labelLg),
                  Isian(controller: _t, maxLines: 3, hint: 'Contoh: Apakah boleh bawa rak display tambahan di depan booth?'),
                  row([
                    Expanded(child: PillButton(label: 'Batal', expand: true, minHeight: 44, variant: PillVariant.outline, onTap: () => setState(() => _tanya = false))),
                    Expanded(child: PillButton(label: 'Kirim', leading: Symbols.send, iconSize: 18, expand: true, minHeight: 44, onTap: () {
                      if (_t.text.trim().isEmpty) return showInfo(context, 'Tulis pertanyaannya dulu.');
                      store.tanyaPanitia(d, _t.text.trim());
                      setState(() {
                        _tanya = false;
                        _kirim = true;
                      });
                    })),
                  ]),
                ], g: 10, min: true),
              ),
            ),
            if (_kirim) Reveal2(child: Box(radius: 8, color: AppColors.surfaceContainerLowest, border: AppColors.outlineVariant, padding: const EdgeInsets.all(12), child: row([const Ic(Symbols.check_circle, size: 20, color: AppColors.primary), Expanded(child: teks('Pertanyaan terkirim ke panitia.', AppText.bodyMd))]))),
          ], color: AppColors.primaryContainer.withValues(alpha: .6), gap: 8),
        ]), g: 24, min: true),
      ),
    );
  }
}

/// Lapor kendala saat hari-H, dan status laporan sebelumnya.
class LaporKendala extends StatefulWidget {
  const LaporKendala({super.key, this.untuk});
  final String? untuk;
  @override
  State<LaporKendala> createState() => _LaporKendalaState();
}

const kategoriKendala = ['Air', 'Listrik', 'Kebersihan', 'Tenda & Meja', 'Cuaca', 'Keamanan', 'Sinyal', 'Lainnya'];

class _LaporKendalaState extends State<LaporKendala> {
  late int _i = () {
    final n = store.bisaLapor.indexWhere((d) => d.id == widget.untuk);
    return n < 0 ? 0 : n;
  }();
  final _k = <String>{};
  final _t = TextEditingController();
  List<String> _foto = [];
  String? _salah;
  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = store.bisaLapor, saya = store.kendalaSaya;
    if (_i >= l.length) _i = 0;
    final d = l.isEmpty ? null : l[_i], e = d == null ? null : store.event(d.eventId)!;
    return MobilePage(
      fillHeight: false,
      decoration: latarHalaman,
      topBar: Kepala('Lapor Kendala', kembali: () => balik(context, '/profil'), aksi: Tap(onTap: () => context.go('/profil'), child: Box(radius: 99, border: AppColors.surfaceContainerLowest, borderWidth: 2, child: avatar(store.akun, size: 36)))),
      floating: const NavUmkm(3),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        child: col([
          col([teks('Lapor Kendala', AppText.display), teks('Laporkan masalah saat event berjalan supaya panitia bisa langsung datang ke boothmu.', AppText.bodyMd, c: redup)], g: 4, min: true),
          if (d == null || e == null)
            Kosong(Symbols.event_available, 'Belum ada event yang berjalan', 'Kendala bisa dilaporkan pada hari event, untuk booth yang sudah lunas.', tombol: 'Lihat Riwayat', onTap: () => context.go('/riwayat'))
          else
            Kartu([
              kolom('Event yang diikuti', DesignSelect(options: [for (final x in l) store.event(x.eventId)!.nama], value: _i, fill: AppColors.surfaceContainerLow, onChanged: (v) => setState(() => _i = v)), bantu: 'Hanya menampilkan event yang sedang berjalan.'),
              Box(
                radius: 12,
                color: AppColors.surfaceContainerLow,
                border: AppColors.outlineVariant,
                padding: const EdgeInsets.all(12),
                child: col([
                  row([Expanded(child: col([teks('Nomor Booth', AppText.labelSm, c: redup), teks('Booth ${d.booth}', AppText.mono, c: AppColors.primary)], g: 2, min: true)), Expanded(child: col([teks('Tanggal Event', AppText.labelSm, c: redup), teks(e.tanggal, AppText.bodyMd)], g: 2, min: true))]),
                  const Hairline(),
                  info('Tujuan Laporan', e.eo, ks: AppText.labelSm.c(redup), vs: AppText.labelSm, warna: AppColors.primary),
                ], min: true),
              ),
              kolom('Kategori kendala', Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in kategoriKendala)
                  Tap(
                    onTap: () => setState(() => _k.contains(k) ? _k.remove(k) : _k.add(k)),
                    child: AnimatedContainer(duration: const Duration(milliseconds: 200), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11), decoration: BoxDecoration(color: _k.contains(k) ? AppColors.primaryContainer : AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(99), border: Border.all(color: _k.contains(k) ? AppColors.primary : AppColors.outlineVariant)), child: teks(k, AppText.labelLg)),
                  ),
              ]), kanan: teks('Bisa pilih lebih dari 1', AppText.labelSm, c: redup)),
              kolom('Deskripsi singkat', Isian(controller: _t, maxLines: 3, hint: 'Contoh: Air di keran cuci booth ${d.booth} keruh dan berbau...')),
              kolom(
                'Foto Kendala (Opsional)',
                _foto.isNotEmpty
                    ? Align(alignment: Alignment.centerLeft, child: FotoFoto(_foto, ubah: (f) => setState(() => _foto = f)))
                    : Tap(
                        onTap: () async {
                          final f = await pilihFoto(context);
                          if (f.isNotEmpty && mounted) setState(() => _foto = [f]);
                        },
                        child: DashedBox(fill: AppColors.surfaceContainerLow, padding: const EdgeInsets.symmetric(vertical: 14), child: Center(child: col([const IkonBulat(Symbols.add_a_photo, bg: AppColors.primaryContainer, fg: AppColors.primary, icon2: 22), teks('Unggah foto kondisi kendala', AppText.labelLg), teks('JPG, PNG • Maks. 3 foto', AppText.labelSm, c: redup)], g: 6, center: true, min: true))),
                      ),
              ),
              if (_salah != null) kotakSalah(_salah!),
              PillButton(label: 'Kirim Laporan', expand: true, minHeight: 44, onTap: () {
                if (_k.isEmpty || _t.text.trim().length < 5) return setState(() => _salah = 'Pilih kategori dan tulis kendalanya dulu.');
                store.lapor(d, _k.toList(), _t.text.trim(), _foto);
                setState(() {
                  _k.clear();
                  _t.clear();
                  _foto = [];
                  _salah = null;
                });
                FocusScope.of(context).unfocus();
                showInfo(context, 'Laporan terkirim. Panitia sudah diberi tahu.');
              }),
            ], radius: 12, gap: 16),
          row([teks('Status Laporan Saya', AppText.titleMd), teks('${saya.length} laporan', AppText.labelSm, c: redup)], jb: true),
          if (saya.isEmpty) teks('Belum ada laporan.', AppText.bodyMd, c: redup),
          for (final k in saya)
            Reveal2(
              key: ValueKey(k.id),
              child: Kartu([
                row([Expanded(child: col([teks(store.event(k.eventId)?.nama ?? '', AppText.titleMd, max: 1), teks('Booth ${k.booth} • Dilaporkan ${k.waktu}', AppText.labelSm, c: redup)], g: 2, min: true)), chipKendala(k.status)], top: true),
                Wrap(spacing: 6, runSpacing: 6, children: [for (final x in k.kategori) Chipi(x)]),
                teks(k.isi, AppText.bodyMd),
                if (k.foto.isNotEmpty) Align(alignment: Alignment.centerLeft, child: Tap(onTap: () => lihatGambar(context, k.foto.first), child: teks('Lihat foto (${k.foto.length})', AppText.labelSm, c: AppColors.primary))),
                const Hairline(),
                col([teks('Tindak lanjut panitia', AppText.labelSm, c: redup), teks(k.catatan.isNotEmpty ? k.catatan : (k.korlap.isEmpty ? 'Menunggu tindak lanjut panitia.' : '${k.korlap} sedang menuju boothmu.'), AppText.labelSm)], g: 2, min: true),
                if (k.status == 'Selesai' && !k.m.b('dikonfirmasi')) PillButton(label: 'Ya, Sudah Beres', expand: true, minHeight: 44, variant: PillVariant.successTonal, onTap: () => store.kendalaBeres(k)),
                if (k.m.b('dikonfirmasi')) Chipi.sukses('Kamu sudah mengonfirmasi beres', icon: Symbols.check),
              ], radius: 12, gap: 8),
            ),
        ], g: 16, min: true),
      ),
    );
  }
}

Widget chipKendala(String s) => switch (s) { 'Belum Ditangani' => Chipi.salah(s), 'Sedang Ditangani' => Chipi.awas(s), _ => Chipi.sukses(s) };
