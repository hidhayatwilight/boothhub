import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kit.dart';
import '../../widgets/nav.dart';
import '../auth/presentasi.dart';
import '../umkm/detail_event.dart' show latarHalaman;

/// Rangka semua layar panitia. [kembali] null = memakai logo BoothHub EO.
class LayarEo extends StatelessWidget {
  const LayarEo({super.key, required this.isi, this.judul, this.kembali, this.nav, this.gap = 16, this.atas = 16, this.aksi, this.besar = false, this.bunyi = true});
  final List<Widget> isi;
  final String? judul, kembali;
  final int? nav;
  final double gap, atas;
  final Widget? aksi;
  final bool besar, bunyi;
  @override
  Widget build(BuildContext context) => MobilePage(
        fillHeight: false,
        decoration: latarHalaman,
        topBar: judul == null
            ? Box(
                color: AppColors.brandMist,
                customBorder: const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: row([
                  Expanded(child: GestureDetector(onLongPress: () => bukaPresentasi(context), child: row([const RoundedImage(Img.logo, width: 40, height: 40, radius: 12), Flexible(child: teks('BoothHub EO', AppText.headlineMd, max: 1))]))),
                  aksi ?? lonceng(context),
                ]),
              )
            : Kepala(judul!, gayaJudul: besar ? AppText.headlineMd : null, kembali: () => balik(context, kembali ?? '/eo'), aksi: aksi ?? (bunyi ? lonceng(context) : null)),
        floating: nav == null ? null : NavEo(nav!),
        child: Padding(padding: EdgeInsets.fromLTRB(16, atas, 16, nav == null ? 32 : 112), child: col(staggered(isi, stepMs: 40), g: gap, min: true)),
      );
}

Widget judulBesar(String a, [String? b, TextStyle? s]) => col([teks(a, AppText.display), if (b != null) teks(b, s ?? AppText.bodyMd, c: redup)], g: 4, min: true);

/// Kotak ikon kecil 36/40 dengan sudut 12.
Widget kotakIkon(IconData i, {Color bg = AppColors.primaryContainer, Color fg = AppColors.primary, double s = 40, double r = 12, bool isi = false}) => Box(width: s, height: s, radius: r, color: bg, alignment: Alignment.center, child: Ic(i, size: 20, color: fg, fill: isi));

/// Judul kartu berikon.
Widget judulIkon(IconData i, String t, {Widget? kanan}) => row([Ic(i, size: 20, color: AppColors.primary), Expanded(child: teks(t, AppText.titleMd)), ?kanan]);

/// Kotak rincian berlatar lembut.
Widget kotakLembut(List<Widget> isi, {double g = 8}) => Box(radius: 12, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.all(12), child: col(isi, g: g, min: true));

Widget barisKecil(String a, String b, {Color? warna}) => info(a, b, ks: AppText.labelSm.c(redup), vs: warna == null ? AppText.labelSm : AppText.labelSm.semibold, warna: warna);

/// Tombol garis putus untuk memilih berkas.
Widget pilihBerkas(IconData i, String t, VoidCallback f, {Widget? kanan, Widget? awal}) => Tap(
      onTap: f,
      child: DashedBox(
        color: AppColors.outline,
        fill: AppColors.surfaceContainerLow,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: row([awal ?? Ic(i, size: 18, color: AppColors.primary), Flexible(child: teks(t, AppText.labelSm, max: 1)), if (kanan != null) ...[const Spacer(), kanan]], tengah: kanan == null),
      ),
    );

/// Event milik panitia yang masih tayang.
List<EventB> get eventJalan => [for (final e in store.eventSaya) if (e.tayang) e];

(String, Color, Color) labelEvent(EventB e) => switch (e.status) {
      'draf' => ('Draf', AppColors.surfaceContainerHigh, AppColors.onSurfaceVariant),
      'ditinjau' => ('Ditinjau', AppColors.warningContainer, AppColors.onWarningContainer),
      'ditolak' => ('Perlu Perbaikan', AppColors.errorContainer, AppColors.onErrorContainer),
      'batal' => ('Dibatalkan', AppColors.errorContainer, AppColors.onErrorContainer),
      _ => switch (store.faseEvent(e)) {
          'selesai' => ('Selesai', AppColors.surfaceContainerHigh, AppColors.onSurfaceVariant),
          'hariH' => ('Berlangsung', AppColors.successContainer, AppColors.onSuccessContainer),
          _ => e.tutup ? ('Daftar Ditutup', AppColors.warningContainer, AppColors.onWarningContainer) : ('Pendaftaran', AppColors.primaryContainer, AppColors.onPrimaryContainer),
        },
    };

void bukaEvent(BuildContext context, EventB e) => context.push(e.status == 'ditinjau' || e.status == 'ditolak' ? '/eo/event/${e.id}/status' : '/eo/event/${e.id}');
