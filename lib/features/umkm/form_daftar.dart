import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kit.dart';
import '../../widgets/nav.dart';
import '../../widgets/sk.dart';

/// Formulir pendaftaran 3 langkah dengan batas waktu 15 menit.
/// Isian disimpan sebagai draf, jadi tidak hilang bila waktunya habis.
class FormDaftar extends StatefulWidget {
  const FormDaftar(this.id, {super.key});
  final String id;
  @override
  State<FormDaftar> createState() => _FormDaftarState();
}

class _FormDaftarState extends State<FormDaftar> {
  static const _kategori = ['Makanan Berat', 'Snack', 'Minuman', 'Fashion', 'Kriya', 'Aksesoris'];
  late final EventB e = store.event(widget.id)!;
  late final Json d = store.drafDaftar(widget.id);
  final _gulir = ScrollController();
  late final TextEditingController _usaha, _pemilik, _wa;
  late final List<(TextEditingController, TextEditingController)> _produk;
  late final Set<String> _kat;
  late List<String> _alat;
  int _langkah = 1, _paket = 0;
  String? _booth, _salah;
  bool _setuju1 = false, _setuju2 = false, _sibuk = false;

  @override
  void initState() {
    super.initState();
    final a = store.akun!, u = a.usaha;
    if (d.i('batas') <= AppStore.ms) d['batas'] = AppStore.ms + menitForm * 60000;
    _usaha = TextEditingController(text: d.s('usaha').isEmpty ? u.s('nama') : d.s('usaha'));
    _pemilik = TextEditingController(text: d.s('pemilik').isEmpty ? a.nama : d.s('pemilik'));
    _wa = TextEditingController(text: d.s('wa').isEmpty ? (u.s('kontak').isEmpty ? a.hp : u.s('kontak')) : d.s('wa'));
    var p = d.lj('produk').isNotEmpty ? d.lj('produk') : u.lj('produk');
    if (p.isEmpty) p = [{'nama': '', 'harga': 0}];
    _produk = [for (final x in p) (TextEditingController(text: x.s('nama')), TextEditingController(text: x.i('harga') == 0 ? '' : ribuan(x.i('harga'))))];
    _kat = (d.ls('kategori').isNotEmpty ? d.ls('kategori') : _tebakKategori(u)).toSet();
    _alat = d['alat'] != null ? d.ls('alat') : (u.ls('alat').isNotEmpty ? u.ls('alat') : tebakAlat(u.s('kategori')));
    _paket = d['paket'] != null && d.i('paket') < e.paket.length ? d.i('paket') : _indeksSaran;
    _booth = d['booth'] as String?;
    if (_booth != null && !_kosong(_booth!)) _booth = null;
  }

  List<String> _tebakKategori(Json u) {
    final k = u.s('kategori').toLowerCase();
    if (u.lj('produk').isEmpty) return [];
    return [if (k.contains('berat')) 'Makanan Berat', if (k.contains('jajanan')) 'Snack', if (k.contains('minuman') || u.lj('produk').any((p) => p.s('nama').toLowerCase().startsWith('teh'))) 'Minuman', if (k.contains('fesyen')) 'Fashion'];
  }

  int get _indeksSaran {
    final s = saranPaket(totalWatt(_alat), e.paket);
    return s == null ? e.paket.length - 1 : e.paket.indexWhere((p) => p.nama == s.nama);
  }

  bool _kosong(String k) => e.booth.any((b) => b.kode == k && store.statusBooth(e, b) == StatusBooth.kosong);

  void _simpanDraf() {
    d
      ..['usaha'] = _usaha.text
      ..['pemilik'] = _pemilik.text
      ..['wa'] = _wa.text
      ..['kategori'] = _kat.toList()
      ..['alat'] = _alat
      ..['paket'] = _paket
      ..['booth'] = _booth
      ..['produk'] = <Json>[for (final (n, h) in _produk) {'nama': n.text, 'harga': angka(h.text)}];
    store.ubah();
  }

  @override
  void dispose() {
    _gulir.dispose();
    for (final c in [_usaha, _pemilik, _wa, for (final (a, b) in _produk) ...[a, b]]) {
      c.dispose();
    }
    super.dispose();
  }

  void _ke(int n) {
    setState(() {
      _langkah = n;
      _salah = null;
    });
    if (_gulir.hasClients) _gulir.jumpTo(0);
  }

  void _kembali() {
    if (_langkah > 1) return _ke(_langkah - 1);
    _simpanDraf();
    balik(context, '/event/${e.id}');
  }

  void _lanjut1() {
    final terisi = [for (final (n, h) in _produk) if (n.text.trim().isNotEmpty && angka(h.text) > 0) n];
    final s = _usaha.text.trim().isEmpty || _pemilik.text.trim().isEmpty
        ? 'Isi nama usaha dan nama pemilik.'
        : !RegExp(r'^(08|628|8)\d{7,12}$').hasMatch(_wa.text.replaceAll(RegExp(r'[^0-9]'), ''))
            ? 'Nomor WhatsApp harus diawali 08 dan berisi 10–14 angka.'
            : _kat.isEmpty
                ? 'Pilih minimal 1 kategori jualan.'
                : terisi.isEmpty
                    ? 'Tulis minimal 1 produk beserta harganya.'
                    : null;
    if (s != null) return setState(() => _salah = s);
    _simpanDraf();
    // Usaha baru: isi profil sekalian supaya pendaftaran berikutnya cepat.
    final u = {...store.akun!.usaha}, baru = u.s('nama').isEmpty || u.lj('produk').isEmpty;
    if (u.s('nama').isEmpty) {
      u['nama'] = _usaha.text.trim();
      u['kategori'] = _kat.contains('Makanan Berat') ? 'Kuliner Berat (Nasi / Lauk)' : _kat.contains('Snack') ? 'Jajanan & Kue Tradisional' : _kat.contains('Minuman') ? 'Minuman Segar' : 'Fesyen & Kriya';
      if (u.ls('alat').isEmpty) {
        _alat = tebakAlat(u.s('kategori'));
        _paket = _indeksSaran;
      }
    }
    if (u.lj('produk').isEmpty) u['produk'] = <Json>[for (final (n, h) in _produk) if (n.text.trim().isNotEmpty) {'nama': n.text.trim(), 'harga': angka(h.text), 'deskripsi': '', 'foto': ''}];
    if (baru) store.ubahAkun({'usaha': u});
    _ke(2);
  }

  Future<void> _kirim() async {
    if (_booth == null) return setState(() => _salah = 'Pilih booth dulu di denah.');
    if (!_setuju1 || !_setuju2) return showInfo(context, 'Centang kedua persetujuan dulu.');
    setState(() => _sibuk = true);
    _simpanDraf();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    try {
      final p = e.paket[_paket];
      final r = await store.kirimDaftar(
        e: e,
        usaha: _usaha.text.trim(),
        jenis: _kat.join(', '),
        hp: _wa.text.trim(),
        produk: [for (final (n, h) in _produk) if (n.text.trim().isNotEmpty) '${n.text.trim()} ${rp(angka(h.text))}'].join(', '),
        paket: p,
        booth: e.booth.firstWhere((b) => b.kode == _booth),
        foto: [for (final x in store.akun!.usaha.lj('produk')) if (x.s('foto').isNotEmpty) x.s('foto')],
        alat: _alat,
      );
      if (mounted) context.go('/status/${r.id}');
    } on Galat catch (g) {
      if (!mounted) return;
      setState(() {
        _sibuk = false;
        _salah = g.pesan;
        if (_booth != null && !_kosong(_booth!)) _booth = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (sudah, _) {
          if (!sudah) _kembali();
        },
        child: MobilePage(
          controller: _gulir,
          fillHeight: false,
          topBar: Kepala(
            const ['Data usaha', 'Pendaftaran event', 'Pilih booth & kirim'][_langkah - 1],
            putih: true,
            kotak: true,
            kembali: _kembali,
            bawah: col([
              Langkah(['Profil Usaha', 'Pilih Paket', _langkah == 3 ? 'Pilih Booth & Kirim' : 'Pilih Booth & Bayar'], _langkah, lebarAkhir: 96),
              Box(
                color: AppColors.surfaceContainerLow.withValues(alpha: .6),
                customBorder: const Border(top: BorderSide(color: AppColors.outlineVariant)),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: HitungMundur(
                  batas: d.i('batas'),
                  habis: () {
                    if (_sibuk) return;
                    _simpanDraf();
                    d['booth'] = null;
                    context.go('/sesi-berakhir/${e.id}');
                  },
                  builder: (_, s) => col([
                    row([
                      Ic(Symbols.timer, size: 16, color: s.inMinutes < 3 ? AppColors.error : AppColors.primary),
                      Expanded(child: teks('Batas waktu pengisian form', AppText.labelSm, c: redup)),
                      teks(mmss(s), AppText.labelLg.mono, c: s.inMinutes < 3 ? AppColors.error : AppColors.primary),
                    ], g: 6),
                    Batang(s.inSeconds / (menitForm * 60), tinggi: 6, warna: s.inMinutes < 3 ? AppColors.error : AppColors.primary),
                  ], g: 6, min: true),
                ),
              ),
            ], g: 0, min: true),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: col([
              Box(
                radius: 24,
                color: AppColors.surfaceContainerLowest,
                border: AppColors.outlineVariant,
                padding: const EdgeInsets.all(12),
                child: row([
                  RoundedImage(e.gambar, width: 56, height: 56, radius: 16),
                  Expanded(child: col([teks(_langkah == 1 ? 'Event Dipilih' : (_langkah == 2 ? 'Event Dipilih • ${_usaha.text}' : '${_usaha.text} • ${e.paket[_paket].singkat}'), AppText.labelSm, c: redup, max: 1), teks(e.nama, AppText.titleMd, max: 1), teks('${e.tanggal} • ${e.alamat}', AppText.bodyMd, c: redup, max: 1)], g: 0, min: true)),
                ], g: 12),
              ),
              ganti(_langkah, switch (_langkah) { 1 => _satu(), 2 => _dua(), _ => _tiga() }),
            ], g: 20, min: true),
          ),
        ),
      );

  Widget _satu() => col([
        Box(
          radius: 24,
          color: AppColors.primaryContainer.withValues(alpha: .4),
          border: AppColors.primary.withValues(alpha: .3),
          padding: const EdgeInsets.all(14),
          child: row([
            const IkonBulat(Symbols.account_circle, bg: AppColors.primary, fg: AppColors.onPrimary),
            Expanded(child: col([teks('Akun Pemilik Terhubung', AppText.labelSm, c: AppColors.primary), teks('${store.akun!.nama}${_usaha.text.isEmpty ? '' : ' • ${_usaha.text}'}', AppText.labelLg, max: 1)], g: 0, min: true)),
            PillButton(label: 'Ubah Profil', minHeight: 40, textStyle: AppText.labelSm.c(AppColors.primary), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), variant: PillVariant.putih, onTap: () {
              _simpanDraf();
              context.push('/profil-usaha');
            }),
          ]),
        ),
        kolom('Nama usaha', Isian(controller: _usaha, radius: 24, hint: 'Contoh: Pecel Lele Mbak Yuni', onChanged: (_) => setState(() {})), wajib: true),
        kolom('Nama pemilik', Isian(controller: _pemilik, radius: 24, hint: 'Nama lengkap pemilik atau penjaga stand'), wajib: true),
        kolom('Nomor WhatsApp', row([
          Box(radius: 24, border: AppColors.outlineVariant, color: AppColors.surfaceContainerLowest, height: 48, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 14), child: teks('ID +62', AppText.bodyMd, c: redup)),
          Expanded(child: Isian(controller: _wa, radius: 24, hint: '08...', keyboard: TextInputType.phone)),
        ]), wajib: true),
        kolom(
          'Kategori jualan',
          Wrap(spacing: 8, runSpacing: 8, children: [for (final k in _kategori) Saring(k, _kat.contains(k), () => setState(() => _kat.contains(k) ? _kat.remove(k) : _kat.add(k)), icon: _kat.contains(k) ? Symbols.check : null, bg: AppColors.surfaceContainerLowest, minHeight: 44, px: 20)]),
          wajib: true,
          kanan: teks(_kat.isEmpty ? 'Bisa lebih dari 1' : '${_kat.length} dipilih', AppText.labelSm, c: AppColors.primary),
        ),
        kolom(
          'Produk utama yang dijual',
          col([
            for (var i = 0; i < _produk.length; i++)
              Reveal2(
                key: ObjectKey(_produk[i].$1),
                child: row([
                  Expanded(child: Isian(controller: _produk[i].$1, radius: 24, hint: 'Nama produk')),
                  SizedBox(width: 112, child: Isian(controller: _produk[i].$2, radius: 24, hint: 'Harga', keyboard: TextInputType.number, awalan: teks('Rp', AppText.labelSm, c: redup), onChanged: (v) => _rapiHarga(_produk[i].$2))),
                  IkonBulat(Symbols.delete, size: 44, icon2: 18, radius: 24, fg: redup, label: 'Hapus produk', onTap: () {
                    if (_produk.length == 1) return showInfo(context, 'Minimal 1 produk.');
                    setState(() => _produk.removeAt(i));
                  }),
                ]),
              ),
            Tap(
              onTap: () => setState(() => _produk.add((TextEditingController(), TextEditingController()))),
              child: DashedBox(radius: 24, color: AppColors.primary.withValues(alpha: .4), fill: AppColors.primaryContainer.withValues(alpha: .5), padding: const EdgeInsets.symmetric(vertical: 11), child: row([const Ic(Symbols.add, size: 18, color: AppColors.primary), teks('Tambah Produk', AppText.labelSm, c: AppColors.primary)], g: 6, tengah: true)),
            ),
            teks('Cukup tuliskan menu/produk andalan beserta harganya, foto produk bisa menyusul nanti.', AppText.labelSm, c: redup),
          ], min: true),
          wajib: true,
          kanan: teks('Nama & harga', AppText.labelSm, c: redup),
        ),
        if (_salah != null) kotakSalah(_salah!),
        PillButton(label: 'Simpan & Lanjut Pilih Paket', trailing: Symbols.arrow_forward, iconSize: 18, expand: true, onTap: _lanjut1),
      ], g: 14, min: true);

  void _pilihAlat() => bukaLembar<void>(context, judul: 'Alat listrik yang dibawa', ikon: Symbols.bolt, isi: (c, set) => [
        teks('Centang alat yang akan kamu pakai di booth. Paketnya ikut menyesuaikan.', AppText.bodyMd, c: redup),
        for (final a in daftarAlat.entries)
          Tap(
            onTap: () {
              set(() => _alat.contains(a.key) ? _alat = [for (final x in _alat) if (x != a.key) x] : _alat = [..._alat, a.key]);
              setState(() => _paket = _indeksSaran);
            },
            child: Box(radius: 12, border: AppColors.outlineVariant, color: AppColors.surfaceContainerLow, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: row([DesignCheck(_alat.contains(a.key)), Expanded(child: teks(a.key, AppText.bodyMd)), teks('${a.value} W', AppText.labelSm, c: AppColors.primary)], g: 10)),
          ),
        PillButton(label: 'Pakai ${totalWatt(_alat)} W', expand: true, onTap: () {
          store.akun!.usaha['alat'] = _alat;
          _simpanDraf();
          Navigator.pop(c);
        }),
      ], gap: 8);

  Widget _dua() {
    final w = totalWatt(_alat), s = saranPaket(w, e.paket), si = _indeksSaran, p = e.paket[_paket];
    final hemat = s != null && si + 1 < e.paket.length ? e.paket[si + 1].harga - s.harga : 0;
    return col([
      Box(
        radius: 24,
        color: AppColors.surfaceContainerLowest,
        border: AppColors.primary.withValues(alpha: .35),
        shadow: AppShadows.sm,
        padding: const EdgeInsets.all(14),
        child: col([
          row([
            const Box(width: 28, height: 28, radius: 10, color: AppColors.primaryContainer, alignment: Alignment.center, child: Ic(Symbols.auto_awesome, size: 16, color: AppColors.primary)),
            Expanded(child: teks('Rekomendasi Paket untuk Usahamu', AppText.labelSm.semibold, c: AppColors.primary, max: 1)),
            Chipi('$w W', style: AppText.labelSm.mono),
          ]),
          Box(
            radius: 14,
            color: AppColors.surfaceContainerLow,
            border: AppColors.outlineVariant,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: col([
              row([teks('Jenis usaha', AppText.labelSm, c: redup), Flexible(child: teks(_kat.join(', '), AppText.labelSm.semibold, a: TextAlign.right))], jb: true),
              row([teks('Alat dibawa', AppText.labelSm, c: redup), Expanded(child: teks(_alat.isEmpty ? 'Tidak ada' : [for (final a in _alat) '${a.split(' / ').first} (${daftarAlat[a]} W)'].join(' + '), AppText.labelSm.semibold, a: TextAlign.right))], top: true),
              Align(alignment: Alignment.centerRight, child: Tap(onTap: _pilihAlat, child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: row([const Ic(Symbols.edit, size: 14, color: AppColors.primary), teks(_alat.isEmpty ? 'Isi alat' : 'Ubah alat', AppText.labelSm, c: AppColors.primary)], g: 4, min: true)))),
            ], g: 4, min: true),
          ),
          s == null
              ? teksTebal('Total daya alatmu *$w W*, lebih besar dari semua paket. Kurangi alat atau tanyakan panitia.', AppText.bodyMd.c(AppColors.onErrorContainer))
              : teksTebal('Total daya alatmu *$w W*, paling pas memakai *${s.singkat}*${hemat > 0 ? ' dan lebih hemat ${rp(hemat)}' : ''}.', AppText.bodyMd.c(redup), tebal: AppColors.primary),
        ], g: 10, min: true),
      ),
      col([
        col([teks('Pilih Paket Pendaftaran', AppText.labelLg), teks('Paket disusun oleh panitia (bisa berbeda tiap event)', AppText.labelSm, c: redup)], g: 0, min: true),
        for (var i = 0; i < e.paket.length; i++) _kartuPaket(i, i == si && s != null),
      ], g: 12, min: true),
      Buka(p.watt < w || (s != null && p.watt > s.watt && p.watt > w * 1.5), p.watt < w ? kotakSalah('Daya paket ini kurang untuk alatmu ($w W). Listrik bisa turun saat berjualan.') : kotakAwas('Alatmu hanya butuh $w W. ${s?.nama ?? ''} sudah cukup dan lebih murah.')),
      Box(radius: 24, color: AppColors.surfaceContainerLowest, border: AppColors.outlineVariant, padding: const EdgeInsets.all(14), child: row([teks('Total biaya paket dipilih', AppText.bodyMd, c: redup), teks(rp(p.harga), AppText.titleMd, c: AppColors.primary)], jb: true)),
      row([
        Expanded(child: PillButton(label: 'Kembali', expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () => _ke(1))),
        Expanded(child: PillButton(label: 'Pilih Booth', trailing: Symbols.arrow_forward, iconSize: 18, gap: 6, expand: true, minHeight: 44, onTap: () {
          _simpanDraf();
          _ke(3);
        })),
      ], g: 12),
    ], g: 16, min: true);
  }

  Widget _kartuPaket(int i, bool saran) {
    final p = e.paket[i], on = i == _paket;
    return Tap(
      onTap: () => setState(() => _paket = i),
      child: Stack(clipBehavior: Clip.none, children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          padding: EdgeInsets.fromLTRB(14, saran ? 18 : 14, 14, 14),
          decoration: BoxDecoration(color: on ? Color.alphaBlend(AppColors.primaryContainer.withValues(alpha: .4), AppColors.surfaceContainerLowest) : AppColors.surfaceContainerLowest, borderRadius: BorderRadius.circular(24), border: Border.all(color: on ? AppColors.primary : AppColors.outlineVariant)),
          child: col([
            row([
              Padding(padding: const EdgeInsets.only(top: 1), child: DesignRadio(selected: on)),
              Expanded(
                child: col([
                  teks(p.judul, AppText.labelLg),
                  row([const Ic(Symbols.bolt, size: 14, color: AppColors.primary), teks('${p.watt} W', AppText.bodyMd, c: redup)], g: 6),
                  if (p.cocok.isNotEmpty) row([Padding(padding: const EdgeInsets.only(top: 5), child: Ic(p.watt < 100 ? Symbols.light : (p.watt < 500 ? Symbols.kitchen : Symbols.coffee_maker), size: 14, color: AppColors.primary)), Expanded(child: teks(p.cocok, AppText.bodyMd, c: redup))], g: 6, top: true),
                ], g: 2, min: true),
              ),
              teks(rp(p.harga), AppText.titleMd, c: on ? AppColors.primary : AppColors.onSurface),
            ], top: true, g: 12),
            Lipat(child: isiPaket(p, judul: 'Isi Paket Lengkap:')),
          ], g: 10, min: true),
        ),
        if (saran) const Positioned(top: -10, right: 12, child: Chipi('Direkomendasikan', icon: Symbols.auto_awesome, iconSize: 12, bg: AppColors.primary, fg: AppColors.onPrimary)),
      ]),
    );
  }

  void _pilihBooth(Booth b, StatusBooth s) => bukaLembar<void>(context, isi: (c, _) => [
        row([
          Expanded(
            child: col([
              row([teks('Booth ${b.kode}', AppText.headlineMd), switch (s) { StatusBooth.kosong => Chipi.sukses('Kosong'), StatusBooth.ditahan => Chipi.awas('Ditahan'), _ => Chipi.netral('Terisi') }]),
              teks(b.zona, AppText.bodyMd, c: redup),
            ], g: 4, min: true),
          ),
          IkonBulat(Symbols.close, label: 'Tutup', onTap: () => Navigator.pop(c)),
        ], g: 12, top: true),
        if (s == StatusBooth.kosong)
          PillButton(label: 'Pilih Booth Ini', expand: true, onTap: () {
            setState(() {
              _booth = b.kode;
              _salah = null;
            });
            Navigator.pop(c);
          })
        else
          teks(s == StatusBooth.ditahan ? 'Booth ini sedang ditahan UMKM lain. Kalau tidak jadi dibayar, booth akan kosong lagi.' : 'Booth ini sudah terisi. Pilih booth hijau.', AppText.bodyMd, c: redup),
      ]);

  Widget _tiga() {
    final p = e.paket[_paket], b = e.booth.where((x) => x.kode == _booth).firstOrNull, siap = _setuju1 && _setuju2 && b != null;
    return col([
      Kartu([
        row([teks('Pilih Lokasi Booth', AppText.labelLg), teks('Ketuk booth hijau', AppText.labelSm, c: AppColors.primary)], jb: true),
        Denah(e, dipilih: _booth, onTap: _pilihBooth),
        Box(
          radius: 16,
          color: AppColors.primaryContainer.withValues(alpha: .6),
          border: AppColors.primary.withValues(alpha: .3),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: row([
            Expanded(child: col([teks('Kode booth terpilih', AppText.labelSm, c: redup), teks(b == null ? 'Belum ada booth dipilih' : 'Booth ${b.kode} • ${b.zona}', AppText.labelLg, c: AppColors.primary, max: 1)], g: 0, min: true)),
            if (b != null) Reveal2(key: ValueKey(b.kode), child: Box(radius: 99, color: AppColors.primary, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10), child: teks(b.kode, AppText.mono.semibold, c: AppColors.onPrimary))),
          ]),
        ),
      ], radius: 24, padding: const EdgeInsets.all(14)),
      Kartu([
        row([const Ic(Symbols.receipt_long, size: 20, color: AppColors.primary), Expanded(child: teks('Ringkasan Tagihan', AppText.titleMd)), const Chipi('Bayar Setelah ACC')], g: 6),
        const Hairline(),
        info('${p.nama} • ${b == null ? 'Booth belum dipilih' : 'Booth ${b.kode}'}', rp(p.harga)),
        row([teks('Estimasi Tagihan', AppText.labelLg), teks(rp(p.harga), AppText.titleMd, c: AppColors.primary)], jb: true),
        kotakAwas('Kamu belum perlu membayar sekarang. Setelah pendaftaran diperiksa & dikonfirmasi panitia, tagihan akan dikirim ke menu *Riwayat Pendaftaran* & *Notifikasi*.'),
      ], radius: 24),
      col([
        CheckLine(value: _setuju1, onChanged: (v) => setState(() => _setuju1 = v), child: teks('Saya menyetujui seluruh syarat dan ketentuan yang berlaku.', AppText.bodyMd)),
        CheckLine(value: _setuju2, onChanged: (v) => setState(() => _setuju2 = v), child: teks('Saya memahami bahwa jika pendaftaran dibatalkan sebelum membayar, slot booth dilepas; setelah pembayaran dilakukan, dana tidak dapat dikembalikan.', AppText.bodyMd)),
        Align(alignment: Alignment.centerLeft, child: Tap(onTap: () => bukaSk(context), child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: teks('Baca Syarat & Ketentuan', AppText.labelSm, c: AppColors.primary)))),
        Buka(!siap, teks(b == null ? 'Pilih booth dan centang kedua persetujuan untuk mengirim pendaftaran.' : 'Centang kedua persetujuan di atas untuk mengirim pendaftaran.', AppText.labelSm, c: redup)),
      ], g: 4, min: true),
      if (_salah != null) kotakSalah(_salah!),
      col([
        PillButton(label: _sibuk ? 'Mengirim...' : 'Kirim Pendaftaran', expand: true, variant: siap ? PillVariant.primary : PillVariant.neutral, onTap: _sibuk ? null : _kirim),
        PillButton(label: 'Kembali ke Pilih Paket', expand: true, minHeight: 44, variant: PillVariant.neutral, onTap: () => _ke(2)),
      ], g: 10, min: true),
    ], g: 16, min: true);
  }
}

/// Menulis titik ribuan saat harga diketik.
void rapiHarga(TextEditingController c) {
  final n = angka(c.text), t = n == 0 ? '' : ribuan(n);
  if (t != c.text) c.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
}

void _rapiHarga(TextEditingController c) => rapiHarga(c);

class SesiBerakhir extends StatelessWidget {
  const SesiBerakhir(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) {
    final e = store.event(id)!, d = store.drafDaftar(id);
    final p = d['paket'] == null ? null : e.paket[d.i('paket').clamp(0, e.paket.length - 1)];
    return MobilePage(
      topBar: kepalaStatus(context, 'Sesi Berakhir', () => context.go('/event/$id')),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: col(staggered([
          kartuStatus(Symbols.hourglass_disabled, 'Sesi Kedaluwarsa', 'Sesi Pengisian Sudah Berakhir', 'Batas waktu pengisian formulir selama *15 menit* telah habis sebelum pendaftaran diselesaikan.', AppColors.error, AppColors.errorContainer, AppColors.onErrorContainer),
          Kartu([
            barisEvent(e, '${e.tanggal} • ${e.alamat}'),
            const Hairline(),
            row([teks('Status Isian', AppText.bodyMd, c: redup), const Chipi('Draft Tersimpan', icon: Symbols.bookmark_added)], jb: true),
            info('Data Tersimpan', p == null ? 'Profil usaha' : 'Profil & ${p.singkat}'),
            info('Slot Booth', 'Dilepas kembali', vs: AppText.labelSm, warna: redup),
          ], radius: 24),
          catatanKotak('Isian formulir Anda otomatis tersimpan sebagai *Draft*. Kembali ke detail event untuk melanjutkan tanpa mengisi ulang, cukup pilih ulang booth.', bg: AppColors.surfaceContainerLow, fg: redup, border: AppColors.outlineVariant),
          PillButton(label: 'Kembali ke Detail Event', leading: Symbols.arrow_back, iconSize: 18, expand: true, onTap: () => context.go('/event/$id')),
        ]), g: 16, min: true),
      ),
    );
  }
}

/// Kepala putih dengan tombol tutup dan judul di tengah.
Widget kepalaStatus(BuildContext context, String t, VoidCallback tutup) => Box(
      color: AppColors.surfaceContainerLowest,
      customBorder: const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: row([IkonBulat(Symbols.close, bg: AppColors.surfaceContainerLowest, border: AppColors.outlineVariant, onTap: tutup, label: 'Tutup'), Expanded(child: teks(t, AppText.titleMd, a: TextAlign.center)), const SizedBox(width: 40)]),
    );

/// Kartu status besar di atas halaman status.
Widget kartuStatus(IconData i, String label, String judul, String isi, Color garis, Color bg, Color fg, {Widget? bawah}) => Kartu([
      Center(child: TweenAnimationBuilder<double>(tween: Tween(begin: .6, end: 1), duration: const Duration(milliseconds: 600), curve: Curves.elasticOut, builder: (_, v, c) => Transform.scale(scale: v, child: c), child: Box(width: 56, height: 56, radius: 99, color: bg, alignment: Alignment.center, child: Ic(i, size: 28, color: fg)))),
      Center(child: Box(radius: 99, color: bg, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12), child: teks(label.toUpperCase(), AppText.labelSm.trackingWide, c: fg))),
      col([teks(judul, AppText.headlineMd, a: TextAlign.center), teksTebal(isi, AppText.bodyMd.c(redup), a: TextAlign.center, tebal: AppColors.onSurface)], g: 6, min: true),
      ?bawah,
    ], radius: 24, border: garis, padding: const EdgeInsets.all(24));

Widget barisEvent(EventB e, String sub) => row([RoundedImage(e.gambar, width: 56, height: 56, radius: 16), Expanded(child: col([teks(e.nama, AppText.titleMd, max: 1), teks(sub, AppText.bodyMd, c: redup, max: 1)], g: 2, min: true))], g: 12);
