import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';

const kunciKenalan = 'sudahKenalan';
const _tinta = AppColors.onSurface;

/// Tiga layar perkenalan, satu untuk tiap peran. Hanya muncul sekali.
class Kenalan extends StatefulWidget {
  const Kenalan({super.key});
  @override
  State<Kenalan> createState() => _KenalanState();
}

class _KenalanState extends State<Kenalan> {
  final _hal = PageController();
  int _i = 0;

  static const _latar = [AppColors.brandIndigo, Color(0xFFFFF1C9), Color(0xFFFCE3EF)];
  static const _isi = [
    ('Buat UMKM', 'Jualanmu butuh\ntempat mangkal?', 'Pilih bazar, ambil booth, bayar. Sisanya tinggal siapin dagangan.', 'Lanjut'),
    ('Buat panitia', 'Atur lapak,\nbukan balas chat.', 'Pendaftar, pembayaran, dan denah booth rapi di satu tempat.', 'Terus?'),
    ('Buat pemilik sistem', 'Ramai atau sepi,\nkelihatan semua.', 'Pantau event, fee, dan laporan tanpa minta rekap ke siapa-siapa.', 'Yuk mulai'),
  ];

  Future<void> _selesai() async {
    (await SharedPreferences.getInstance()).setBool(kunciKenalan, true);
    if (mounted) context.go('/masuk');
  }

  @override
  void dispose() {
    _hal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gelap = _i == 0;
    final warna = gelap ? Colors.white : _tinta;
    final (peran, judul, ket, tombol) = _isi[_i];
    return Material(
      color: Colors.transparent,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        color: _latar[_i],
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Text('BoothHub', style: AppText.headlineMd.copyWith(color: warna)),
                const Spacer(),
                TextButton(onPressed: _selesai, child: Text('Lewati', style: AppText.labelLg.copyWith(color: warna))),
              ]),
              const SizedBox(height: 16),
              Text(judul, style: AppText.px(32, lineHeight: 37, weight: FontWeight.w700).copyWith(fontFamily: AppText.headFamily, color: warna)),
              const SizedBox(height: 10),
              Text(ket, style: AppText.bodyMd.copyWith(color: warna)),
              Expanded(
                child: PageView(
                  controller: _hal,
                  onPageChanged: (i) => setState(() => _i = i),
                  children: const [
                    _Panggung(_Umkm()),
                    _Panggung(_Panitia()),
                    _Panggung(_Pemilik()),
                  ],
                ),
              ),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < 3; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.all(3),
                    width: i == _i ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(color: warna.withValues(alpha: i == _i ? 1 : .3), borderRadius: BorderRadius.circular(8)),
                  ),
              ]),
              const SizedBox(height: 8),
              Text(peran, textAlign: TextAlign.center, style: AppText.labelSm.copyWith(color: warna)),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: gelap ? AppColors.accentYellow : AppColors.brandIndigo,
                  foregroundColor: gelap ? _tinta : Colors.white,
                ),
                onPressed: _i == 2 ? _selesai : () => _hal.nextPage(duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic),
                child: Text(tombol),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Kanvas ilustrasi berukuran tetap yang mengecil di layar pendek.
class _Panggung extends StatelessWidget {
  const _Panggung(this.child);
  final Widget child;
  @override
  Widget build(BuildContext context) => Center(child: FittedBox(fit: BoxFit.scaleDown, child: SizedBox(width: 340, height: 330, child: child)));
}

Widget _stiker(Widget child, {double miring = 0, Color warna = Colors.white}) => Transform.rotate(
      angle: miring,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(16), border: Border.all(color: _tinta, width: 2.5), boxShadow: const [BoxShadow(color: _tinta, offset: Offset(4, 5))]),
        child: child,
      ),
    );

class _Umkm extends StatelessWidget {
  const _Umkm();
  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned(
          top: 20,
          left: 8,
          child: _stiker(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/images/event_bazar_malam.jpg', width: 170, height: 96, fit: BoxFit.cover)),
              const SizedBox(height: 6),
              Text('Bazar Malam', style: AppText.titleSm),
              Text('Booth A3 masih kosong', style: AppText.labelSm),
            ]),
            miring: -.08,
          ),
        ),
        const Positioned(right: 19, bottom: 11, child: _Maskot(172)),
        Positioned(right: 14, top: 62, child: _stiker(Text('Ambil!', style: AppText.headlineMd), miring: .14, warna: AppColors.accentYellowContainer)),
      ]);
}

/// Denah mini yang bisa diketuk untuk mengisi atau mengosongkan lapak.
class _Panitia extends StatefulWidget {
  const _Panitia();
  @override
  State<_Panitia> createState() => _PanitiaState();
}

class _PanitiaState extends State<_Panitia> {
  final _terisi = {0, 1, 3, 6};
  @override
  Widget build(BuildContext context) => Stack(alignment: Alignment.topCenter, children: [
        const Positioned(top: 12, child: _Maskot(130)),
        Positioned(
          top: 122,
          child: _stiker(
            SizedBox(
              width: 260,
              child: Column(children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (var i = 0; i < 8; i++)
                    GestureDetector(
                      onTap: () => setState(() => _terisi.contains(i) ? _terisi.remove(i) : _terisi.add(i)),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 59,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: _terisi.contains(i) ? AppColors.brandPeriwinkle : Colors.white, border: Border.all(color: _tinta, width: 2), borderRadius: BorderRadius.circular(10)),
                        child: Text('A${i + 1}', style: AppText.titleSm.copyWith(color: _terisi.contains(i) ? Colors.white : _tinta)),
                      ),
                    ),
                ]),
                const SizedBox(height: 10),
                Text('${_terisi.length} dari 8 terisi. Coba ketuk!', style: AppText.labelLg),
              ]),
            ),
          ),
        ),
      ]);
}

class _Pemilik extends StatelessWidget {
  const _Pemilik();
  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned(
          left: 6,
          top: 44,
          child: _stiker(
            SizedBox(
              width: 190,
              height: 190,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Minggu ini', style: AppText.titleMd),
                const Spacer(),
                Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  for (final t in const [46.0, 80.0, 62.0, 112.0, 140.0])
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: t),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutBack,
                      builder: (_, h, _) => Container(width: 28, height: h, decoration: BoxDecoration(color: t > 120 ? AppColors.accentPink : AppColors.brandLavender, border: Border.all(color: _tinta, width: 2), borderRadius: BorderRadius.circular(6))),
                    ),
                ]),
              ]),
            ),
            miring: -.05,
          ),
        ),
        const Positioned(right: 11, bottom: 17, child: _Maskot(140)),
        Positioned(right: 6, top: 28, child: _stiker(Text('Fee masuk', style: AppText.titleSm), miring: .12, warna: AppColors.successContainer)),
      ]);
}

/// Logo BoothHub sebagai maskot, mengambang pelan.
class _Maskot extends StatefulWidget {
  const _Maskot(this.ukuran);
  final double ukuran;
  @override
  State<_Maskot> createState() => _MaskotState();
}

class _MaskotState extends State<_Maskot> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tiga kali naik turun lalu diam, supaya tidak mengganggu.
    if (!MediaQuery.disableAnimationsOf(context) && _c.status == AnimationStatus.dismissed) {
      _c.repeat(reverse: true, count: 6);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.translate(offset: Offset(0, -10 * Curves.easeInOut.transform(_c.value)), child: child),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.ukuran * .23),
          child: Image.asset('assets/images/logo.png', width: widget.ukuran, height: widget.ukuran, fit: BoxFit.cover),
        ),
      );
}
