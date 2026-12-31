import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'kit.dart';

typedef _Menu = (IconData, String, String);

/// Navigasi bawah melayang, satu bentuk untuk ketiga peran.
class _NavMelayang extends StatelessWidget {
  const _NavMelayang(this.isi, this.aktif);
  final List<_Menu> isi;
  final int aktif;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Center(
          heightFactor: 1,
          child: Box(
            constraints: const BoxConstraints(maxWidth: 424),
            radius: 16,
            color: AppColors.surfaceContainerLowest,
            border: AppColors.outlineVariant,
            shadow: AppShadows.lg,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(children: [
              for (final (i, (ikon, nama, ke)) in isi.indexed)
                Expanded(
                  child: Tap(
                    onTap: () => context.go(ke),
                    child: Box(
                      constraints: const BoxConstraints(minHeight: 50),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 2, children: [
                        PilAktif(i == aktif, Ic(ikon, size: 22, fill: i == aktif, color: i == aktif ? AppColors.primary : AppColors.onSurface)),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: teks(nama, nama.contains('\n') ? AppText.px(10, lineHeight: 12, weight: i == aktif ? FontWeight.w600 : FontWeight.w500) : (i == aktif ? AppText.labelSm.semibold : AppText.labelSm), a: TextAlign.center, c: i == aktif ? AppColors.primary : AppColors.onSurface),
                        ),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
}

class NavUmkm extends StatelessWidget {
  const NavUmkm(this.aktif, {super.key});
  final int aktif;
  @override
  Widget build(BuildContext context) => _NavMelayang(const [(Symbols.home, 'Beranda', '/beranda'), (Symbols.explore, 'Jelajahi', '/jelajahi'), (Symbols.assignment, 'Riwayat', '/riwayat'), (Symbols.storefront, 'Profil', '/profil')], aktif);
}

class NavEo extends StatelessWidget {
  const NavEo(this.aktif, {super.key});
  final int aktif;
  @override
  Widget build(BuildContext context) => _NavMelayang(const [(Symbols.home, 'Beranda', '/eo'), (Symbols.fact_check, 'Pendaftaran', '/eo/pendaftar'), (Symbols.qr_code_scanner, 'Scan QR', '/eo/scan'), (Symbols.analytics, 'Laporan &\nAnalisis', '/eo/laporan'), (Symbols.person, 'Profil', '/eo/profil')], aktif);
}

/// Laporan UMKM ada di dalam menu Tinjau.
class NavPemilik extends StatelessWidget {
  const NavPemilik(this.aktif, {super.key});
  final int aktif;
  @override
  Widget build(BuildContext context) => _NavMelayang(const [(Symbols.home, 'Beranda', '/pemilik'), (Symbols.fact_check, 'Tinjau', '/pemilik/tinjau'), (Symbols.payments, 'Fee', '/pemilik/fee'), (Symbols.analytics, 'Analisis', '/pemilik/analisis'), (Symbols.person, 'Profil', '/pemilik/profil')], aktif);
}

/// Latar pil ikon aktif yang mengembang halus.
class PilAktif extends StatelessWidget {
  const PilAktif(this.aktif, this.child, {super.key});
  final bool aktif;
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: aktif ? 1 : 0),
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        builder: (_, v, c) => Box(radius: 99, color: AppColors.primaryContainer.withValues(alpha: v), padding: EdgeInsets.symmetric(horizontal: 8 + 6 * v, vertical: 2), child: c),
        child: child,
      );
}

/// Lonceng notifikasi dengan titik bila ada yang belum dibaca.
Widget lonceng(BuildContext context, {Color? border}) =>
    IkonBulat(Symbols.notifications, icon2: 22, bg: AppColors.surfaceContainerLowest, border: border ?? AppColors.outlineVariant, titik: store.belumBaca > 0, titikWarna: store.peran == Peran.pemilik ? AppColors.error : AppColors.primary, label: 'Notifikasi', onTap: () => context.push(switch (store.peran) { Peran.eo => '/eo/notifikasi', Peran.pemilik => '/pemilik/notifikasi', _ => '/notifikasi' }));

/// Kembali ke layar sebelumnya, atau ke [cadangan] bila tidak ada.
void balik(BuildContext context, String cadangan) => context.canPop() ? context.pop() : context.go(cadangan);
