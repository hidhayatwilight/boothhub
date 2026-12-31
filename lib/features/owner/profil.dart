import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kit.dart';
import '../eo/dasar.dart' show judulBesar, kotakIkon;
import '../umkm/profil.dart' show fotoProfil, keluarAkun;
import 'dasar.dart';

class ProfilPemilik extends StatefulWidget {
  const ProfilPemilik({super.key});
  @override
  State<ProfilPemilik> createState() => _ProfilPemilikState();
}

class _ProfilPemilikState extends State<ProfilPemilik> {
  final a = store.akun!;
  static const _k = ['nama', 'jabatan', 'email', 'hp'], _l = ['Nama Lengkap', 'Peran', 'Email Akun', 'No. WhatsApp'];
  late final _f = [for (final k in _k) TextEditingController(text: a.m.s(k))];
  final _s = [for (var i = 0; i < 3; i++) TextEditingController()];
  bool _ubah = false, _sandi = false, _ok = false, _okSandi = false;
  String? _salah, _salahSandi;

  @override
  void dispose() {
    for (final c in [..._f, ..._s]) {
      c.dispose();
    }
    super.dispose();
  }

  void _simpan() {
    if (_f.any((c) => c.text.trim().isEmpty) || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_f[2].text.trim())) return setState(() => _salah = 'Lengkapi semua kolom dengan format yang benar.');
    if (store.cekEmail(_f[2].text) case final g?) return setState(() => _salah = g);
    store.ubahAkun({for (final (i, k) in _k.indexed) k: _f[i].text.trim()});
    setState(() {
      _ubah = false;
      _ok = true;
      _salah = null;
    });
  }

  Future<void> _simpanSandi() async {
    final s = [for (final c in _s) c.text];
    var e = s[0].isEmpty ? 'Isi kata sandi saat ini.' : (s[1].length < 8 ? 'Kata sandi baru minimal 8 karakter.' : (s[1] != s[2] ? 'Konfirmasi kata sandi belum sama.' : null));
    e ??= await store.gantiSandiSaya(s[0], s[1]);
    if (!mounted) return;
    setState(() {
      _salahSandi = e;
      _okSandi = e == null;
      if (e == null) {
        _sandi = false;
        for (final c in _s) {
          c.clear();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => LayarPemilik(judul: 'Profil Pemilik', nav: 4, gap: 16, atas: 16, isi: [
        Kartu([
          Center(child: fotoProfil(context, ubah: (f) => store.ubahAkun({'foto': f}))),
          col([teks(a.nama, AppText.headlineMd, a: TextAlign.center), teks('${a.jabatan} • Super Admin', AppText.bodyMd, c: redup, a: TextAlign.center), teks(a.email, AppText.labelLg, c: redup, a: TextAlign.center)], g: 4, min: true),
          const Center(child: Chipi('Terverifikasi', icon: Symbols.verified, isi: true, bg: AppColors.successContainer, fg: AppColors.onSuccessContainer, py: 3)),
        ], padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24), shadow: AppShadows.sm),
        Kartu([
          row([teks('Data Akun Pemilik', AppText.titleMd), PillButton(label: _ubah ? 'Tutup' : 'Ubah', leading: _ubah ? Symbols.close : Symbols.edit, iconSize: 18, gap: 6, minHeight: 46, variant: PillVariant.tonal, textStyle: AppText.labelLg.c(AppColors.primary), onTap: () => setState(() {
                _ubah = !_ubah;
                _ok = false;
              }))], jb: true),
          const Hairline(),
          ganti(_ubah, _ubah
              ? col([
                  for (final (i, t) in _l.indexed) kolom(t, Isian(controller: _f[i], keyboard: i == 2 ? TextInputType.emailAddress : (i == 3 ? TextInputType.phone : null))),
                  if (_salah != null) kotakSalah(_salah!),
                  row([Expanded(child: PillButton(label: 'Batal', expand: true, variant: PillVariant.neutral, onTap: () => setState(() => _ubah = false))), Expanded(child: PillButton(label: 'Simpan', expand: true, onTap: _simpan))]),
                ], g: 12, min: true)
              : col([
                  for (final (i, t) in _l.indexed) ...[if (i > 0) const Hairline(), Padding(padding: const EdgeInsets.symmetric(vertical: 11), child: info(t, a.m.s(_k[i]), vs: AppText.labelLg))],
                ], g: 0, min: true)),
          if (_ok) kabarBaik('Profil berhasil diperbarui.'),
        ], gap: 8, shadow: AppShadows.sm),
        Kartu([
          row([Expanded(child: teks('Keamanan & Akses', AppText.titleMd)), Chipi.sukses('Akses Terlindungi')]),
          const Hairline(),
          row([kotakIkon(Symbols.shield_lock, r: 16), Expanded(child: col([teks('Verifikasi Masuk', AppText.labelLg), teks('Email & kata sandi akun internal', AppText.bodyMd, c: redup)], g: 0, min: true))], g: 10),
          _baris('Ubah Kata Sandi', () => setState(() => _sandi = !_sandi), ikon: Symbols.key, kanan: AnimatedRotation(turns: _sandi ? .5 : 0, duration: const Duration(milliseconds: 240), child: const Ic(Symbols.expand_more, size: 18))),
          Buka(
            _sandi,
            col([
              for (final (i, (t, h)) in const [('Kata Sandi Saat Ini', 'Masukkan kata sandi saat ini'), ('Kata Sandi Baru', 'Minimal 8 karakter'), ('Konfirmasi Kata Sandi Baru', 'Ulangi kata sandi baru')].indexed) kolom(t, Isian(controller: _s[i], hint: h, obscure: true, onChanged: (_) => setState(() => _salahSandi = null))),
              if (_salahSandi != null) kotakSalah(_salahSandi!),
              PillButton(label: 'Simpan Kata Sandi', expand: true, onTap: _s.any((c) => c.text.isEmpty) ? null : _simpanSandi),
            ], g: 12, min: true),
          ),
          if (_okSandi) kabarBaik('Kata sandi berhasil diperbarui.'),
        ], shadow: AppShadows.sm),
        Kartu([
          teks('Pengaturan', AppText.titleMd),
          _baris('Parameter Analisis', () => context.push('/pemilik/parameter'), kanan: const Ic(Symbols.chevron_right, size: 18)),
          PillButton(label: 'Keluar', leading: Symbols.logout, iconSize: 18, expand: true, minHeight: 46, variant: PillVariant.errorTonal, onTap: () => keluarAkun(context)),
        ], gap: 10, shadow: AppShadows.sm),
      ]);

  Widget _baris(String t, VoidCallback f, {IconData? ikon, required Widget kanan}) => Tap(
        onTap: f,
        child: Box(radius: 99, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, constraints: const BoxConstraints(minHeight: 46), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12), child: row([if (ikon != null) Ic(ikon, size: 18, color: AppColors.primary), Expanded(child: teks(t, AppText.labelLg)), kanan])),
      );
}

/// Angka batas yang dipakai sistem.
class ParameterAnalisis extends StatefulWidget {
  const ParameterAnalisis({super.key});
  @override
  State<ParameterAnalisis> createState() => _ParameterAnalisisState();
}

class _ParameterAnalisisState extends State<ParameterAnalisis> {
  static const _k = ['fee', 'minEvent', 'jam', 'q1', 'q2', 'q3', 'q4'], _nama = ['Fee BoothHub', 'Data minimal saran', 'Kendala naik ke pemilik', 'Musim Jan – Mar', 'Musim Apr – Jun', 'Musim Jul – Sep', 'Musim Okt – Des'], _satuan = ['%', ' event', ' jam', '', '', '', ''];
  late final _f = [for (final k in _k) TextEditingController(text: k == 'fee' ? '${store.feePersen}' : store.param.s(k))];
  String? _salah, _kabar;

  @override
  void dispose() {
    for (final c in _f) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    final n = [for (var i = 0; i < 3; i++) angka(_f[i].text)];
    if (n[0] < 5 || n[0] > 60 || n[1] < 1 || n[2] < 1 || _f.any((c) => c.text.trim().isEmpty)) return setState(() => _salah = 'Isi semua kolom dengan benar. Fee antara 5% dan 60%.');
    final lama = ['${store.feePersen}', for (final k in _k.skip(1)) store.param.s(k)], baru = ['${n[0]}', '${n[1]}', '${n[2]}', for (var i = 3; i < 7; i++) _f[i].text.trim()];
    final beda = [for (var i = 0; i < 7; i++) if (lama[i] != baru[i]) i];
    setState(() {
      _salah = null;
      _kabar = beda.isEmpty ? 'Tidak ada yang berubah.' : null;
    });
    if (beda.isEmpty) return;
    final ket = await mintaTeks(context, 'Simpan perubahan', ket: [for (final i in beda) '${_nama[i]}: ${lama[i]}${_satuan[i]} → ${baru[i]}${_satuan[i]}'].join('\n'), hint: 'Alasan perubahan (boleh kosong)', ya: 'Simpan Parameter', wajib: false);
    if (ket == null) return;
    final p = <String, dynamic>{}, riwayat = store.param.lj('riwayat');
      for (final i in beda) {
        if (i == 0) {
          p
            ..['fee'] = n[0]
            ..['feeBaru'] = 0;
        } else {
          p[_k[i]] = i < 3 ? n[i] : baru[i];
        }
        riwayat.insert(0, <String, dynamic>{'judul': '${_nama[i]}: ${lama[i]}${_satuan[i]} → ${baru[i]}${_satuan[i]}', 'tgl': tglTeks(store.sekarang), 'oleh': '${store.akun!.nama} (Pemilik Sistem)', 'ket': ket});
      }
    store.ubahParam({...p, 'riwayat': riwayat});
    if (mounted) setState(() => _kabar = 'Parameter tersimpan dan langsung dipakai.');
  }

  @override
  Widget build(BuildContext context) {
    Widget angkaK(int i, String t, String satuan, String ket) => col([teks(t, AppText.labelLg), Isian(controller: _f[i], keyboard: TextInputType.number, style: AppText.mono, akhiran: teks(satuan, AppText.labelSm, c: redup)), teks(ket, AppText.labelSm, c: redup)], g: 6, min: true);
    final r = store.param.lj('riwayat');
    return LayarPemilik(judul: 'Parameter Analisis', nav: 3, kembali: '/pemilik/profil', isi: [
      judulBesar('Parameter Analisis', 'Angka batas yang dipakai sistem untuk menghitung bagi hasil, saran, eskalasi kendala, dan musim.'),
      if (_kabar != null) kabarBaik(_kabar!),
      col([
        Kartu([
          angkaK(0, '1. Fee BoothHub (%)', '%', 'Potongan platform dari total uang masuk booth.'),
          const Hairline(),
          angkaK(1, '2. Data minimal sebelum memberi saran', 'event', 'Di bawah jumlah ini, sistem belum menampilkan saran otomatis.'),
          const Hairline(),
          angkaK(2, '3. Batas waktu kendala naik ke pemilik', 'jam', 'Hanya kendala yang belum selesai ditangani Korlap melewati batas ini yang diteruskan ke Pemilik.'),
          const Hairline(),
          col([
            col([teks('4. Musim per 3 bulan', AppText.labelLg), teks('Pengelompokan musim per triwulan untuk membaca pola pendaftaran.', AppText.labelSm, c: redup)], g: 2, min: true),
            for (final (i, t) in const ['Jan – Mar (3 bulan ke-1)', 'Apr – Jun (3 bulan ke-2)', 'Jul – Sep (3 bulan ke-3)', 'Okt – Des (3 bulan ke-4)'].indexed) col([teks(t, AppText.labelSm, c: redup), Isian(controller: _f[3 + i])], g: 4, min: true),
          ], g: 10, min: true),
        ]),
        if (_salah != null) kotakSalah(_salah!),
        Pil.utama('Simpan Parameter', _simpan, besar: true),
      ], g: 16, min: true),
      col([
        teks('Riwayat Perubahan', AppText.titleMd),
        Box(
          radius: 12,
          color: AppColors.surfaceContainerLowest,
          border: AppColors.outlineVariant,
          child: col([
            for (final (i, x) in r.indexed)
              Box(
                customBorder: i == r.length - 1 ? null : const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
                padding: const EdgeInsets.all(16),
                child: col([row([Expanded(child: teks(x.s('judul'), AppText.labelLg)), teks(x.s('tgl'), AppText.mono, c: redup)], top: true), teks('Diubah oleh: ${x.s('oleh')}', AppText.labelSm, c: AppColors.primary), if (x.s('ket').isNotEmpty) teks(x.s('ket'), AppText.bodyMd, c: redup)], g: 4, min: true),
              ),
          ], g: 0, min: true),
        ),
      ], min: true),
    ]);
  }
}
