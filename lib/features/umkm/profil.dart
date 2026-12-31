import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kit.dart';
import '../../widgets/nav.dart';
import 'detail_event.dart';
import 'form_daftar.dart' show rapiHarga;
import 'riwayat.dart';

/// Baris menu di dalam kartu (Profil).
Widget menuProfil(IconData i, String j, {String? sub, VoidCallback? onTap, Widget? kanan, Color warna = AppColors.primary}) => Tap(
      onTap: onTap,
      child: Box(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: row([
          Ic(i, size: 22, color: warna),
          Expanded(child: col([teks(j, AppText.labelLg), if (sub != null) teks(sub, AppText.labelSm, c: redup, max: 1)], g: 0, min: true)),
          kanan ?? const Ic(Symbols.chevron_right, size: 20, color: redup),
        ], g: 12),
      ),
    );

/// Kartu berisi baris-baris dengan garis pemisah.
Widget kartuBaris(List<Widget> isi, {String? judul, double radius = 16}) => Box(
      radius: radius,
      color: AppColors.surfaceContainerLowest,
      border: AppColors.outlineVariant,
      clip: true,
      child: col([
        if (judul != null) ...[Box(color: AppColors.surfaceContainerLow, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: teks(judul, AppText.titleMd)), const Hairline()],
        for (var i = 0; i < isi.length; i++) ...[if (i > 0) const Hairline(), isi[i]],
      ], g: 0, min: true),
    );

Future<void> gantiSandi(BuildContext context) {
  final a = TextEditingController(), b = TextEditingController();
  String? s;
  var sibuk = false;
  return bukaLembar<void>(context, judul: 'Ganti Kata Sandi', ikon: Symbols.lock, isi: (c, set) => [
        kolom('Kata sandi sekarang', Isian(controller: a, obscure: true)),
        kolom('Kata sandi baru', Isian(controller: b, obscure: true, hint: 'Minimal $minSandi karakter')),
        if (s != null) kotakSalah(s!),
        PillButton(label: sibuk ? 'Menyimpan...' : 'Simpan', expand: true, onTap: () async {
          if (sibuk) return;
          if (b.text.length < minSandi) return set(() => s = 'Kata sandi baru minimal $minSandi karakter.');
          if (b.text == a.text) return set(() => s = 'Kata sandi baru harus berbeda dari yang lama.');
          set(() => sibuk = true);
          final g = await store.gantiSandiSaya(a.text, b.text);
          if (!c.mounted) return;
          if (g != null) {
            return set(() {
              s = g;
              sibuk = false;
            });
          }
          Navigator.pop(c);
          if (context.mounted) showInfo(context, 'Kata sandi sudah diganti.');
        }),
      ]);
}

/// Keluar akun, sama untuk semua peran: selalu kembali ke halaman masuk.
/// UMKM langsung keluar, panitia dan pemilik ditanya dulu.
Future<void> keluarAkun(BuildContext context, {bool langsung = false}) async {
  final r = GoRouter.of(context);
  if (langsung || await tanya(context, 'Keluar dari akun?', 'Kamu bisa masuk lagi kapan saja.', ya: 'Ya, keluar', ikon: Symbols.logout)) {
    store.keluar();
    r.go('/masuk');
  }
}

/// Foto bulat dengan tombol kamera.
Widget fotoProfil(BuildContext context, {double size = 96, String? foto, required ValueChanged<String> ubah}) => SizedBox(
      width: size,
      height: size,
      child: Stack(clipBehavior: Clip.none, children: [
        Box(radius: 99, border: AppColors.primaryContainer, borderWidth: 2, child: foto == null || foto.isEmpty ? avatar(store.akun, size: size - 4) : RoundedImage(foto, width: size - 4, height: size - 4, radius: 999)),
        Positioned(
          bottom: 0,
          right: -2,
          child: IkonBulat(Symbols.photo_camera, bg: AppColors.primary, fg: AppColors.onPrimary, icon2: 16, border: AppColors.surfaceContainerLowest, label: 'Ganti foto', onTap: () async {
            final f = await pilihFoto(context, maks: 500);
            if (f.isNotEmpty) ubah(f);
          }),
        ),
      ]),
    );

class ProfilUmkm extends StatelessWidget {
  const ProfilUmkm({super.key});
  @override
  Widget build(BuildContext context) {
    final a = store.akun!, s = a.setelan;
    return MobilePage(
      fillHeight: false,
      decoration: latarHalaman,
      topBar: kepalaLogo(context),
      floating: const NavUmkm(3),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        child: col(staggered([
          Kartu([
            Center(child: fotoProfil(context, ubah: (f) => store.ubahAkun({'foto': f}))),
            col([teks(a.nama, AppText.headlineMd, a: TextAlign.center), teks(a.email, AppText.bodyMd, c: redup, a: TextAlign.center)], g: 2, min: true),
          ], padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16)),
          Kartu([
            row([teks('Data Pemilik', AppText.titleMd), Tap(onTap: () => context.push('/ubah-profil'), child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: row([const Ic(Symbols.edit, size: 16, color: AppColors.primary), teks('Ubah Profil', AppText.labelLg, c: AppColors.primary)], g: 4, min: true)))], jb: true),
            info('NIK KTP', a.nik.isEmpty ? 'Belum diisi' : a.nik, vs: AppText.mono),
            info('Email', a.email),
            info('No. Telp', hpRapi(a.hp)),
            info('Alamat', a.alamat.isEmpty ? 'Belum diisi' : a.alamat),
          ]),
          kartuBaris([
            menuProfil(Symbols.storefront, 'Profil Usaha', sub: '${a.usaha.s('nama').isEmpty ? 'Belum diisi' : a.usaha.s('nama')} • Lengkapi data, menu & daya', onTap: () => context.push('/profil-usaha')),
            menuProfil(Symbols.lock, 'Keamanan & Kata Sandi', onTap: () => gantiSandi(context)),
            menuProfil(Symbols.help, 'Lapor Kendala', sub: 'Laporkan kendala pada event yang diikuti', onTap: () => context.push('/kendala')),
          ]),
          kartuBaris([
            menuProfil(Symbols.language, 'Bahasa', kanan: SizedBox(width: 132, child: DesignSelect(options: const ['Indonesia', 'English', 'Basa Jawa'], value: 0, minHeight: 40, fill: AppColors.surfaceContainerLow, style: AppText.labelSm, onChanged: (v) {
              if (v > 0) showInfo(context, 'Untuk saat ini aplikasi tersedia dalam Bahasa Indonesia.');
            }))),
            menuProfil(Symbols.chat, 'Notifikasi WhatsApp', sub: 'Info konfirmasi panitia & pembayaran', kanan: DesignCheck(s.b('wa')), onTap: () => store.ubahSetelan('wa')),
            menuProfil(Symbols.event_available, 'Pengingat Jadwal Event', sub: 'Pengingat H-1 loading barang & buka booth', kanan: DesignCheck(s.b('pengingat')), onTap: () => store.ubahSetelan('pengingat')),
          ], judul: 'Pengaturan'),
          PillButton(label: 'Keluar dari Akun', leading: Symbols.logout, expand: true, minHeight: 44, variant: PillVariant.errorTonal, onTap: () => keluarAkun(context, langsung: true)),
        ]), g: 16, min: true),
      ),
    );
  }
}

class UbahProfil extends StatefulWidget {
  const UbahProfil({super.key});
  @override
  State<UbahProfil> createState() => _UbahProfilState();
}

class _UbahProfilState extends State<UbahProfil> {
  final a = store.akun!;
  late final _nama = TextEditingController(text: a.nama), _nik = TextEditingController(text: a.nik), _email = TextEditingController(text: a.email), _hp = TextEditingController(text: a.hp), _alamat = TextEditingController(text: a.alamat);
  late String _foto = a.foto;
  String? _salah;
  @override
  void dispose() {
    for (final c in [_nama, _nik, _email, _hp, _alamat]) {
      c.dispose();
    }
    super.dispose();
  }

  void _simpan() {
    final hp = _hp.text.replaceAll(RegExp(r'[^0-9]'), '').replaceFirst(RegExp(r'^62'), '0');
    final s = _nama.text.trim().isEmpty
        ? 'Nama tidak boleh kosong.'
        : _nik.text.isNotEmpty && !RegExp(r'^\d{16}$').hasMatch(_nik.text.trim())
            ? 'NIK harus 16 digit angka.'
            : !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_email.text.trim())
                ? 'Tulis alamat email yang benar.'
                : !RegExp(r'^08\d{8,12}$').hasMatch(hp)
                    ? 'Nomor telepon harus diawali 08 atau +62.'
                    : store.cekEmail(_email.text);
    if (s != null) return setState(() => _salah = s);
    store.ubahAkun({'nama': _nama.text.trim(), 'nik': _nik.text.trim(), 'email': _email.text.trim(), 'hp': hp, 'alamat': _alamat.text.trim(), 'foto': _foto});
    showInfo(context, 'Data profil akun berhasil disimpan.');
    balik(context, '/profil');
  }

  @override
  Widget build(BuildContext context) {
    Isian f(TextEditingController c, String h, {TextInputType? k, int n = 1, TextStyle? s}) => Isian(controller: c, hint: h, keyboard: k, maxLines: n, fill: AppColors.surfaceContainerLow, style: s);
    return MobilePage(
      fillHeight: false,
      decoration: latarHalaman,
      topBar: Kepala('Ubah Profil Akun', kembali: () => balik(context, '/profil')),
      floating: const NavUmkm(3),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        child: col([
          teks('Ubah Profil Akun', AppText.display),
          Kartu([
            row([fotoProfil(context, size: 80, foto: _foto, ubah: (f) => setState(() => _foto = f)), Expanded(child: col([teks('Foto Profil Pemilik', AppText.titleMd), teks('Ketuk ikon kamera untuk mengganti foto (JPG/PNG)', AppText.labelSm, c: redup)], g: 2, min: true))], g: 16),
            const Hairline(),
            kolom('Nama Lengkap Pemilik', f(_nama, 'Masukkan nama lengkap sesuai KTP')),
            kolom('NIK KTP', f(_nik, '16 digit NIK sesuai KTP', k: TextInputType.number, s: AppText.mono), bantu: '16 digit angka sesuai Kartu Tanda Penduduk.'),
            kolom('Email', f(_email, 'contoh@umkm.id', k: TextInputType.emailAddress)),
            kolom('No. Telp', f(_hp, '08xx-xxxx-xxxx', k: TextInputType.phone)),
            kolom('Alamat Lengkap', f(_alamat, 'Masukkan alamat tempat tinggal saat ini', n: 3)),
            if (_salah != null) kotakSalah(_salah!),
            col([PillButton(label: 'Simpan Perubahan', expand: true, minHeight: 44, onTap: _simpan), PillButton(label: 'Batal', expand: true, minHeight: 44, variant: PillVariant.neutral, onTap: () => balik(context, '/profil'))], min: true),
          ], gap: 16),
        ], g: 12, min: true),
      ),
    );
  }
}

class _Produk {
  _Produk(Json p) : nama = TextEditingController(text: p.s('nama')), harga = TextEditingController(text: p.i('harga') == 0 ? '' : ribuan(p.i('harga'))), ket = TextEditingController(text: p.s('deskripsi')), foto = p.s('foto');
  final TextEditingController nama, harga, ket;
  String foto;
}

class ProfilUsaha extends StatefulWidget {
  const ProfilUsaha({super.key});
  @override
  State<ProfilUsaha> createState() => _ProfilUsahaState();
}

class _ProfilUsahaState extends State<ProfilUsaha> {
  static const kategori = ['Kuliner Berat (Nasi / Lauk)', 'Jajanan & Kue Tradisional', 'Minuman Segar', 'Fesyen & Kriya'];
  final u = store.akun!.usaha;
  late final _nama = TextEditingController(text: u.s('nama')), _alamat = TextEditingController(text: u.s('alamat')), _kontak = TextEditingController(text: u.s('kontak')), _medsos = TextEditingController(text: u.s('medsos'));
  late int _kat = kategori.indexOf(u.s('kategori')).clamp(0, 3);
  late final _produk = [for (final p in u.lj('produk')) _Produk(p)];
  late final _alat = u.ls('alat').toSet();
  bool _buka = false;
  String? _salah;
  @override
  void dispose() {
    for (final c in [_nama, _alamat, _kontak, _medsos, for (final p in _produk) ...[p.nama, p.harga, p.ket]]) {
      c.dispose();
    }
    super.dispose();
  }

  void _simpan() {
    final s = _nama.text.trim().isEmpty
        ? 'Isi nama usaha.'
        : !RegExp(r'^08\d{8,12}$').hasMatch(_kontak.text.replaceAll(RegExp(r'[^0-9]'), ''))
            ? 'Nomor WhatsApp harus diawali 08 dan berisi 10–14 digit angka.'
            : !_produk.any((p) => p.nama.text.trim().isNotEmpty)
                ? 'Lengkapi minimal 1 produk.'
                : null;
    if (s != null) return setState(() => _salah = s);
    store.ubahAkun({
          'usaha': {
            ...u,
          'nama': _nama.text.trim(), 'kategori': kategori[_kat], 'alamat': _alamat.text.trim(), 'kontak': _kontak.text.trim(), 'medsos': _medsos.text.trim(), 'alat': _alat.toList(), //
          'produk': <Json>[for (final p in _produk) if (p.nama.text.trim().isNotEmpty) {'nama': p.nama.text.trim(), 'harga': angka(p.harga.text), 'deskripsi': p.ket.text.trim(), 'foto': p.foto}],
          },
        });
    showInfo(context, 'Profil usaha tersimpan.');
    balik(context, '/profil');
  }

  @override
  Widget build(BuildContext context) {
    final w = totalWatt(_alat), s = saranPaket(w, [for (final p in store.event('ev1')?.m.lj('paket') ?? <Json>[]) PaketBooth(p)]);
    return MobilePage(
      fillHeight: false,
      decoration: latarHalaman,
      topBar: Box(
        color: AppColors.brandMist,
        customBorder: const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: row([IkonBulat(Symbols.arrow_back, bg: AppColors.surfaceContainerLowest, border: AppColors.outlineVariant, label: 'Kembali', onTap: () => balik(context, '/profil')), lonceng(context)], jb: true),
      ),
      floating: const NavUmkm(3),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        child: col([
          teks('Profil Usaha', AppText.display),
          Kartu([
            kolom('Nama usaha', Isian(controller: _nama)),
            kolom('Kategori usaha (baku)', DesignSelect(options: kategori, value: _kat, onChanged: (v) => setState(() => _kat = v))),
            kolom('Alamat usaha', Isian(controller: _alamat)),
            kolom('Kontak WhatsApp aktif', Isian(controller: _kontak, keyboard: TextInputType.phone, hint: 'Contoh: 081234567890'), bantu: 'Wajib diawali 08 (10–14 angka) agar panitia bisa menghubungi.'),
            kolom('Akun media sosial', Isian(controller: _medsos, hint: '@namausaha')),
            kolom(
              'Produk & Foto',
              col([
                for (final p in _produk)
                  Box(
                    key: ObjectKey(p),
                    radius: 12,
                    color: AppColors.surfaceContainerLow,
                    border: AppColors.outlineVariant,
                    padding: const EdgeInsets.all(10),
                    child: col([
                      row([
                        Tap(
                          onTap: () async {
                            final f = await pilihFoto(context, maks: 700);
                            if (f.isNotEmpty && mounted) setState(() => p.foto = f);
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 76,
                              height: 84,
                              child: Stack(fit: StackFit.expand, children: [
                                p.foto.isEmpty ? const ColoredBox(color: AppColors.surfaceContainerLowest, child: Center(child: Ic(Symbols.add_a_photo, color: AppColors.primary))) : AppImage(p.foto),
                                Positioned(left: 0, right: 0, bottom: 0, child: Box(color: Colors.black54, padding: const EdgeInsets.symmetric(vertical: 2), child: teks(p.foto.isEmpty ? 'Foto' : 'Ubah', AppText.px(10, lineHeight: 14), c: Colors.white, a: TextAlign.center))),
                              ]),
                            ),
                          ),
                        ),
                        Expanded(
                          child: col([
                            row([
                              Expanded(child: _kecil(p.nama, 'Nama produk')),
                              IkonBulat(Symbols.delete, size: 38, icon2: 18, radius: 12, bg: AppColors.surfaceContainerLowest, fg: redup, border: AppColors.outlineVariant, label: 'Hapus produk', onTap: () => setState(() => _produk.remove(p))),
                            ], g: 6),
                            _kecil(p.harga, 'Harga', rupiah: true),
                          ], g: 6, min: true),
                        ),
                      ], g: 10),
                      _kecil(p.ket, 'Deskripsi produk (opsional)'),
                    ], min: true),
                  ),
                PillButton(label: 'Tambah Produk', leading: Symbols.add, expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () => setState(() => _produk.add(_Produk({})))),
              ], min: true),
              kanan: teks('Minimal 1 produk', AppText.labelSm, c: redup),
            ),
            const Hairline(),
            Tap(
              onTap: () => setState(() => _buka = !_buka),
              child: row([
                Expanded(child: col([Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [teks('Alat listrik yang biasa dipakai', AppText.labelLg), const Chipi('Opsional', bg: AppColors.surfaceContainer, fg: redup, px: 8)]), teks('${_alat.length} alat dipilih • $w W', AppText.bodyMd, c: redup)], g: 2, min: true)),
                Box(width: 40, height: 40, radius: 99, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, alignment: Alignment.center, child: AnimatedRotation(turns: _buka ? .5 : 0, duration: const Duration(milliseconds: 260), child: const Ic(Symbols.expand_more, size: 20, color: redup))),
              ]),
            ),
            Buka(
              _buka,
              col([
                row([Expanded(child: teks('Boleh dikosongkan. Jika diisi, dipakai kalkulator daya.', AppText.bodyMd, c: redup)), Tap(onTap: () => setState(_alat.clear), child: teks('Kosongkan', AppText.labelSm, c: AppColors.primary))]),
                for (final a in daftarAlat.entries)
                  Tap(
                    onTap: () => setState(() => _alat.contains(a.key) ? _alat.remove(a.key) : _alat.add(a.key)),
                    child: Box(radius: 12, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: row([DesignCheck(_alat.contains(a.key)), Expanded(child: teks(a.key, AppText.bodyMd)), teks('${a.value} W', AppText.labelSm, c: AppColors.primary)], g: 10)),
                  ),
              ], g: 6, min: true),
            ),
            Box(radius: 12, color: AppColors.primaryContainer, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), child: row([Expanded(child: col([teks('Estimasi daya & rekomendasi', AppText.labelSm, c: AppColors.onPrimaryContainer), teks(s == null ? 'Daya terlalu besar, kurangi alat' : 'Saran: ${s.singkat}', AppText.labelLg, c: AppColors.primary)], g: 0, min: true)), teks('$w W', AppText.titleMd.mono, c: AppColors.primary)])),
            if (_salah != null) kotakSalah(_salah!),
            PillButton(label: 'Simpan Profil', expand: true, minHeight: 44, onTap: _simpan),
          ], radius: 12, gap: 16),
        ], g: 12, min: true),
      ),
    );
  }

  Widget _kecil(TextEditingController c, String h, {bool rupiah = false}) => Isian(controller: c, hint: h, keyboard: rupiah ? TextInputType.number : null, awalan: rupiah ? teks('Rp', AppText.labelSm, c: redup) : null, onChanged: rupiah ? (_) => rapiHarga(c) : null);
}
