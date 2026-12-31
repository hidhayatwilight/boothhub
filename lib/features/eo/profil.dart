import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kit.dart';
import '../umkm/detail_event.dart' show hpRapi;
import '../umkm/profil.dart';
import 'dasar.dart';

class ProfilEo extends StatefulWidget {
  const ProfilEo({super.key});
  @override
  State<ProfilEo> createState() => _ProfilEoState();
}

class _ProfilEoState extends State<ProfilEo> {
  bool _ubah = false, _ok = false;
  final a = store.akun!;
  late final _f = [for (final k in ['nama', 'jabatan', 'email', 'hp', 'kota']) TextEditingController(text: a.m.s(k))];
  String? _salah;
  @override
  void dispose() {
    for (final c in _f) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = store.orgSaya!, rek = o.rekening.split(' a.n. ');
    Widget baris(String k, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: info(k, v, vs: AppText.labelLg));
    Widget sakelar(IconData i, String t, String s, String k) => menuKotak(i, t, s, () => store.ubahSetelan(k), bg: AppColors.surfaceContainer, kanan: Sakelar(a.setelan.b(k), () => store.ubahSetelan(k)));
    return LayarEo(nav: 4, isi: [
      Kartu([
        Center(child: fotoProfil(context, ubah: (f) => store.ubahAkun({'foto': f}))),
        col([teks(a.nama, AppText.headlineMd, a: TextAlign.center), teks(a.jabatan, AppText.bodyMd, c: redup, a: TextAlign.center), teks(o.nama, AppText.labelLg, c: redup, a: TextAlign.center)], g: 4, min: true),
        Center(child: o.terverifikasi ? Chipi('EO Terverifikasi', icon: Symbols.verified, iconSize: 16, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer, px: 20, py: 11) : Chipi(o.status == 'menunggu' ? 'Menunggu Verifikasi' : 'Belum Terverifikasi', icon: Symbols.schedule, iconSize: 16, bg: AppColors.warningContainer, fg: AppColors.onWarningContainer, px: 20, py: 11)),
      ], padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24)),
      Kartu([
        row([teks('Data Panitia', AppText.titleMd), PillButton(label: _ubah ? 'Tutup' : 'Ubah', leading: _ubah ? Symbols.close : Symbols.edit, iconSize: 18, gap: 6, minHeight: 44, variant: PillVariant.tonal, textStyle: AppText.labelLg.c(AppColors.primary), onTap: () => setState(() {
              _ubah = !_ubah;
              _ok = false;
            }))], jb: true),
        const Hairline(),
        ganti(_ubah, _ubah
            ? col([
                for (final (i, l) in ['Nama Lengkap', 'Jabatan', 'Email', 'No. WhatsApp', 'Kota Operasional'].indexed) kolom(l, Isian(controller: _f[i], keyboard: i == 2 ? TextInputType.emailAddress : (i == 3 ? TextInputType.phone : null))),
                if (_salah != null) kotakSalah(_salah!),
                row([
                  Expanded(child: PillButton(label: 'Batal', expand: true, minHeight: 44, variant: PillVariant.putih, onTap: () => setState(() => _ubah = false))),
                  Expanded(child: PillButton(label: 'Simpan', expand: true, minHeight: 44, onTap: () {
                    if (_f.any((c) => c.text.trim().isEmpty)) return setState(() => _salah = 'Lengkapi semua kolom.');
                    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_f[2].text.trim())) return setState(() => _salah = 'Tulis alamat email yang benar.');
                    if (store.cekEmail(_f[2].text) case final g?) return setState(() => _salah = g);
                    store.ubahAkun({for (final (i, k) in ['nama', 'jabatan', 'email', 'hp', 'kota'].indexed) k: _f[i].text.trim()});
                    setState(() {
                      _ubah = false;
                      _ok = true;
                      _salah = null;
                    });
                  })),
                ]),
              ], g: 12, min: true)
            : col([baris('Jabatan', a.jabatan), const Hairline(), baris('Email', a.email), const Hairline(), baris('No. WhatsApp', hpRapi(a.hp)), const Hairline(), baris('Kota Operasional', a.kota)], g: 0, min: true)),
        if (_ok) Reveal2(child: catatanKotak('Profil panitia berhasil diperbarui.', icon: Symbols.check_circle, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer)),
      ], gap: 8),
      Kartu([
        row([teks('Organisasi & Rekening', AppText.titleMd), Tap(onTap: () => context.push('/eo/organisasi'), child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: row([teks('Kelola', AppText.labelLg, c: AppColors.primary), const Ic(Symbols.chevron_right, size: 18, color: AppColors.primary)], g: 4, min: true)))], jb: true),
        const Hairline(),
        info('Organisasi', o.nama, vs: AppText.labelLg),
        const Hairline(),
        info('Legalitas', o.dokumen.isEmpty ? 'Belum diunggah' : o.dokumen, vs: AppText.labelLg),
        const Hairline(),
        Box(radius: 12, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: col([teks('Rekening Tujuan Pembayaran Tenant', AppText.labelSm, c: redup), teks(rek.first.isEmpty ? 'Belum diisi' : rek.first, AppText.mono), if (rek.length > 1) teks('a.n. ${rek[1]}', AppText.labelSm, c: redup)], g: 2, min: true)),
      ], gap: 10),
      kartuBaris([
        menuKotak(Symbols.groups, 'Anggota Tim', '${o.anggota.length} anggota (${o.anggota.where((x) => x.s('peran') == 'Korlap').length} korlap)', () => context.push('/eo/organisasi')),
        menuKotak(Symbols.report_problem, 'Kendala Lapangan', 'Laporan dari tenant saat event', () => context.push('/eo/kendala')),
        menuKotak(Symbols.receipt_long, 'Tagihan Fee Platform', 'Rincian komisi & status pelunasan', () => context.push('/eo/fee')),
        menuKotak(Symbols.notifications, 'Riwayat Notifikasi EO', 'Semua pembaruan pendaftaran & kendala', () => context.push('/eo/notifikasi')),
      ], judul: 'Menu Panitia'),
      kartuBaris([
        sakelar(Symbols.person_add, 'Pendaftar UMKM Baru', 'Notifikasi setiap ada pengajuan booth', 'daftar'),
        sakelar(Symbols.payments, 'Pembayaran Masuk', 'Notifikasi saat tenant sudah membayar', 'bayar'),
        sakelar(Symbols.report_problem, 'Kendala Lapangan Mendesak', 'Prioritaskan laporan saat event berjalan', 'kendala'),
      ], judul: 'Pengaturan Notifikasi'),
      kartuBaris([menuKotak(Symbols.lock, 'Ganti Kata Sandi', 'Jaga keamanan akun panitia', () => gantiSandi(context))]),
      PillButton(label: 'Keluar dari Akun Panitia', leading: Symbols.logout, expand: true, minHeight: 44, variant: PillVariant.errorTonal, onTap: () => keluarAkun(context)),
    ]);
  }
}

Widget menuKotak(IconData i, String t, String s, VoidCallback f, {Color bg = AppColors.primaryContainer, Widget? kanan}) => Tap(
      onTap: f,
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: row([kotakIkon(i, bg: bg), Expanded(child: col([teks(t, AppText.labelLg), teks(s, AppText.labelSm, c: redup)], g: 0, min: true)), kanan ?? const Ic(Symbols.chevron_right, size: 20, color: redup)], g: 12)),
    );

class OrganisasiEo extends StatefulWidget {
  const OrganisasiEo({super.key});
  @override
  State<OrganisasiEo> createState() => _OrganisasiEoState();
}

class _OrganisasiEoState extends State<OrganisasiEo> {
  final o = store.orgSaya!;
  static const _dok = ['NIB', 'NPWP', 'Takmir', 'RT/RW', 'Kampus'];
  late final _nama = TextEditingController(text: o.nama), _pj = TextEditingController(text: o.pj), _hp = TextEditingController(text: o.hp), _rek = TextEditingController(text: o.rekening);
  late int _j = _dok.indexOf(o.m.s('jenisDok')).clamp(0, 4);
  late String _berkas = o.dokumen, _qris = o.m.s('qris'), _fotoDok = o.m.s('berkasDok');
  final _an = TextEditingController(), _aw = TextEditingController();
  bool _tambah = false;
  int _peran = 1;
  String? _salah, _salahAnggota;
  @override
  void dispose() {
    for (final c in [_nama, _pj, _hp, _rek, _an, _aw]) {
      c.dispose();
    }
    super.dispose();
  }

  void _simpan() {
    if ([_nama, _pj, _hp, _rek].any((c) => c.text.trim().isEmpty) || _berkas.isEmpty) return setState(() => _salah = 'Lengkapi seluruh data organisasi yang wajib diisi.');
    store.ubahOrg({'nama': _nama.text.trim(), 'pj': _pj.text.trim(), 'hp': _hp.text.trim(), 'rekening': _rek.text.trim(), 'jenisDok': _dok[_j], 'dokumen': _berkas, 'berkasDok': _fotoDok, 'qris': _qris});
    setState(() => _salah = null);
    showInfo(context, 'Data organisasi tersimpan.');
  }

  @override
  Widget build(BuildContext context) => LayarEo(judul: 'Organisasi & Anggota', kembali: '/eo/profil', nav: 4, isi: [
        if (o.m.s('alasan').isNotEmpty && !o.terverifikasi) kotakAwas(o.m.s('alasan')),
        Kartu([
          row([
            Expanded(child: col([teks(o.nama, AppText.titleMd, max: 1), teks('Identitas penyelenggara & rekening', AppText.labelSm, c: redup)], g: 0, min: true)),
            switch (o.status) {
              'terverifikasi' => Chipi('Terverifikasi', icon: Symbols.verified, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer, px: 12, py: 6),
              'ditolak' || 'dibekukan' => Chipi(o.status == 'ditolak' ? 'Ditolak' : 'Dibekukan', icon: Symbols.error, bg: AppColors.errorContainer, fg: AppColors.onErrorContainer, px: 12, py: 6),
              _ => Chipi('Menunggu', icon: Symbols.schedule, bg: AppColors.warningContainer, fg: AppColors.onWarningContainer, px: 12, py: 6),
            },
          ]),
          kolom('Nama organisasi', Isian(controller: _nama)),
          row([Expanded(child: kolom('Penanggung jawab', Isian(controller: _pj))), Expanded(child: kolom('Nomor WhatsApp', Isian(controller: _hp, keyboard: TextInputType.phone)))], g: 10, top: true),
          kolom('Rekening organisasi', Isian(controller: _rek, style: AppText.mono, hint: 'BCA 0123-4567-89 a.n. Nama')),
          kolom('Dokumen legalitas', row([
            SizedBox(width: 112, child: DesignSelect(options: _dok, value: _j, minHeight: 44, onChanged: (v) => setState(() => _j = v))),
            Expanded(child: pilihBerkas(Symbols.description, _berkas.isEmpty ? 'Pilih dokumen' : (berkasAsli(_berkas) ? 'Dokumen_${_dok[_j].replaceAll('/', '_')}.jpg' : _berkas), () async {
              final f = await pilihFoto(context);
              if (f.isEmpty || !mounted) return;
              setState(() {
                _fotoDok = f;
                _berkas = 'Dokumen_${_dok[_j].replaceAll('/', '_')}.jpg';
              });
            }, kanan: teks('Ubah', AppText.labelSm, c: AppColors.primary))),
          ])),
          kolom('QRIS organisasi', pilihBerkas(Symbols.qr_code_2, _qris.isEmpty ? 'Pilih gambar QRIS' : 'QRIS terpasang', () async {
            final f = await pilihFoto(context, maks: 700);
            if (f.isNotEmpty && mounted) setState(() => _qris = f);
          }, awal: _qris.isEmpty ? null : RoundedImage(_qris, width: 32, height: 32, radius: 8), kanan: teks('Ubah', AppText.labelSm, c: AppColors.primary)), bantu: 'Dipakai UMKM untuk membayar tagihan booth.'),
          if (_salah != null) kotakSalah(_salah!),
          PillButton(label: 'Simpan Data Organisasi', expand: true, minHeight: 44, onTap: _simpan),
        ], padding: const EdgeInsets.all(14), gap: 10),
        col([
          row([teks('Anggota (${o.anggota.length})', AppText.titleMd), PillButton(label: _tambah ? 'Tutup' : 'Tambah', leading: _tambah ? Symbols.close : Symbols.person_add, iconSize: 16, gap: 4, minHeight: 38, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), textStyle: AppText.labelSm, onTap: () => setState(() => _tambah = !_tambah))], jb: true),
          Buka(
            _tambah,
            Kartu([
              row([Expanded(child: kolom('Nama', Isian(controller: _an, hint: 'Contoh: Rina'), wajib: true)), Expanded(child: kolom('WhatsApp', Isian(controller: _aw, hint: '0812-xxxx-xxxx', keyboard: TextInputType.phone), wajib: true))], g: 10, top: true),
              kolom('Peran', row([for (final (i, t) in const ['Admin', 'Korlap'].indexed) Expanded(child: PillButton(label: t, expand: true, minHeight: 42, textStyle: AppText.labelSm, variant: _peran == i ? PillVariant.primary : PillVariant.neutral, onTap: () => setState(() => _peran = i)))]), bantu: 'Korlap hanya dicatat namanya, tidak perlu punya akun.'),
              if (_salahAnggota != null) kotakSalah(_salahAnggota!),
              PillButton(label: 'Simpan Anggota', expand: true, minHeight: 44, onTap: () {
                if (_an.text.trim().isEmpty || angka(_aw.text) == 0) return setState(() => _salahAnggota = 'Nama dan nomor WhatsApp wajib diisi.');
                store.ubahAnggota([...o.anggota, {'nama': _an.text.trim(), 'hp': _aw.text.trim(), 'peran': const ['Admin', 'Korlap'][_peran]}]);
                setState(() {
                  _an.clear();
                  _aw.clear();
                  _tambah = false;
                  _salahAnggota = null;
                });
              }),
            ], border: AppColors.primary, borderWidth: 2, padding: const EdgeInsets.all(14), gap: 10),
          ),
          kartuBaris([
            for (final (i, x) in o.anggota.indexed)
              Tap(
                onTap: i == 0
                    ? () => showInfo(context, '${x.s('nama')} adalah admin utama organisasi.')
                    : () async {
                        if (await tanya(context, 'Hapus ${x.s('nama')}?', 'Anggota ini tidak akan muncul lagi di pilihan korlap.', ya: 'Ya, hapus', bahaya: true)) store.ubahAnggota([for (final y in o.anggota) if (y != x) y]);
                      },
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), child: row([Expanded(child: col([teks(x.s('nama'), AppText.labelLg, max: 1), teks(x.s('hp'), AppText.labelSm, c: redup)], g: 0, min: true)), x.s('peran') == 'Korlap' ? Chipi.sukses('Korlap') : const Chipi('Admin'), if (i > 0) const Ic(Symbols.close, size: 16, color: redup)])),
              ),
          ]),
        ], g: 10, min: true),
      ]);
}

/// Panitia mengisi panduan yang dibaca UMKM.
class IsiPanduan extends StatefulWidget {
  const IsiPanduan(this.id, {super.key});
  final String id;
  @override
  State<IsiPanduan> createState() => _IsiPanduanState();
}

class _IsiPanduanState extends State<IsiPanduan> {
  late final e = store.event(widget.id)!;
  late final _c = {for (final k in _kunci) k: TextEditingController(text: e.panduan.s(k))};
  static const _kunci = ['brfTanggal', 'brfJam', 'brfLokasi', 'brfCatatan', 'ldMulai', 'ldSelesai', 'ldGerbang', 'ldCatatan', 'bkMulai', 'bkSelesai', 'bkCatatan', 'listrik', 'air', 'tataTertib'];
  bool _salah = false;
  String _ok = '';
  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _simpan(bool terbit) {
    if (terbit && _c.values.any((c) => c.text.trim().isEmpty)) return setState(() => _salah = true);
    store.ubahPanduan(e, {for (final k in _kunci) k: _c[k]!.text.trim(), if (terbit) 'terbit': true});
    if (terbit) store.umumkan(e, 'Panduan event diperbarui', 'Cek jadwal loading dan tata tertib terbaru di Panduan Event.', 'Semua Tenant');
    setState(() {
      _salah = false;
      _ok = terbit ? 'Panduan terbit. Tenant sudah diberi tahu.' : 'Draf tersimpan.';
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget teksBox(String k, String l, {int n = 1, TextStyle? s}) => kolom(l, Isian(controller: _c[k], maxLines: n, style: s));
    Widget dua(Widget a, Widget b) => row([Expanded(child: a), Expanded(child: b)], top: true);
    Widget jam(String k, String l) => kolom(l, IsianJam(_c[k]!, () => setState(() {})));
    return LayarEo(judul: 'Isi Panduan Event', kembali: '/eo/event/${widget.id}', bunyi: false, isi: [
      Kartu([row([Expanded(child: col([teks(e.nama, AppText.titleMd, max: 1), teks('${e.tanggal} • ${e.jam} WIB', AppText.labelSm, c: redup)], g: 2, min: true)), const Chipi('Panduan')])], padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
      Kartu([judulIkon(Symbols.groups, 'Briefing Peserta'), dua(kolom('Tanggal', IsianTanggal(_c['brfTanggal']!, () => setState(() {}))), teksBox('brfJam', 'Jam (WIB)', s: AppText.mono)), teksBox('brfLokasi', 'Lokasi / tautan briefing'), teksBox('brfCatatan', 'Catatan briefing', n: 3)], gap: 10),
      Kartu([judulIkon(Symbols.local_shipping, 'Loading (Muat Barang)'), dua(jam('ldMulai', 'Jam mulai'), jam('ldSelesai', 'Batas selesai')), teksBox('ldGerbang', 'Akses gerbang masuk'), teksBox('ldCatatan', 'Ketentuan loading', n: 3)], gap: 10),
      Kartu([judulIkon(Symbols.inventory_2, 'Bongkar Barang'), dua(jam('bkMulai', 'Jam mulai'), jam('bkSelesai', 'Batas selesai')), teksBox('bkCatatan', 'Ketentuan bongkar', n: 3)], gap: 10),
      Kartu([judulIkon(Symbols.bolt, 'Listrik dan Air'), teksBox('listrik', 'Ketentuan listrik', n: 3), teksBox('air', 'Sumber air bersih & limbah', n: 3)], gap: 10),
      Kartu([judulIkon(Symbols.gavel, 'Tata Tertib Peserta'), teksBox('tataTertib', 'Daftar tata tertib', n: 5)], gap: 10),
      col([
        if (_salah) kotakSalah('Lengkapi seluruh kolom panduan dan tata tertib sebelum menerbitkan.'),
        PillButton(label: 'Simpan & Terbitkan Panduan', leading: Symbols.check_circle, iconSize: 18, expand: true, minHeight: 44, onTap: () => _simpan(true)),
        PillButton(label: 'Simpan Draf', leading: Symbols.save, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.putih, onTap: () => _simpan(false)),
        if (_ok.isNotEmpty) Reveal2(child: catatanKotak(_ok, icon: Symbols.check_circle, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer, border: AppColors.success)),
      ], min: true),
    ]);
  }
}

/// Isian tanggal (yyyy-MM-dd di balik layar) dengan kalender.
class IsianTanggal extends StatelessWidget {
  const IsianTanggal(this.c, this.ubah, {super.key});
  final TextEditingController c;
  final VoidCallback ubah;
  @override
  Widget build(BuildContext context) {
    final d = DateTime.tryParse(c.text);
    return _KotakPilih(d == null ? 'Pilih tanggal' : tglTeks(d), Symbols.calendar_today, d == null, () async {
      final x = await showDatePicker(context: context, initialDate: d ?? store.sekarang, firstDate: DateTime(2025), lastDate: DateTime(2030), helpText: 'Pilih tanggal', cancelText: 'Batal', confirmText: 'Pilih');
      if (x == null) return;
      c.text = '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
      ubah();
    });
  }
}

/// Isian jam 24 jam (HH:mm).
class IsianJam extends StatelessWidget {
  const IsianJam(this.c, this.ubah, {super.key});
  final TextEditingController c;
  final VoidCallback ubah;
  @override
  Widget build(BuildContext context) => _KotakPilih(c.text.isEmpty ? 'Pilih jam' : c.text.replaceAll(':', '.'), Symbols.schedule, c.text.isEmpty, () async {
        final p = c.text.split(':');
        final x = await showTimePicker(context: context, initialTime: TimeOfDay(hour: int.tryParse(p.first) ?? 9, minute: p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0), helpText: 'Pilih jam', cancelText: 'Batal', confirmText: 'Pilih', builder: (ctx, child) => MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!));
        if (x == null) return;
        c.text = '${x.hour.toString().padLeft(2, '0')}:${x.minute.toString().padLeft(2, '0')}';
        ubah();
      }, mono: true);
}

class _KotakPilih extends StatelessWidget {
  const _KotakPilih(this.t, this.i, this.kosong, this.onTap, {this.mono = false});
  final String t;
  final IconData i;
  final bool kosong, mono;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Tap(onTap: onTap, child: Box(constraints: const BoxConstraints(minHeight: 48), radius: 12, color: AppColors.surfaceContainerLowest, border: AppColors.fieldBorder, padding: const EdgeInsets.symmetric(horizontal: 12), child: row([Expanded(child: teks(t, mono ? AppText.mono : AppText.bodyMd, c: kosong ? redup : null, max: 1)), Ic(i, size: 18, color: AppColors.onSurface)])));
}

/// Pembatalan event oleh panitia dan pengembalian dana 100%.
class BatalEvent extends StatefulWidget {
  const BatalEvent(this.id, {super.key});
  final String id;
  @override
  State<BatalEvent> createState() => _BatalEventState();
}

class _BatalEventState extends State<BatalEvent> {
  late int _tab = store.event(widget.id)?.status == 'batal' ? 1 : 0;
  int _a = 0;
  bool _paham = false, _salah = false;
  static const _alasan = ['Izin lokasi tidak terbit / dicabut', 'Cuaca ekstrem / kondisi darurat', 'Kendala teknis fasilitas venue', 'Alasan operasional lainnya'];
  final _p = TextEditingController(text: 'Mohon maaf, event terpaksa dibatalkan. Seluruh biaya sewa booth dikembalikan 100%.');
  final _bukti = <String, String>{};
  @override
  void dispose() {
    _p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = store.event(widget.id)!, batal = e.status == 'batal';
    final lunas = store.daftarEvent(e.id).where((d) => d.tahap == Tahap.lunas || d.cekBayar).toList();
    final ref = store.refundOrg.where((r) => r.s('eventId') == e.id || r.s('eventId').isEmpty).toList();
    final belum = ref.where((r) => !r.b('selesai')).toList(), sudah = ref.where((r) => r.b('selesai')).toList();
    final n = batal ? ref.where((r) => r.s('eventId') == e.id).length : lunas.length;
    final total = batal ? ref.where((r) => r.s('eventId') == e.id).fold(0, (a, r) => a + r.i('nominal')) : lunas.fold(0, (a, d) => a + d.harga);
    final (l, bg, fg) = labelEvent(e);
    return LayarEo(judul: 'Pembatalan & Refund', kembali: '/eo/event/${e.id}', atas: 24, isi: [
      Box(
        radius: 99,
        color: AppColors.surfaceContainerLowest,
        border: AppColors.outlineVariant,
        padding: const EdgeInsets.all(4),
        child: row([
          for (final (i, t) in const ['Batalkan Event', 'Refund Peserta'].indexed)
            Expanded(child: Tap(onTap: () => setState(() => _tab = i), child: AnimatedContainer(duration: const Duration(milliseconds: 240), curve: Curves.easeOutCubic, height: 44, alignment: Alignment.center, decoration: BoxDecoration(color: _tab == i ? AppColors.primary : AppColors.primary.withValues(alpha: 0), borderRadius: BorderRadius.circular(99)), child: teks(t, AppText.labelSm, c: _tab == i ? AppColors.onPrimary : redup)))),
        ], g: 4),
      ),
      ganti('$_tab$batal', _tab == 0
          ? col([
              catatanKotak('Jika panitia membatalkan event, uang sewa booth seluruh UMKM wajib dikembalikan 100% paling lambat 3 hari kerja.', bg: AppColors.errorContainer, fg: AppColors.onErrorContainer, style: AppText.labelSm),
              Kartu([
                row([RoundedImage(e.gambar, width: 48, height: 48, radius: 12), Expanded(child: col([teks(e.nama, AppText.titleMd, max: 1), teks('${e.tanggal} • ${e.alamat}', AppText.labelSm, c: redup)], g: 2, min: true)), Chipi(l, bg: bg, fg: fg)], g: 12, top: true),
                const Hairline(),
                row([
                  for (final (a, b, c) in [('Peserta Sudah Bayar', '$n UMKM', null), ('Total Refund (100%)', rp(total), AppColors.error)])
                    Expanded(child: Box(radius: 12, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.all(10), child: col([teks(a, AppText.labelSm, c: redup), FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: teks(b, AppText.headlineMd, c: c))], g: 2, min: true))),
                ]),
              ]),
              if (!batal)
                Kartu([
                  teks('Alasan Pembatalan Event', AppText.titleMd),
                  kolom('Pilih alasan utama', DesignSelect(options: _alasan, value: _a, fill: AppColors.surfaceContainerLow, onChanged: (v) => setState(() => _a = v))),
                  kolom('Pesan untuk peserta UMKM', Isian(controller: _p, maxLines: 3, fill: AppColors.surfaceContainerLow)),
                  Tap(onTap: () => setState(() => _paham = !_paham), child: row([DesignCheck(_paham), Expanded(child: teks('Saya memahami event akan langsung ditutup dan seluruh uang UMKM dikembalikan 100%.', AppText.labelSm))], g: 10, top: true)),
                  if (_salah && !_paham) teks('Centang pernyataan konfirmasi terlebih dahulu sebelum membatalkan event.', AppText.labelSm, c: AppColors.error),
                  PillButton(label: 'Batalkan Event & Proses Refund', leading: Symbols.event_busy, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.error, onTap: () async {
                    if (!_paham) return setState(() => _salah = true);
                    if (!await tanya(context, 'Batalkan event ini?', '$n UMKM menerima kabar dan uangnya kembali 100%. Tindakan ini tidak bisa diurungkan.', ya: 'Ya, batalkan event', bahaya: true)) return;
                    store.batalkanEvent(e, '${_alasan[_a]}. ${_p.text.trim()}');
                  }),
                ])
              else
                Box(radius: 16, color: AppColors.errorContainer, border: AppColors.error.withValues(alpha: .3), padding: const EdgeInsets.all(16), child: col([row([const Ic(Symbols.check_circle, size: 22, color: AppColors.onErrorContainer), teks('Event Dibatalkan', AppText.titleMd, c: AppColors.onErrorContainer)]), teks('Kabar pembatalan sudah dikirim ke $n UMKM. Transfer dana 100% lalu tandai di tab Refund Peserta.', AppText.bodyMd, c: AppColors.onErrorContainer)], min: true)),
              if (batal) PillButton(label: 'Buka Daftar Refund (${belum.length})', expand: true, minHeight: 44, onTap: () => setState(() => _tab = 1)),
            ], g: 16, min: true)
          : col([
              kotakAwas('UMKM batal sendiri: uang hangus. Refund 100% hanya jika panitia membatalkan event.', icon: Symbols.schedule),
              row([teks('Pengembalian Dana UMKM', AppText.titleMd), Chipi.awas('${sudah.length}/${ref.length} selesai')], jb: true),
              if (belum.isEmpty) const Kosong(Symbols.task_alt, 'Tidak ada refund tertunda', 'Semua dana sudah dikembalikan.'),
              for (final r in belum)
                Kartu([
                  row([Expanded(child: col([teks(r.s('usaha'), AppText.titleMd), teks('${r.s('event')} • Booth ${r.s('booth')}', AppText.labelSm, c: redup)], g: 2, min: true)), Chipi.salah('Kembali 100%')], top: true),
                  Box(radius: 12, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.all(12), child: col([row([teks('Nominal dikembalikan', AppText.labelSm, c: redup), teks(rp(r.i('nominal')), AppText.headlineMd, c: AppColors.primary)], jb: true), teks(r.s('rekening'), AppText.mono)], g: 4, min: true)),
                  pilihBerkas(Symbols.upload_file, _bukti[r.s('daftarId')] == null ? 'Unggah Bukti Refund (opsional)' : 'Bukti terpilih', () async {
                    final f = await pilihFoto(context);
                    if (f.isNotEmpty && mounted) setState(() => _bukti[r.s('daftarId')] = f);
                  }, awal: _bukti[r.s('daftarId')] == null ? null : RoundedImage(_bukti[r.s('daftarId')]!, width: 28, height: 28, radius: 6)),
                  PillButton(label: 'Tandai Sudah Dikembalikan', expand: true, minHeight: 44, onTap: () async {
                    if (await tanya(context, 'Sudah ditransfer?', '${rp(r.i('nominal'))} ke ${r.s('rekening')}', ya: 'Ya, sudah')) store.tandaiRefund(r, _bukti[r.s('daftarId')] ?? '');
                  }),
                ]),
              if (sudah.isNotEmpty)
                col([
                  teks('Sudah Dikembalikan', AppText.titleMd),
                  for (final r in sudah) Kartu([row([Expanded(child: col([teks(r.s('usaha'), AppText.labelLg), teks('${rp(r.i('nominal'))} • ${r.s('tgl')}', AppText.labelSm, c: redup)], g: 0, min: true)), Chipi.sukses('Selesai')])], radius: 12, padding: const EdgeInsets.all(14)),
                ], min: true),
            ], g: 16, min: true)),
    ]);
  }
}

