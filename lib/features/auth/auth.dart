import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kit.dart';
import '../../widgets/nav.dart';
import '../../widgets/sk.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'kenalan.dart';
import 'presentasi.dart';

String rumah(Peran? p) => switch (p) { Peran.eo => '/eo', Peran.pemilik => '/pemilik', _ => '/beranda' };

/// Layar pembuka, sama untuk semua peran. Setelah animasi selesai, ke
/// perkenalan, halaman masuk, atau beranda peran yang masih masuk.
class Pembuka extends StatefulWidget {
  const Pembuka({super.key});
  @override
  State<Pembuka> createState() => _PembukaState();
}

class _PembukaState extends State<Pembuka> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3800))
    ..forward()
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _lanjut();
    });

  /// Pengguna baru yang belum masuk melihat perkenalan dulu.
  Future<void> _lanjut() async {
    final sudah = (await SharedPreferences.getInstance()).getBool(kunciKenalan) ?? false;
    if (!mounted) return;
    context.go(store.peran != null ? rumah(store.peran) : (sudah ? '/masuk' : '/kenalan'));
  }
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _bagian(double a, double b, [Curve k = Curves.easeOutCubic]) => k.transform(((_c.value - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.brandMist,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) {
            final jatuh = _bagian(0, .18, Curves.bounceOut);
            final geser = _bagian(.48, .62);
            final tagline = _bagian(.74, .86);
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(mainAxisSize: MainAxisSize.min, spacing: 18, children: [
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Transform.translate(
                        offset: Offset(0, (jatuh - 1) * 500),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28 - 13 * geser),
                          child: Image.asset(Img.logo, width: 120 - 56 * geser, height: 120 - 56 * geser, fit: BoxFit.cover),
                        ),
                      ),
                      // Lebar nama membesar, jadi ikon ikut terdorong ke kiri.
                      ClipRect(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          widthFactor: geser,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              for (var i = 0; i < 8; i++)
                                Transform.translate(
                                  offset: Offset(0, (1 - _bagian(.54 + i * .02, .64 + i * .02, Curves.easeOutBack)) * 60),
                                  child: Opacity(
                                    opacity: _bagian(.54 + i * .02, .6 + i * .02),
                                    child: Text('BoothHub'[i], style: AppText.px(44, weight: FontWeight.w700).copyWith(fontFamily: AppText.headFamily, color: i < 5 ? AppColors.onSurface : AppColors.primary)),
                                  ),
                                ),
                            ]),
                          ),
                        ),
                      ),
                    ]),
                    Opacity(opacity: tagline, child: Text('Satu booth, sejuta peluang', style: AppText.titleMd.copyWith(color: AppColors.onSurfaceVariant))),
                  ]),
                ),
              ),
            );
          },
        ),
      );
}

/// Kerangka layar masuk/daftar bergaya neumorfik.
class _Neu extends StatelessWidget {
  const _Neu({required this.kepala, required this.isi, required this.kaki, this.gap = 24});
  final Widget kepala;
  final List<Widget> isi;
  final String kaki;
  final double gap;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(gradient: AppGradients.neuSurface),
        child: Stack(children: [
          const Positioned(top: -80, left: -80, child: NeuOrb(size: 224, opacity: .8)),
          const Positioned(top: 176, right: -56, child: NeuOrb(size: 128, opacity: .75)),
          const Positioned(bottom: -96, left: -64, child: NeuOrb(size: 208, opacity: .7)),
          const Positioned(bottom: -64, right: -56, child: NeuOrb(size: 192, opacity: .8)),
          MobilePage(
            background: Colors.transparent,
            decoration: const BoxDecoration(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                kepala,
                Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: col(staggered(isi, stepMs: 45), g: gap, min: true)),
                teks(kaki.toUpperCase(), AppText.labelSm.trackingWidest, c: redup, a: TextAlign.center),
              ]),
            ),
          ),
        ]),
      );
}

Widget _kepalaBalik(BuildContext context, String cadangan) => Align(alignment: Alignment.centerLeft, child: NeuCard(size: 40, onTap: () => balik(context, cadangan), child: const Ic(Symbols.arrow_back, size: 20)));

Widget _judul(BuildContext context, String j, String s, {bool besar = true, bool kecil = true}) => col([
      GestureDetector(onLongPress: () => bukaPresentasi(context), child: Box(radius: 24, shadow: AppShadows.md, child: RoundedImage(Img.logo, width: besar ? 96 : 80, height: besar ? 96 : 80, radius: 24))),
      col([teks(j, AppText.display, a: TextAlign.center), kecil ? teks(s.toUpperCase(), AppText.labelSm.trackingWidest, c: redup, a: TextAlign.center) : teks(s, AppText.bodyMd, c: redup, a: TextAlign.center)], g: 4, min: true),
    ], g: besar ? 14 : 10, center: true, min: true);

/// Isian pil neumorfik.
class _IsianNeu extends StatefulWidget {
  const _IsianNeu(this.c, this.icon, this.hint, {this.sandi = false, this.keyboard, this.ubah, this.warna, this.selesai});
  final TextEditingController c;
  final IconData icon;
  final String hint;
  final bool sandi;
  final TextInputType? keyboard;
  final VoidCallback? ubah, selesai;
  final Color? warna;
  @override
  State<_IsianNeu> createState() => _IsianNeuState();
}

class _IsianNeuState extends State<_IsianNeu> {
  bool _tutup = true;
  @override
  Widget build(BuildContext context) => Box(
        radius: 99,
        gradient: AppGradients.neuInput,
        shadow: AppShadows.neuInput,
        border: const Color(0xCCFFFFFF),
        constraints: const BoxConstraints(minHeight: 52),
        padding: EdgeInsets.only(left: 20, right: widget.sandi ? 6 : 20),
        child: row([
          Ic(widget.icon, size: 20, color: widget.warna ?? redup),
          Expanded(
            child: TextField(
              controller: widget.c,
              obscureText: widget.sandi && _tutup,
              keyboardType: widget.keyboard,
              onChanged: (_) => widget.ubah?.call(),
              onSubmitted: (_) => widget.selesai?.call(),
              style: AppText.bodyMd,
              decoration: InputDecoration(isDense: true, border: InputBorder.none, hintText: widget.hint, hintMaxLines: 1, hintStyle: AppText.bodyMd.c(redup), contentPadding: const EdgeInsets.symmetric(vertical: 13)),
            ),
          ),
          if (widget.sandi) IkonBulat(_tutup ? Symbols.visibility_off : Symbols.visibility, bg: Colors.transparent, fg: redup, label: 'Lihat kata sandi', onTap: () => setState(() => _tutup = !_tutup)),
        ]),
      );
}

/// Tombol utama gradasi dengan lingkaran panah.
class _TombolNeu extends StatelessWidget {
  const _TombolNeu(this.t, this.onTap, {this.aktif = true, this.sibuk = false, this.icon = Symbols.arrow_forward});
  final String t;
  final IconData icon;
  final VoidCallback onTap;
  final bool aktif, sibuk;
  @override
  Widget build(BuildContext context) => Tap(
        onTap: sibuk ? null : onTap,
        child: AnimatedOpacity(
          opacity: aktif ? 1 : .55,
          duration: const Duration(milliseconds: 220),
          child: Box(
            height: 48,
            radius: 99,
            gradient: AppGradients.neuBtnPrimary,
            shadow: aktif ? AppShadows.neuBtnPrimary : null,
            child: Stack(alignment: Alignment.center, children: [
              teks(t, AppText.titleMd, c: AppColors.onPrimary),
              Positioned(
                right: 6,
                child: Box(width: 38, height: 38, radius: 99, color: Colors.white.withValues(alpha: .2), alignment: Alignment.center, child: sibuk ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Ic(icon, size: 20, color: AppColors.onPrimary)),
              ),
            ]),
          ),
        ),
      );
}

Widget _atau(String t) => row([const Expanded(child: Hairline()), teks(t.toUpperCase(), AppText.labelSm.trackingWidest, c: redup), const Expanded(child: Hairline())], g: 12);

Widget _sosial(BuildContext context) {
  void buka(String n) => bukaLembar<void>(context, judul: 'Masuk dengan $n', isi: (c, _) => [
        teks('Masuk dengan $n belum terhubung. Untuk sekarang pakai email atau nomor HP dan kata sandi.', AppText.bodyMd, c: redup),
        PillButton(label: 'Mengerti', expand: true, onTap: () => Navigator.pop(c)),
      ]);
  return row([
    NeuCard(size: 44, onTap: () => buka('Google'), child: const Svg(BrandSvg.google, width: 22, height: 22)),
    NeuCard(size: 44, onTap: () => buka('WhatsApp'), child: const Ic(Symbols.chat, size: 26, color: AppColors.success)),
    NeuCard(size: 44, onTap: () => buka('Facebook'), child: const Svg(BrandSvg.facebook, width: 24, height: 24)),
  ], g: 20, tengah: true);
}

Widget _ajak(String t, String l, VoidCallback f) => Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 7, children: [teks(t, AppText.bodyMd, c: redup), Tap(onTap: f, child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: teks(l, AppText.labelLg, c: AppColors.primary)))]);

bool _emailOk(String s) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(s.trim());
bool _legalOk(String s) => const [13, 15, 16].contains(s.replaceAll(RegExp(r'[^0-9]'), '').length);
bool _waOk(String s) => RegExp(r'^08\d{8,12}$').hasMatch(s.replaceAll(RegExp(r'[^0-9]'), ''));

/// Satu halaman masuk untuk semua peran. Peran dikenali dari akunnya, lalu
/// dibawa ke berandanya masing-masing.
class Masuk extends StatefulWidget {
  const Masuk({super.key, this.dari, this.email = ''});

  /// Event yang sedang didaftar sebelum diminta masuk. Hanya untuk UMKM.
  final String? dari;

  /// Email yang sudah terisi (Mode Presentasi).
  final String email;
  @override
  State<Masuk> createState() => _MasukState();
}

class _MasukState extends State<Masuk> {
  late final _e = TextEditingController(text: widget.email);
  final _s = TextEditingController();
  String? _salah;
  bool _ingat = true, _sibuk = false;

  Future<void> _masuk() async {
    if (_e.text.trim().isEmpty || _s.text.isEmpty) return setState(() => _salah = 'Email/Nomor HP dan Kata Sandi wajib diisi.');
    setState(() {
      _salah = null;
      _sibuk = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    try {
      final a = await store.masuk(_e.text, _s.text, ingat: _ingat);
      if (!mounted) return;
      context.go(a.peran == Peran.umkm ? widget.dari ?? '/beranda' : rumah(a.peran));
    } on Galat catch (g) {
      if (!mounted) return;
      setState(() {
        _salah = g.pesan;
        _sibuk = false;
      });
    }
  }

  @override
  void dispose() {
    _e.dispose();
    _s.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dari;
    return _Neu(
      kepala: context.canPop() ? _kepalaBalik(context, '/beranda') : const SizedBox(height: 40),
      kaki: 'Daftar • Pilih Booth • Jualan',
      isi: [
        _judul(context, 'Selamat Datang', 'Masuk untuk melanjutkan'),
        AutofillGroup(
          child: col([
            _IsianNeu(_e, Symbols.person, 'Email atau Nomor HP', keyboard: TextInputType.emailAddress, ubah: () => setState(() {})),
            _IsianNeu(_s, Symbols.lock, 'Kata Sandi', sandi: true, ubah: () => setState(() {}), selesai: _masuk),
            row([
              Tap(
                onTap: () => setState(() => _ingat = !_ingat),
                child: Padding(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4), child: row([Box(width: 20, height: 20, radius: 10, color: _ingat ? AppColors.primary : AppColors.surfaceContainerLowest, shadow: AppShadows.sm, alignment: Alignment.center, child: _ingat ? const Ic(Symbols.check, size: 14, color: AppColors.onPrimary, weight: 700) : null), teks('Ingat Saya', AppText.labelLg)], min: true)),
              ),
              Tap(onTap: () => context.push('/lupa'), child: Padding(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4), child: teks('Lupa Kata Sandi?', AppText.labelLg, c: AppColors.primary))),
            ], jb: true),
            if (_salah != null) kotakSalah(_salah!),
            _TombolNeu('Masuk', _masuk, aktif: _e.text.isNotEmpty && _s.text.isNotEmpty, sibuk: _sibuk),
            PillButton(label: 'Masuk sebagai Tamu', leading: Symbols.person_search, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.putih, textStyle: AppText.labelLg.c(AppColors.primary), onTap: () => context.go('/beranda')),
          ], g: 16, min: true),
        ),
        _atau('Atau lanjutkan dengan'),
        _sosial(context),
        _ajak('Belum punya akun?', 'Daftar sekarang', () => context.push(d == null ? '/daftar' : '/daftar?dari=${Uri.encodeComponent(d)}')),
      ],
    );
  }
}

/// Daftar akun UMKM atau panitia dalam satu halaman. Setelah jadi, langsung
/// masuk ke berandanya. Akun pemilik sistem tidak bisa dibuat dari sini.
class DaftarAkun extends StatefulWidget {
  const DaftarAkun({super.key, this.eo = false, this.dari});
  final bool eo;
  final String? dari;
  @override
  State<DaftarAkun> createState() => _DaftarAkunState();
}

class _DaftarAkunState extends State<DaftarAkun> {
  late bool _eo = widget.eo;
  final _nama = TextEditingController(), _legal = TextEditingController(), _wa = TextEditingController(), _email = TextEditingController(), _sandi = TextEditingController();
  bool _setuju = true, _sibuk = false;
  String? _salah;

  bool get _isi => _nama.text.isNotEmpty && _wa.text.isNotEmpty && _email.text.isNotEmpty && _sandi.text.isNotEmpty && (!_eo || _legal.text.isNotEmpty) && _setuju;

  Future<void> _daftar() async {
    final s = !_isi
        ? 'Semua kolom wajib diisi dan syarat ketentuan harus disetujui.'
        : !_waOk(_wa.text)
            ? 'Nomor WhatsApp harus diawali 08 dan berisi 10–14 angka.'
            : !_emailOk(_email.text)
                ? 'Tulis alamat email yang benar.'
                : _eo && !_legalOk(_legal.text)
                    ? 'NIB berisi 13 angka, NPWP berisi 15 atau 16 angka.'
                    : _sandi.text.length < minSandi
                        ? 'Kata sandi minimal $minSandi karakter.'
                        : null;
    if (s != null) return setState(() => _salah = s);
    setState(() {
      _salah = null;
      _sibuk = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    try {
      final wa = _wa.text.replaceAll(RegExp(r'[^0-9]'), '');
      if (_eo) {
        await store.daftarEo(nama: _nama.text, organisasi: _nama.text, email: _email.text, hp: wa, sandi: _sandi.text, dokumen: 'NIB/NPWP ${_legal.text.trim()}');
        if (!mounted) return;
        context.go('/eo');
      } else {
        await store.daftarUmkm(nama: _nama.text, usaha: '', email: _email.text, hp: wa, sandi: _sandi.text);
        if (!mounted) return;
        context.go(widget.dari ?? '/beranda');
      }
      showInfo(context, _eo ? 'Akun panitia jadi. Pemilik sistem akan memeriksa datamu.' : 'Akun jadi. Selamat datang, ${_nama.text.trim().split(' ').first}!');
    } on Galat catch (g) {
      if (!mounted) return;
      setState(() {
        _salah = g.pesan;
        _sibuk = false;
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_nama, _legal, _wa, _email, _sandi]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Sakelar UMKM / Panitia; isian yang sama tidak hilang saat berganti.
  Widget _pilihPeran() => Box(
        radius: 99,
        gradient: AppGradients.neuInput,
        shadow: AppShadows.neuInput,
        border: const Color(0xCCFFFFFF),
        padding: const EdgeInsets.all(4),
        child: Row(children: [
          for (final (eo, i, l) in const [(false, Symbols.storefront, 'UMKM'), (true, Symbols.groups, 'Panitia')])
            Expanded(
              child: Tap(
                onTap: () => setState(() {
                  _eo = eo;
                  _salah = null;
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  height: 40,
                  decoration: BoxDecoration(color: _eo == eo ? AppColors.primary : AppColors.primary.withValues(alpha: 0), borderRadius: BorderRadius.circular(99)),
                  child: row([Ic(i, size: 18, color: _eo == eo ? AppColors.onPrimary : redup), teks(l, AppText.labelLg, c: _eo == eo ? AppColors.onPrimary : redup)], g: 6, tengah: true),
                ),
              ),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final eo = _eo;
    void u() => setState(() {});
    final wa = _IsianNeu(_wa, Symbols.call, eo ? 'Nomor WhatsApp Aktif (08...)' : 'Nomor WhatsApp (08...)', keyboard: TextInputType.phone, ubah: u);
    final em = _IsianNeu(_email, Symbols.mail, eo ? 'Email Resmi Panitia' : 'Email (nama@email.com)', keyboard: TextInputType.emailAddress, ubah: u);
    return _Neu(
      gap: 20,
      kepala: _kepalaBalik(context, '/masuk'),
      kaki: eo ? 'Buat Event • Atur Booth • Kelola UMKM' : 'Daftar • Pilih Booth • Jualan',
      isi: [
        _judul(context, eo ? 'Buat Akun Panitia' : 'Buat Akun Baru', eo ? 'Daftar akun penyelenggara event' : 'Daftar akun pelaku UMKM', besar: false),
        _pilihPeran(),
        col([
          _IsianNeu(_nama, eo ? Symbols.groups : Symbols.person, eo ? 'Nama Penyelenggara / Perusahaan' : 'Nama Lengkap', ubah: u),
          if (eo) _IsianNeu(_legal, Symbols.verified_user, 'NIB / NPWP Perusahaan (Wajib)', ubah: u, warna: AppColors.primary),
          if (eo) em else wa,
          if (eo) wa else em,
          _IsianNeu(_sandi, Symbols.lock, 'Kata Sandi (min. $minSandi karakter)', sandi: true, ubah: u, selesai: _daftar),
          row([
            Tap(onTap: () => setState(() => _setuju = !_setuju), child: Padding(padding: const EdgeInsets.all(4), child: Box(width: 20, height: 20, radius: 10, color: _setuju ? AppColors.primary : AppColors.surfaceContainerLowest, shadow: AppShadows.sm, alignment: Alignment.center, child: _setuju ? const Ic(Symbols.check, size: 14, color: AppColors.onPrimary, weight: 700) : null))),
            teks('Setuju dengan', AppText.labelLg),
            Expanded(child: Tap(onTap: () => bukaSk(context), child: teks(eo ? 'Syarat & Ketentuan EO' : 'Syarat & Ketentuan', AppText.labelLg, c: AppColors.primary, max: 1))),
          ], g: 5),
          if (_salah != null) kotakSalah(_salah!),
          _TombolNeu(eo ? 'Daftar Sebagai Panitia' : 'Daftar Sekarang', _daftar, aktif: _isi, sibuk: _sibuk),
        ], g: 14, min: true),
        _atau('Atau daftar dengan'),
        _sosial(context),
        _ajak(eo ? 'Sudah punya akun panitia?' : 'Sudah punya akun?', 'Masuk di sini', () => balik(context, '/masuk')),
      ],
    );
  }
}

/// Lupa kata sandi, sama untuk semua peran: tulis email, cek email, lalu buat
/// kata sandi baru.
class LupaSandi extends StatefulWidget {
  const LupaSandi({super.key});
  @override
  State<LupaSandi> createState() => _LupaSandiState();
}

class _LupaSandiState extends State<LupaSandi> {
  final _e = TextEditingController(), _b = TextEditingController(), _u = TextEditingController();
  String? _salah;
  int _l = 1;

  void _ke(int l) => setState(() {
        _l = l;
        _salah = null;
      });

  void _kirim() {
    FocusScope.of(context).unfocus();
    if (!_emailOk(_e.text)) return setState(() => _salah = 'Masukkan alamat email yang valid.');
    // Tautan lewat email butuh layanan pengirim email, belum disambungkan.
    if (store.daring) return setState(() => _salah = 'Kirim tautan lewat email belum aktif. Hubungi pengelola BoothHub untuk membuat kata sandi baru.');
    if (!store.semuaAkun.any((a) => a.email.toLowerCase() == _e.text.trim().toLowerCase())) return setState(() => _salah = 'Email ini belum terdaftar di BoothHub.');
    _ke(2);
  }

  void _simpan() {
    if (_b.text.length < minSandi) return setState(() => _salah = 'Kata sandi minimal $minSandi karakter.');
    if (_b.text != _u.text) return setState(() => _salah = 'Kedua kata sandi belum sama.');
    store.gantiSandi(_e.text, _b.text);
    showInfo(context, 'Kata sandi baru tersimpan. Silakan masuk.');
    balik(context, '/masuk');
  }

  void _kembali() => _l == 1 ? balik(context, '/masuk') : _ke(_l - 1);

  @override
  void dispose() {
    _e.dispose();
    _b.dispose();
    _u.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    void u() => setState(() => _salah = null);
    return PopScope(
      canPop: _l == 1,
      onPopInvokedWithResult: (sudah, _) {
        if (!sudah) _kembali();
      },
      child: _Neu(
        kepala: Align(alignment: Alignment.centerLeft, child: NeuCard(size: 40, onTap: _kembali, child: const Ic(Symbols.arrow_back, size: 20))),
        kaki: 'Daftar • Pilih Booth • Jualan',
        isi: [
          ganti(
            _l,
            switch (_l) {
              1 => col([
                  _judul(context, 'Lupa Kata Sandi', 'Masukkan email akunmu. Kami kirim tautan untuk membuat kata sandi baru.', kecil: false),
                  kolom('Email', _IsianNeu(_e, Symbols.mail, 'nama@email.com', keyboard: TextInputType.emailAddress, ubah: u, selesai: _kirim), wajib: true),
                  if (_salah != null) kotakSalah(_salah!),
                  _TombolNeu('Kirim Tautan', _kirim, aktif: _e.text.trim().isNotEmpty),
                ], g: 16, min: true),
              2 => col([
                  NeuCard(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                    child: col([
                      const Box(width: 72, height: 72, radius: 24, color: AppColors.primaryContainer, alignment: Alignment.center, child: Ic(Symbols.mark_email_read, size: 36, color: AppColors.primary)),
                      teks('Cek Email Kamu', AppText.display, a: TextAlign.center),
                      teksTebal('Tautan dikirim ke *${_e.text.trim()}*. Cek juga folder spam.', AppText.bodyMd.c(redup), a: TextAlign.center),
                    ], g: 10, center: true, min: true),
                  ),
                  _TombolNeu('Kembali ke Masuk', () => balik(context, '/masuk'), icon: Symbols.login),
                  _ajak('Belum masuk?', 'Kirim ulang', () => showInfo(context, 'Tautan dikirim ulang ke ${_e.text.trim()}.')),
                  catatanKotak('Versi contoh belum mengirim email sungguhan.', icon: Symbols.info),
                  PillButton(label: 'Buka tautan contoh', trailing: Symbols.arrow_forward, iconSize: 18, expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () => _ke(3)),
                ], g: 16, min: true),
              _ => col([
                  _judul(context, 'Buat Kata Sandi Baru', 'Untuk ${_e.text.trim()}', kecil: false),
                  kolom('Kata sandi baru', _IsianNeu(_b, Symbols.lock, 'Minimal $minSandi karakter', sandi: true, ubah: u)),
                  kolom('Ulangi kata sandi', _IsianNeu(_u, Symbols.lock_reset, 'Ulangi kata sandi', sandi: true, ubah: u, selesai: _simpan)),
                  if (_salah != null) kotakSalah(_salah!),
                  _TombolNeu('Simpan', _simpan, aktif: _b.text.isNotEmpty && _u.text.isNotEmpty, icon: Symbols.check),
                ], g: 16, min: true),
            },
          ),
        ],
      ),
    );
  }
}
