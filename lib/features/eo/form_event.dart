import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/seed.dart' show panduanContoh, paketStandar;
import '../../util/contact.dart';
import '../../widgets/kit.dart';
import '../../widgets/sk.dart';
import '../umkm/form_daftar.dart' show rapiHarga;
import 'dasar.dart';
import 'profil.dart' show IsianJam, IsianTanggal;

class _Zona {
  _Zona(String n, int j) : nama = TextEditingController(text: n), jml = TextEditingController(text: '$j');
  final TextEditingController nama, jml;
}

class _Paket {
  _Paket(Json p)
      : nama = TextEditingController(text: p.s('nama')),
        harga = TextEditingController(text: p.i('harga') == 0 ? '' : ribuan(p.i('harga'))),
        watt = TextEditingController(text: p.i('watt') == 0 ? '' : '${p.i('watt')}'),
        isi = [...p.ls('isi')],
        ket = p.s('ket'),
        cocok = p.s('cocok');
  final TextEditingController nama, harga, watt;
  final baru = TextEditingController();
  final List<String> isi;
  final String ket, cocok;
  bool get lengkap => nama.text.trim().isNotEmpty && angka(harga.text) > 0 && angka(watt.text) > 0;
  Json get json => {'nama': nama.text.trim(), 'ket': ket, 'cocok': cocok.isEmpty ? 'Alat sampai ${angka(watt.text)} W' : cocok, 'harga': angka(harga.text), 'watt': angka(watt.text), 'isi': isi};
}

/// Buat atau ubah event dalam 4 langkah: Info, Denah, Paket, Ajukan.
class FormEvent extends StatefulWidget {
  const FormEvent({super.key, this.id, this.langkah = 1});
  final String? id;
  final int langkah;
  @override
  State<FormEvent> createState() => _FormEventState();
}

class _FormEventState extends State<FormEvent> {
  static const _kategori = ['Kuliner', 'Kriya', 'Fesyen', 'Minuman', 'Kecantikan', 'Acara'];
  static const _namaKategori = ['Kuliner & Takjil', 'UMKM & Kerajinan', 'Fesyen & Gaya Hidup', 'Kopi & Minuman', 'Kecantikan', 'Bazar Komunitas'];
  late int _l = widget.langkah;
  late final EventB? _lama = widget.id == null ? null : store.event(widget.id!);
  late final Json _d = _lama?.m ?? {...store.drafEvent};
  late final _nama = _c('nama'), _desk = _c('deskripsi'), _mulai = _c('mulai'), _akhir = _c('akhir'), _buka = _c('buka'), _tutup = _c('tutupTgl'), _venue = _c('venue'), _alamat = _c('alamat'), _gerbang = _c('gerbang', 'Gerbang Masuk Utama');
  late final _sk = _c('sk'), _pic = _c('pic', store.akun!.nama), _wa = _c('wa', store.akun!.hp.replaceAll('-', ''));
  late final _jamA = TextEditingController(text: _jam(0)), _jamB = TextEditingController(text: _jam(1));
  late int _kat = _kategori.indexOf(_d.s('kategori')).clamp(0, 5);
  late String _foto = _d.s('gambar'), _izin = _d.s('izin'), _sketsa = _d.s('sketsa');
  late final List<_Zona> _zona = () {
    final e = EventB(_d);
    if (_d.lj('booth').isEmpty) return [_Zona('Zona A — Depan Gerbang', 10), _Zona('Zona B — Tenda Tengah', 10)];
    return [for (final z in e.zona) _Zona(z, e.booth.where((b) => b.zona == z).length)];
  }();
  late final _kap = TextEditingController(text: '${_d.lj('booth').isEmpty ? 20 : _d.lj('booth').length}');
  late List<Json> _booth = _d.lj('booth').isEmpty ? [] : [for (final b in _d.lj('booth')) {...b}];
  late final List<_Paket> _paket = [for (final p in _d.lj('paket').isEmpty ? paketStandar(150000) : _d.lj('paket')) _Paket(p)];
  int _pBuka = 0, _mode = 0;
  String _pilih = '';
  final _kode = TextEditingController();
  String? _salah;
  bool _jadi = false;

  TextEditingController _c(String k, [String awal = '']) => TextEditingController(text: _d.s(k).isEmpty ? awal : _d.s(k));
  String _jam(int i) {
    final p = _d.s('jam').split(' – ');
    return p.length == 2 ? p[i].replaceAll('.', ':') : ['15:30', '21:00'][i];
  }

  @override
  void initState() {
    super.initState();
    if (_booth.isEmpty) _susun();
    _pilih = _booth.first.s('k');
    _kode.text = _pilih;
  }

  @override
  void dispose() {
    for (final c in [_nama, _desk, _mulai, _akhir, _buka, _tutup, _venue, _alamat, _gerbang, _sk, _pic, _wa, _jamA, _jamB, _kap, _kode, for (final z in _zona) ...[z.nama, z.jml], for (final p in _paket) ...[p.nama, p.harga, p.watt, p.baru]]) {
      c.dispose();
    }
    super.dispose();
  }

  // ───────────── Denah ─────────────
  int get _total => _zona.fold(0, (a, z) => a + angka(z.jml.text));
  bool _dipakai(String kode) => _lama != null && store.daftarEvent(_lama.id).any((d) => d.booth == kode && (d.aktif || d.lunas));

  /// Menyusun booth dari daftar zona. Booth lama dipertahankan urutannya.
  void _susun() {
    final hasil = <Json>[];
    for (final (i, z) in _zona.indexed) {
      final h = String.fromCharCode(65 + i), n = angka(z.jml.text).clamp(0, 60), nama = z.nama.text.trim().isEmpty ? 'Zona $h' : z.nama.text.trim();
      final lama = [for (final b in _booth) if (b['zi'] == i || (b['zi'] == null && b.s('z') == nama)) b];
      final awalan = lama.isEmpty ? h : lama.first.s('k').replaceAll(RegExp(r'\d+$'), '');
      final ada = {for (final b in _booth) b.s('k')};
      for (var k = 0; k < n; k++) {
        if (k < lama.length) {
          hasil.add({...lama[k], 'z': nama, 'zi': i});
        } else {
          var no = k + 1;
          while (ada.contains('$awalan$no')) {
            no++;
          }
          ada.add('$awalan$no');
          hasil.add({'k': '$awalan$no', 'z': nama, 's': 'kosong', 'zi': i});
        }
      }
    }
    final hilang = [for (final b in _booth) if (_dipakai(b.s('k')) && !hasil.any((x) => x.s('k') == b.s('k'))) b];
    hasil.addAll(hilang);
    _booth = hasil;
    if (!_booth.any((b) => b.s('k') == _pilih) && _booth.isNotEmpty) {
      _pilih = _booth.first.s('k');
      _kode.text = _pilih;
    }
  }

  void _setKap(String _) => setState(() {});

  // ───────────── Simpan ─────────────
  Json _data() {
    final kota = _alamat.text.split(',').last.trim();
    final nama = _nama.text.trim();
    return {
      'nama': nama, 'kategori': _kategori[_kat], 'deskripsi': _desk.text.trim(), 'mulai': _mulai.text, 'akhir': _akhir.text, 'buka': _buka.text, 'tutupTgl': _tutup.text, //
      'jam': '${_jamA.text.replaceAll(':', '.')} – ${_jamB.text.replaceAll(':', '.')}', 'venue': _venue.text.trim(), 'alamat': _alamat.text.trim(), 'kota': kota, 'daerah': _alamat.text.trim(), 'gerbang': _gerbang.text.trim(),
      'gambar': _foto, 'izin': _izin, 'sketsa': _sketsa, 'sk': _sk.text.trim(), 'pic': _pic.text.trim(), 'wa': _wa.text.trim(),
      'booth': [for (final b in _booth) {'k': b.s('k'), 'z': b.s('z'), 's': b.s('s')}], 'paket': [for (final p in _paket) p.json],
    };
  }

  void _draf() {
    store.simpanDrafEvent(_data());
    showInfo(context, 'Draf event tersimpan.');
  }

  String? _cekInfo() {
    if (_foto.isEmpty) return 'Unggah foto sampul event dulu.';
    if (_nama.text.trim().length < 5) return 'Tulis nama event.';
    if (_desk.text.trim().isEmpty) return 'Tulis deskripsi singkat.';
    final a = DateTime.tryParse(_mulai.text), b = DateTime.tryParse(_akhir.text), c = DateTime.tryParse(_buka.text), d = DateTime.tryParse(_tutup.text);
    if (a == null || b == null) return 'Pilih tanggal mulai dan selesai.';
    if (b.isBefore(a)) return 'Tanggal selesai harus sesudah tanggal mulai.';
    if (c != null && d != null && d.isBefore(c)) return 'Tutup daftar harus sesudah buka daftar.';
    if (d != null && d.isAfter(a)) return 'Tutup daftar paling lambat pada hari event dimulai.';
    if (_venue.text.trim().isEmpty || _alamat.text.trim().isEmpty) return 'Lengkapi nama tempat dan area.';
    return null;
  }

  String? _cekDenah() {
    if (_zona.any((z) => z.nama.text.trim().isEmpty)) return 'Beri nama setiap zona.';
    if (_booth.isEmpty) return 'Tambahkan minimal 1 booth.';
    if (_total > angka(_kap.text)) return 'Jumlah booth ($_total) melebihi kapasitas (${angka(_kap.text)}).';
    return null;
  }

  String? _cekPaket() => _paket.isEmpty ? 'Tambahkan minimal 1 paket.' : (_paket.any((p) => !p.lengkap) ? 'Lengkapi nama, harga, dan daya setiap paket.' : null);
  String? _cekSk() => !RegExp(r'^https?://\S+\.\S+').hasMatch(_sk.text.trim()) ? 'Tempel link dokumen S&K.' : (_pic.text.trim().isEmpty || !RegExp(r'^(0|\+?62)8\d{7,12}$').hasMatch(_wa.text.replaceAll(RegExp(r'[^0-9+]'), '')) ? 'Lengkapi nama dan WhatsApp panitia.' : null);

  void _ke(int l) {
    final s = l <= _l ? null : (_l == 1 ? _cekInfo() : (_l == 2 ? _cekDenah() : _cekPaket()));
    setState(() {
      _salah = s;
      if (s == null) _l = l;
    });
    if (s == null) {
      FocusScope.of(context).unfocus();
      Scrollable.maybeOf(_kunciAtas.currentContext!)?.position.animateTo(0, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);
    }
  }

  bool _sibuk = false;
  final _kunciAtas = GlobalKey();

  Future<void> _ajukan() async {
    if (_sibuk) return;
    final r = GoRouter.of(context);
    final lama = _lama;
    if (lama != null && lama.status == 'tayang') {
      store.ubahEvent(lama, _data());
      showInfo(context, 'Perubahan event tersimpan.');
      r.canPop() ? r.pop() : r.go('/eo/event/${lama.id}');
      return;
    }
    _sibuk = true;
    try {
      final e = await store.ajukanEvent({..._data(), 'panduan': lama?.panduan ?? panduanContoh(_mulai.text, _venue.text.trim())}, ganti: lama?.id);
      if (!mounted) return;
      setState(() => _jadi = true);
      r.pushReplacement('/eo/event/${e.id}/status');
    } on Galat catch (g) {
      _sibuk = false;
      if (mounted) showInfo(context, g.pesan);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_jadi) return const LayarEo(judul: 'Buat / Ubah Event', bunyi: false, isi: []);
    return LayarEo(judul: _lama == null ? 'Buat Event' : 'Ubah Event', kembali: _lama == null ? '/eo' : '/eo/event/${_lama.id}', bunyi: false, isi: [
      Kartu([
        Stack(key: _kunciAtas, children: [
          Langkah(const ['Info', 'Denah', 'Paket', 'Ajukan'], _l, ikon: {for (var i = 1; i < _l; i++) i: Symbols.check}, padding: EdgeInsets.zero, jorok: 10),
          Positioned.fill(child: row([for (var i = 1; i <= 4; i++) Expanded(child: Semantics(button: true, label: 'Langkah $i', child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _ke(i > _l + 1 ? _l + 1 : i))))], g: 0)),
        ]),
      ], padding: const EdgeInsets.all(12)),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        switchInCurve: Curves.easeOutCubic,
        layoutBuilder: (a, b) => Stack(alignment: Alignment.topCenter, children: [...b, ?a]),
        transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(.05, 0), end: Offset.zero).animate(a), child: c)),
        child: KeyedSubtree(key: ValueKey(_l), child: switch (_l) { 1 => _info(), 2 => _denah(), 3 => _langkahPaket(), _ => _langkahAjukan() }),
      ),
    ]);
  }

  void _r([VoidCallback? f]) => setState(() => f?.call());
  Widget _dua(Widget a, Widget b) => row([Expanded(child: a), Expanded(child: b)], top: true);
  Widget _nav(String a, String b, int l) => row([
        Expanded(child: PillButton(label: a, leading: Symbols.arrow_back, iconSize: 18, gap: 6, expand: true, variant: PillVariant.putih, onTap: () => _ke(l - 1))),
        Expanded(child: PillButton(label: b, trailing: Symbols.arrow_forward, iconSize: 18, gap: 6, expand: true, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12), onTap: () => _ke(l + 1))),
      ]);

  // ───────────── Langkah 1 ─────────────
  Future<void> _pilihSampul() async {
    final f = await pilihFoto(context);
    if (f.isNotEmpty && mounted) _r(() => _foto = f);
  }

  Widget _info() => col([
        col([
          Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: row([teks('Foto Sampul Event', AppText.titleMd), teks('Wajib • Rasio 16:9', AppText.labelSm, c: redup)], jb: true)),
          ganti(_foto, _foto.isEmpty
              ? DashedBox(
                  radius: 16,
                  strokeWidth: 2,
                  fill: AppColors.surfaceContainerLowest,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                  child: col([
                    Center(child: kotakIkon(Symbols.add_photo_alternate, r: 99)),
                    teks('Unggah Foto Sampul', AppText.titleMd, a: TextAlign.center),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 30), child: teks('Pilih gambar dari galeri HP untuk sampul event (JPG atau PNG, maks. 5 MB)', AppText.labelSm, c: redup, a: TextAlign.center)),
                    Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                      PillButton(label: 'Pilih Foto', leading: Symbols.cloud_upload, iconSize: 18, minHeight: 44, variant: PillVariant.putih, shadow: AppShadows.sm, onTap: _pilihSampul),
                      PillButton(label: 'Pakai Contoh', minHeight: 44, variant: PillVariant.tonal, onTap: () => _r(() => _foto = Img.malam)),
                    ]),
                  ], g: 6, min: true),
                )
              : Kartu([
                  Stack(children: [AspectRatio(aspectRatio: 16 / 9, child: RoundedImage(_foto, radius: 12)), Positioned(top: 10, left: 10, child: Chipi('Rasio 16:9', bg: AppColors.surfaceContainerLowest, fg: AppColors.onSurface, border: AppColors.outlineVariant, px: 16, py: 8))]),
                  row([Expanded(child: PillButton(label: 'Ganti Foto', leading: Symbols.cloud_upload, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: _pilihSampul)), PillButton(label: 'Hapus', minHeight: 44, variant: PillVariant.putih, textStyle: AppText.labelLg.c(AppColors.error), onTap: () => _r(() => _foto = ''))]),
                ], padding: const EdgeInsets.all(8), gap: 8)),
        ], min: true),
        Kartu([
          judulIkon(Symbols.edit_note, 'Informasi Dasar'),
          kolom('Nama event', Isian(controller: _nama, hint: 'Contoh: Pasar Ramadan Masjid Al-Falah')),
          kolom('Kategori event', DesignSelect(options: _namaKategori, value: _kat, onChanged: (v) => _r(() => _kat = v))),
          kolom('Deskripsi singkat', Isian(controller: _desk, maxLines: 3, hint: 'Ceritakan event ini dalam 1–2 kalimat.')),
        ], gap: 16),
        Kartu([
          judulIkon(Symbols.calendar_month, 'Jadwal & Lokasi'),
          _dua(kolom('Tanggal mulai', IsianTanggal(_mulai, () => _r(() => _akhir.text = _akhir.text.isEmpty ? _mulai.text : _akhir.text))), kolom('Tanggal selesai', IsianTanggal(_akhir, _r))),
          kolom('Jam operasional event (WIB)', _dua(IsianJam(_jamA, _r), IsianJam(_jamB, _r))),
          _dua(kolom('Buka daftar', IsianTanggal(_buka, _r)), kolom('Tutup daftar', IsianTanggal(_tutup, _r))),
          kolom('Nama tempat / venue', Isian(controller: _venue, hint: 'Contoh: Halaman Masjid Al-Falah')),
          kolom('Area / kecamatan & kota', Isian(controller: _alamat, hint: 'Contoh: Laweyan, Surakarta')),
          PillButton(label: 'Cek Lokasi di Maps', leading: Symbols.map, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () => _venue.text.trim().isEmpty ? showInfo(context, 'Isi nama tempatnya dulu.') : bukaPeta(context, '${_venue.text}, ${_alamat.text}')),
        ], gap: 16),
        Kartu([
          judulIkon(Symbols.description, 'Surat Izin Tempat / Lokasi', kanan: Chipi.salah('Wajib')),
          teks('Unggah surat izin tempat / keramaian dengan tanggal dan lokasi yang cocok untuk tinjauan Pemilik Sistem.', AppText.bodyMd, c: redup),
          ganti(_izin, _izin.isEmpty
              ? DashedBox(
                  fill: AppColors.surfaceContainerLow,
                  padding: const EdgeInsets.all(16),
                  child: col([
                    const Center(child: Ic(Symbols.upload_file, size: 28, color: AppColors.primary)),
                    teks('Unggah Surat Izin Tempat', AppText.labelLg, a: TextAlign.center),
                    teks('Foto surat JPG atau PNG • Maks. 5 MB', AppText.labelSm, c: redup, a: TextAlign.center),
                    Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                      PillButton(label: 'Pilih File', leading: Symbols.attach_file, iconSize: 16, gap: 6, minHeight: 44, textStyle: AppText.labelSm, onTap: _pilihIzin),
                      PillButton(label: 'Pakai Contoh Surat', minHeight: 44, textStyle: AppText.labelSm, variant: PillVariant.putih, onTap: () => _r(() => _izin = 'Surat_Izin_Contoh.pdf')),
                    ]),
                  ], g: 6, min: true),
                )
              : Box(
                  radius: 12,
                  color: AppColors.successContainer.withValues(alpha: .5),
                  border: AppColors.success.withValues(alpha: .4),
                  padding: const EdgeInsets.all(12),
                  child: col([
                    row([const Ic(Symbols.task, size: 22, color: AppColors.onSuccessContainer), Expanded(child: col([teks(berkasAsli(_izin) ? 'Surat_Izin_Lokasi.jpg' : _izin, AppText.labelLg, max: 1), teks('Siap ditinjau Pemilik', AppText.labelSm, c: redup)], g: 2, min: true)), Chipi.sukses('Terlampir')], g: 10, top: true),
                    row([Saring('Ganti File', false, _pilihIzin, bg: AppColors.surfaceContainerLowest, icon: Symbols.swap_horiz), Saring('Hapus', false, () => _r(() => _izin = ''), bg: AppColors.surfaceContainerLowest, icon: Symbols.delete)]),
                  ], g: 10, min: true),
                )),
        ], gap: 10),
        if (_salah != null) kotakSalah(_salah!),
        PillButton(label: 'Lanjut ke Denah', trailing: Symbols.arrow_forward, iconSize: 18, expand: true, minHeight: 46, onTap: () => _ke(2)),
      ], g: 16, min: true);

  Future<void> _pilihIzin() async {
    final f = await pilihFoto(context);
    if (f.isNotEmpty && mounted) _r(() => _izin = f);
  }

  // ───────────── Langkah 2 ─────────────
  Widget _denah() {
    final kap = angka(_kap.text), penuh = _total >= kap;
    final b = _booth.where((x) => x.s('k') == _pilih).firstOrNull, pakai = _dipakai(_pilih);
    return col([
      Kartu([
        judulIkon(Symbols.storefront, 'Kapasitas & Denah Lokasi Booth'),
        kolom('Kapasitas booth (maks. total)', Isian(controller: _kap, keyboard: TextInputType.number, style: AppText.mono, onChanged: _setKap), kanan: Chipi('$_total / $kap booth', bg: _total > kap ? AppColors.errorContainer : AppColors.warningContainer, fg: _total > kap ? AppColors.onErrorContainer : AppColors.onWarningContainer, style: AppText.labelSm.mono), bantu: 'Total booth di semua zona tidak bisa melebihi kapasitas ini.'),
        col([
          row([
            teks('Daftar zona denah', AppText.labelLg),
            PillButton(label: 'Tambah Zona', leading: Symbols.add, iconSize: 16, gap: 4, minHeight: 40, textStyle: AppText.labelSm, variant: PillVariant.tonal, onTap: _zona.length >= 6 || penuh ? () => showInfo(context, _zona.length >= 6 ? 'Maksimal 6 zona.' : 'Naikkan kapasitas booth dulu.') : () => _r(() {
                      _zona.add(_Zona('Zona ${String.fromCharCode(65 + _zona.length)}', (kap - _total).clamp(1, 10)));
                      _susun();
                    })),
          ], jb: true),
          for (final (i, z) in _zona.indexed)
            row([
              Expanded(flex: 8, child: Isian(controller: z.nama, onChanged: (_) => _r(_susun))),
              Expanded(flex: 4, child: Isian(controller: z.jml, keyboard: TextInputType.number, style: AppText.mono, akhiran: teks('slot', AppText.labelSm), onChanged: (_) => _r(_susun))),
              if (_zona.length > 1)
                IkonBulat(Symbols.delete, size: 36, icon2: 18, fg: redup, label: 'Hapus zona', onTap: () {
                  if (_booth.any((b) => b.s('z') == z.nama.text.trim() && _dipakai(b.s('k')))) return showInfo(context, 'Zona ini sudah berisi tenant.');
                  _r(() {
                    _booth.removeWhere((b) => b.s('z') == z.nama.text.trim());
                    for (final b in _booth) {
                      b.remove('zi');
                    }
                    _zona.removeAt(i);
                    _susun();
                  });
                }),
            ]),
          teks('Tombol booth (misal A1–A10, B1–B10) dibuat otomatis sesuai jumlah slot tiap zona.', AppText.labelSm, c: redup),
        ], min: true),
        const Hairline(),
        row([teks('Atur Denah Booth', AppText.labelLg), Chipi(_mode == 0 ? 'Per Zona' : 'Dari Sketsa')], jb: true),
        row([
          for (final (i, (ic, t)) in const [(Symbols.grid_view, 'Atur per Zona'), (Symbols.upload_file, 'Unggah Sketsa')].indexed)
            Expanded(child: PillButton(label: t, leading: ic, iconSize: 16, gap: 6, expand: true, minHeight: 46, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10), textStyle: AppText.labelSm, variant: _mode == i ? PillVariant.primary : PillVariant.neutral, onTap: () => _r(() => _mode = i))),
        ]),
        Buka(
          _mode == 1,
          Box(
            radius: 24,
            color: AppColors.surfaceContainerLow,
            border: AppColors.outlineVariant,
            padding: const EdgeInsets.all(12),
            child: col([
              teks('Denah dari Gambar Sketsa', AppText.labelLg),
              teks('Unggah foto denah venue sebagai acuan. Booth dibagi rata ke tiap zona sesuai kapasitas, lalu bisa kamu ubah di bawah.', AppText.bodyMd, c: redup),
              if (_sketsa.isEmpty)
                pilihBerkas(Symbols.upload_file, 'Pilih Gambar Sketsa', () async {
                  final f = await pilihFoto(context);
                  if (f.isNotEmpty && mounted) _r(() => _sketsa = f);
                })
              else ...[
                Tap(onTap: () => lihatGambar(context, _sketsa, judul: 'Sketsa Denah'), child: RoundedImage(_sketsa, height: 160, radius: 12)),
                row([
                  Expanded(child: PillButton(label: 'Ganti', expand: true, minHeight: 44, variant: PillVariant.putih, onTap: () => _r(() => _sketsa = ''))),
                  Expanded(child: PillButton(label: 'Bagi Booth', leading: Symbols.auto_awesome, iconSize: 18, expand: true, minHeight: 44, onTap: () {
                    _r(() {
                      final n = _zona.length;
                      for (final (i, z) in _zona.indexed) {
                        z.jml.text = '${kap ~/ n + (i < kap % n ? 1 : 0)}';
                      }
                      _susun();
                    });
                    showInfo(context, '$kap booth dibagi ke ${_zona.length} zona.');
                  })),
                ]),
              ],
            ], g: 10, min: true),
          ),
        ),
        Wrap(spacing: 16, children: [Denah.legenda('Aktif', AppColors.successContainer, AppColors.success, 9), Denah.legenda('Nonaktif', AppColors.surfaceContainerHighest, null, 9), Denah.legenda('Dipilih', AppColors.primary, null, 9)]),
        row([teks('Daftar Booth per Zona', AppText.labelLg), teks('Ketuk untuk edit', AppText.labelSm)], jb: true),
        for (final z in {for (final x in _booth) x.s('z')})
          Box(
            radius: 16,
            color: AppColors.surfaceContainerLow,
            border: AppColors.outlineVariant,
            padding: const EdgeInsets.all(10),
            child: col([
              row([Expanded(child: teks(z, AppText.labelSm.semibold, max: 1)), teks('${_booth.where((x) => x.s('z') == z).length} booth', AppText.labelSm.mono, c: redup)]),
              GridView.count(
                crossAxisCount: 5,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 7,
                childAspectRatio: 1.28,
                padding: EdgeInsets.zero,
                children: [
                  for (final x in _booth.where((x) => x.s('z') == z))
                    Tap(
                      onTap: () => _r(() {
                        _pilih = x.s('k');
                        _kode.text = _pilih;
                      }),
                      child: Builder(builder: (_) {
                        final p = x.s('k') == _pilih, non = x.s('s') == 'nonaktif';
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: p ? AppColors.primary : (non ? AppColors.surfaceContainerHighest : AppColors.successContainer), borderRadius: BorderRadius.circular(16), border: Border.all(color: p ? AppColors.primary : (non ? AppColors.outlineVariant : AppColors.success))),
                          child: teks(x.s('k'), AppText.labelSm.mono.semibold, c: p ? AppColors.onPrimary : (non ? redup : AppColors.onSuccessContainer)),
                        );
                      }),
                    ),
                ],
              ),
            ], min: true),
          ),
        if (b != null)
          Box(
            radius: 24,
            color: AppColors.surfaceContainerLow,
            border: AppColors.outlineVariant,
            padding: const EdgeInsets.all(14),
            child: col([
              row([Expanded(child: Text.rich(TextSpan(text: 'Booth Terpilih: ', style: AppText.labelLg, children: [TextSpan(text: _pilih, style: AppText.labelLg.c(AppColors.primary))]))), Flexible(child: Chipi(b.s('z')))]),
              row([
                Expanded(
                  child: kolom('Nama / kode booth', Isian(controller: _kode, radius: 16, style: AppText.mono, readOnly: pakai, onChanged: (v) {
                    final k = v.trim().toUpperCase();
                    if (k.isEmpty || _booth.any((x) => x.s('k') == k && x != b)) return;
                    _r(() {
                      b['k'] = k;
                      _pilih = k;
                    });
                  })),
                ),
                Expanded(child: kolom('Status booth', DesignSelect(options: const ['Aktif', 'Nonaktif'], value: b.s('s') == 'nonaktif' ? 1 : 0, radius: 16, onChanged: (v) => pakai ? showInfo(context, 'Booth ini sudah berisi tenant.') : _r(() => b['s'] = v == 1 ? 'nonaktif' : 'kosong')))),
              ], top: true),
              PillButton(label: 'Hapus Booth Ini dari Zona', leading: Symbols.delete, iconSize: 16, gap: 6, expand: true, minHeight: 44, variant: PillVariant.putih, textStyle: AppText.labelSm.c(AppColors.error), onTap: () {
                if (pakai) return showInfo(context, 'Booth ini sudah berisi tenant.');
                if (_booth.length == 1) return showInfo(context, 'Sisakan minimal 1 booth.');
                _r(() {
                  final i = _zona.indexWhere((z) => z.nama.text.trim() == b.s('z'));
                  _booth.remove(b);
                  if (i >= 0) _zona[i].jml.text = '${_booth.where((x) => x.s('z') == b.s('z')).length}';
                  _pilih = _booth.first.s('k');
                  _kode.text = _pilih;
                });
              }),
            ], g: 10, min: true),
          ),
        kolom('Patokan pintu masuk denah', Isian(controller: _gerbang)),
      ], gap: 14),
      if (_salah != null) kotakSalah(_salah!),
      _nav('Info', 'Lanjut ke Paket', 2),
    ], g: 16, min: true);
  }

  // ───────────── Langkah 3 ─────────────
  Widget _langkahPaket() => col([
        Kartu([
          judulIkon(Symbols.shopping_bag, 'Paket Booth & Listrik', kanan: teks('Ketuk untuk ubah', AppText.labelSm)),
          for (final (i, p) in _paket.indexed)
            Box(
              key: ObjectKey(p),
              radius: 12,
              color: AppColors.surfaceContainerLowest,
              border: AppColors.outlineVariant,
              clip: true,
              child: col([
                Tap(
                  onTap: () => _r(() => _pBuka = _pBuka == i ? -1 : i),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: row([
                      Expanded(child: col([teks(p.nama.text.isEmpty ? 'Paket baru' : p.nama.text, AppText.labelLg, max: 1), teks('Rp ${p.harga.text.isEmpty ? '0' : p.harga.text} · ${p.watt.text.isEmpty ? '0' : p.watt.text} W · ${p.isi.length} fasilitas', AppText.bodyMd, c: redup)], g: 0, min: true)),
                      AnimatedRotation(turns: _pBuka == i ? .5 : 0, duration: const Duration(milliseconds: 240), child: const Ic(Symbols.expand_more, size: 20)),
                    ]),
                  ),
                ),
                Buka(
                  _pBuka == i,
                  Box(
                    color: AppColors.surfaceContainerLow,
                    customBorder: const Border(top: BorderSide(color: AppColors.outlineVariant)),
                    padding: const EdgeInsets.all(12),
                    child: col([
                      kolom('Nama paket', Isian(controller: p.nama, hint: 'Bebas, contoh: Paket Kuliner', onChanged: (_) => _r())),
                      _dua(
                        kolom('Harga sewa', Isian(controller: p.harga, keyboard: TextInputType.number, style: AppText.mono, awalan: teks('Rp', AppText.mono, c: redup), onChanged: (_) => _r(() => rapiHarga(p.harga)))),
                        kolom('Daya listrik (W)', Isian(controller: p.watt, keyboard: TextInputType.number, style: AppText.mono, onChanged: (_) => _r())),
                      ),
                      kolom('Fasilitas paket', row([
                        Expanded(child: Isian(controller: p.baru, hint: 'Tambah fasilitas (misal: Banner)')),
                        IkonBulat(Symbols.add, size: 42, bg: AppColors.primaryContainer, fg: AppColors.primary, label: 'Tambah fasilitas', onTap: () {
                          if (p.baru.text.trim().isEmpty) return showInfo(context, 'Tulis nama fasilitasnya dulu.');
                          _r(() {
                            p.isi.add(p.baru.text.trim());
                            p.baru.clear();
                          });
                        }),
                      ])),
                      Wrap(spacing: 8, runSpacing: 6, children: [
                        for (final f in p.isi)
                          Tap(onTap: () => _r(() => p.isi.remove(f)), child: Box(radius: 99, color: AppColors.primaryContainer, padding: const EdgeInsets.fromLTRB(10, 4, 8, 4), child: row([Flexible(child: teks(f, AppText.labelSm, c: AppColors.onPrimaryContainer)), const Ic(Symbols.close, size: 14, color: AppColors.onPrimaryContainer)], g: 6, min: true))),
                      ]),
                      if (_paket.length > 1)
                        PillButton(label: 'Hapus Paket Ini', leading: Symbols.delete, iconSize: 16, gap: 6, expand: true, minHeight: 44, variant: PillVariant.putih, textStyle: AppText.labelSm.c(AppColors.error), onTap: () {
                          if (_lama != null && store.daftarEvent(_lama.id).any((d) => d.aktif && d.paket == p.nama.text)) return showInfo(context, 'Paket ini sudah dipilih tenant.');
                          _r(() {
                            _paket.remove(p);
                            _pBuka = -1;
                          });
                        }),
                    ], g: 10, min: true),
                  ),
                ),
              ], g: 0, min: true),
            ),
          PillButton(label: 'Tambah Paket', leading: Symbols.add, iconSize: 18, gap: 6, expand: true, minHeight: 46, variant: PillVariant.tonal, onTap: () => _r(() {
                _paket.add(_Paket({}));
                _pBuka = _paket.length - 1;
              })),
        ]),
        if (_salah != null) kotakSalah(_salah!),
        _nav('Denah', 'Lanjut ke Ajukan', 3),
      ], g: 16, min: true);

  // ───────────── Langkah 4 ─────────────
  Widget _langkahAjukan() {
    final syarat = [
      ('Info dasar, jadwal, dan lokasi event', _cekInfo(), 1),
      ('Surat izin tempat / lokasi', _izin.isEmpty ? 'Belum diunggah di Langkah 1: Info' : null, 1),
      ('Kapasitas dan denah booth', _cekDenah(), 2),
      ('Paket booth & listrik', _cekPaket(), 3),
      ('Link dokumen S&K dan kontak panitia', _cekSk(), 4),
    ];
    final n = syarat.where((s) => s.$2 == null).length, siap = n == syarat.length, tayang = _lama?.status == 'tayang';
    return col([
      Kartu([
        judulIkon(Symbols.verified_user, 'Aturan Penting (S&K)', kanan: const Chipi('Dokumen PDF')),
        teks('Unggah dokumen S&K ke Google Drive lalu tempel link di sini agar peserta dapat langsung membuka PDF-nya.', AppText.bodyMd, c: redup),
        kolom('Link Google Drive Dokumen S&K (PDF)', Isian(controller: _sk, keyboard: TextInputType.url, hint: 'https://drive.google.com/file/d/...', onChanged: (_) => _r())),
        kotakLembut([
          row([const Ic(Symbols.picture_as_pdf, size: 18, color: AppColors.primary), Expanded(child: teks('Dokumen_S&K_BoothHub.pdf', AppText.labelSm, max: 1))]),
          Wrap(spacing: 8, runSpacing: 8, children: [
            PillButton(label: 'Buka GDrive', leading: Symbols.open_in_new, iconSize: 16, gap: 4, minHeight: 40, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), textStyle: AppText.labelSm, variant: PillVariant.putih, onTap: () => _sk.text.trim().isEmpty ? showInfo(context, 'Tempel link dokumennya dulu.') : bukaTautan(context, _sk.text.trim())),
            PillButton(label: 'Lihat PDF', leading: Symbols.visibility, iconSize: 16, gap: 4, minHeight: 40, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), textStyle: AppText.labelSm, onTap: () => bukaSk(context)),
          ]),
        ]),
      ], gap: 10),
      Kartu([
        judulIkon(Symbols.headset_mic, 'Kontak Panitia'),
        kolom('Nama & jabatan koordinator', Isian(controller: _pic, onChanged: (_) => _r())),
        kolom('Nomor WhatsApp panitia', Isian(controller: _wa, keyboard: TextInputType.phone, style: AppText.mono, hint: '081234567890', onChanged: (_) => _r())),
      ], gap: 16),
      Kartu([
        judulIkon(Symbols.checklist, 'Syarat Pengajuan', kanan: siap ? Chipi.sukses('$n/5 Lengkap') : Chipi.awas('$n/5 Lengkap')),
        for (final (t, s, l) in syarat)
          row([
            Padding(padding: const EdgeInsets.only(top: 3), child: Ic(s == null ? Symbols.check_circle : Symbols.radio_button_unchecked, size: 18, color: s == null ? AppColors.success : AppColors.error)),
            Expanded(child: col([teks(t, AppText.bodyMd), teks(s ?? 'Lengkap', AppText.labelSm, c: s == null ? redup : AppColors.error)], g: 0, min: true)),
            if (s != null && l < 4) PillButton(label: 'Lengkapi', minHeight: 40, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), textStyle: AppText.labelSm, variant: PillVariant.tonal, onTap: () => _ke(l)),
          ], top: true),
      ], gap: 10),
      col([
        PillButton(label: tayang ? 'Simpan Perubahan' : 'Ajukan Event', leading: tayang ? Symbols.check : Symbols.send, iconSize: 18, expand: true, minHeight: 46, onTap: siap ? _ajukan : null),
        teks(siap ? (tayang ? 'Perubahan langsung terlihat oleh UMKM.' : 'Pemilik Sistem mengecek event dalam 1×24 jam sebelum tayang.') : 'Lengkapi semua syarat di atas agar tombol Ajukan aktif.', AppText.labelSm, c: siap ? redup : AppColors.error, a: TextAlign.center),
        row([
          Expanded(child: PillButton(label: 'Paket', leading: Symbols.arrow_back, iconSize: 18, gap: 6, expand: true, minHeight: 46, variant: PillVariant.putih, onTap: () => _ke(3))),
          if (_lama == null) Expanded(child: PillButton(label: 'Simpan Draf', expand: true, minHeight: 46, variant: PillVariant.putih, textStyle: AppText.labelLg.c(AppColors.primary), onTap: _draf)),
        ]),
      ], min: true),
    ], g: 16, min: true);
  }
}
