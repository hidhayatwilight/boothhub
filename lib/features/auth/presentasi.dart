import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kit.dart';

/// Lembar tersembunyi (tekan lama logo): pindah hari contoh dan peran saat
/// presentasi, tanpa menunggu tanggal sebenarnya.
Future<void> bukaPresentasi(BuildContext context) {
  final r = GoRouter.of(context);
  final daring = store.daring, boleh = !daring || store.peran == Peran.pemilik;
  return bukaLembar<void>(context, judul: 'Mode Presentasi', ikon: Symbols.slideshow, isi: (c, set) => [
        teks('Hari contoh', AppText.labelLg),
        if (boleh)
          for (final pilihan in [
            const [('sebelum', 'Sebelum event'), ('hariH', 'Hari-H'), ('selesai', 'Selesai')],
            if (daring) const [('asli', 'Pakai tanggal sebenarnya')],
          ])
            row([
              for (final (k, l) in pilihan) Expanded(child: Saring(l, store.fase == k, () => set(() => store.fase = k), px: 6)),
            ]),
        teks('Hari ini: ${tglTeks(store.sekarang, panjang: true)}', AppText.labelSm, c: redup),
        if (daring) teks(boleh ? 'Berlaku untuk semua orang yang memakai aplikasi.' : 'Hari contoh hanya bisa diganti oleh Pemilik sistem.', AppText.labelSm, c: redup),
        teks(daring ? 'Ganti akun' : 'Masuk sebagai', AppText.labelLg),
        for (final (id, email, i, l) in const [('u1', 'mboksri@umkm.id', Symbols.storefront, 'UMKM • Dapur Mbok Sri'), ('e1', 'budi@karyafest.id', Symbols.groups, 'Panitia • Karya Fest Indonesia'), ('p1', 'admin@boothhub.id', Symbols.admin_panel_settings, 'Pemilik sistem • Dian Pratama')])
          BarisMenu(i, l, onTap: () {
            Navigator.pop(c);
            // Tersambung ke server: tetap harus menulis kata sandinya.
            if (daring) {
              store.keluar();
              return r.go('/masuk?email=${Uri.encodeComponent(email)}');
            }
            r.go('/');
            store.ubah(() => store.db['sesi'] = id);
          }),
        if (boleh)
          PillButton(label: 'Kembalikan data contoh', leading: Symbols.restart_alt, variant: PillVariant.errorTonal, expand: true, onTap: () async {
            if (await tanya(c, 'Kembalikan data contoh?', daring ? 'Pendaftaran dan perubahan pada event contoh akan hilang di semua perangkat. Akun lain dan event yang mereka buat tetap ada.' : 'Semua akun, pendaftaran, dan perubahan yang dibuat di aplikasi ini akan hilang.', ya: 'Ya, kembalikan', bahaya: true) && c.mounted) {
              Navigator.pop(c);
              if (!daring) r.go('/');
              store.kembalikanContoh();
            }
          }),
      ], gap: 12);
}
