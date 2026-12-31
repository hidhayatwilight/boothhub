import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import 'common.dart';

/// Kerangka halaman mobile: latar penuh, konten maksimal 448px di tengah
/// (sama dengan `max-w-md mx-auto` di desain), bisa digulir, dengan
/// tinggi minimum setinggi layar.
///
/// [bottomBar] dipakai untuk navigasi bawah atau bilah aksi yang menempel
/// di bawah (`fixed bottom-0`), [overlay] untuk elemen dekoratif
/// (`absolute`) di belakang konten.
class MobilePage extends StatelessWidget {
  const MobilePage({
    super.key,
    required this.child,
    this.background = AppColors.surface,
    this.outerBackground,
    this.bottomBar,
    this.topBar,
    this.decoration,
    this.fillHeight = true,
    this.scroll = true,
    this.safeTop = true,
    this.floating,
    this.controller,
    this.lightStatusBar = false,
  });

  /// Ikon status bar putih (untuk halaman dengan foto gelap di atas).
  final bool lightStatusBar;

  /// Elemen yang mengambang di atas konten di bagian bawah
  /// (mis. navigasi bawah `fixed bottom-3`). Beri konten `pb-28`.
  final Widget? floating;
  final ScrollController? controller;

  final Widget child;
  final Color background;
  final Color? outerBackground;
  final Widget? bottomBar;
  final Widget? topBar;
  final Decoration? decoration;
  final bool fillHeight;
  final bool scroll;
  final bool safeTop;

  @override
  Widget build(BuildContext context) {
    // Latar/gradasi dilukis selebar layar penuh, konten tetap rapi di tengah
    // (maks. [kMaxContentWidth]) sehingga tidak ada pita kosong di kiri-kanan.
    final overlay = (lightStatusBar ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: DecoratedBox(
        decoration: decoration ?? BoxDecoration(color: outerBackground ?? background),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
            child: Material(
              type: MaterialType.transparency,
              child: DecoratedBox(
                decoration: const BoxDecoration(),
                child: SafeArea(
                  top: safeTop,
                  bottom: false,
                  child: Stack(
                    children: [
                      Column(
                        children: [
                          ?topBar,
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, c) {
                                final content = fillHeight
                                    ? ConstrainedBox(
                                        constraints: BoxConstraints(minHeight: c.maxHeight),
                                        child: IntrinsicHeight(child: child),
                                      )
                                    : child;
                                return scroll ? SingleChildScrollView(controller: controller, child: content) : content;
                              },
                            ),
                          ),
                          if (bottomBar != null) SafeArea(top: false, child: bottomBar!),
                        ],
                      ),
                      if (floating != null) Positioned(left: 0, right: 0, bottom: 0, child: SafeArea(top: false, child: floating!)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
