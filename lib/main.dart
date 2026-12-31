import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app/router.dart';
import 'data/awan.dart';
import 'data/store.dart';
import 'theme/app_colors.dart';
import 'theme/app_text.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Data dan akun ada di Supabase. `--dart-define=LOKAL=true` menjalankan
  // aplikasi dengan data contoh di perangkat saja, tanpa internet.
  final awan = const bool.fromEnvironment('LOKAL') ? null : await Awan.mulai();
  if (awan != null) AppImage.pengunduh = awan.unduh;
  await store.init(awan: awan);
  runApp(const BoothHubApp());
}

class BoothHubApp extends StatelessWidget {
  const BoothHubApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        locale: const Locale('id'),
        supportedLocales: const [Locale('id'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        title: 'BoothHub',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        themeMode: ThemeMode.light,
        scrollBehavior: const _SmoothScroll(),
        routerConfig: appRouter,
        builder: (context, child) {
          // Pesan yang bisa muncul di layar mana pun, misalnya perubahan gagal terkirim.
          store.kabarGalat = (p) {
            if (context.mounted) showInfo(context, p);
          };
          return _BingkaiHp(child: Stack(fit: StackFit.expand, children: [child!, const _Luring()]));
        },
      );
}

/// Garis kecil di bawah layar selama tidak ada internet.
class _Luring extends StatelessWidget {
  const _Luring();
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) => Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              alignment: Alignment.bottomCenter,
              child: !store.luring
                  ? const SizedBox(width: double.infinity)
                  : Container(
                      width: double.infinity,
                      color: AppColors.warningContainer,
                      padding: EdgeInsets.fromLTRB(16, 6, 16, 6 + MediaQuery.paddingOf(context).bottom),
                      child: Text('Tidak ada internet. Menampilkan data terakhir.', textAlign: TextAlign.center, style: AppText.labelSm.copyWith(color: AppColors.onWarningContainer)),
                    ),
            ),
          ),
        ),
      );
}

/// Di HP aplikasi memenuhi layar. Di jendela lebar (laptop, tablet) aplikasi
/// tampil sebagai satu kolom selebar HP di tengah, termasuk lembar dan dialog,
/// jadi tidak ada gambar atau latar yang terpotong di pinggir.
class _BingkaiHp extends StatelessWidget {
  const _BingkaiHp({required this.child});
  final Widget child;
  static const lebar = 448.0, batas = 600.0;

  @override
  Widget build(BuildContext context) {
    final m = MediaQuery.of(context), isi = Scaffold(body: child);
    if (m.size.width <= batas) return isi;
    return ColoredBox(
      color: AppColors.surfaceContainerHigh,
      child: Center(
        child: DecoratedBox(
          decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x261B1C2E), blurRadius: 32)]),
          child: SizedBox(width: lebar, child: ClipRect(child: MediaQuery(data: m.copyWith(size: Size(lebar, m.size.height)), child: isi))),
        ),
      ),
    );
  }
}

/// Gulir memantul yang halus (seperti iOS) di semua platform, termasuk
/// bisa digeser dengan mouse saat dicoba di laptop. Batang gulir tidak tampil,
/// sama seperti di HP.
class _SmoothScroll extends MaterialScrollBehavior {
  const _SmoothScroll();
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) => child;
  @override
  Set<PointerDeviceKind> get dragDevices => {...super.dragDevices, PointerDeviceKind.mouse, PointerDeviceKind.trackpad};
}
