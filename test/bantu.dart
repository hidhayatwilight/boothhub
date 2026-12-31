import 'package:boothhub/app/router.dart';
import 'package:boothhub/data/store.dart';
import 'package:boothhub/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Huruf asli aplikasi, supaya ukuran teks di uji sama dengan di layar.
Future<void> muatHuruf() async {
  for (final (keluarga, berkas) in [
    ('RedHatText', ['assets/fonts/RedHatText-500.ttf', 'assets/fonts/RedHatText-600.ttf', 'assets/fonts/RedHatText-700.ttf']),
    ('InstrumentSans', ['assets/fonts/InstrumentSans-400.ttf', 'assets/fonts/InstrumentSans-500.ttf', 'assets/fonts/InstrumentSans-600.ttf', 'assets/fonts/InstrumentSans-700.ttf']),
    ('SourceCodePro', ['assets/fonts/SourceCodePro-500.ttf', 'assets/fonts/SourceCodePro-600.ttf']),
    ('packages/material_symbols_icons/MaterialSymbolsOutlined', ['packages/material_symbols_icons/lib/fonts/MaterialSymbolsOutlined.ttf']),
  ]) {
    final l = FontLoader(keluarga);
    for (final f in berkas) {
      l.addFont(rootBundle.load(f));
    }
    await l.load();
  }
}

/// (nama layar desain, akun, alamat, fase). Akun '' = belum masuk.
const layar = <(String, String, String, String)>[
  ('u00', '', '/', 'hariH'),
  ('katalog', '', '/beranda', 'hariH'),
  ('u02b', '', '/jelajahi', 'hariH'),
  ('u03', '', '/event/ev1', 'sebelum'),
  ('u01c', '', '/masuk', 'hariH'),
  ('u01d', '', '/daftar', 'hariH'),
  ('a3a', '', '/lupa', 'hariH'),
  ('u05_', 'u1', '/daftar-event/ev4', 'sebelum'),
  ('u05c', 'u1', '/daftar-event/ev5', 'sebelum'),
  ('u05g_sesi', 'u1', '/sesi-berakhir/ev4', 'hariH'),
  ('u05d2', 'u1', '/status/BTH-2026-0202', 'hariH'),
  ('u05d_', 'u1', '/status/BTH-2026-0195', 'hariH'),
  ('u05e_cekbayar', 'u1', '/status/BTH-2026-0202?cekbayar=1', 'hariH'),
  ('u05f', 'u1', '/status/BTH-2026-0201', 'hariH'),
  ('u05f-tiket', 'u1', '/tiket/BTH-2026-0201', 'hariH'),
  ('u05g_event', 'u1', '/status/BTH-2026-0140', 'hariH'),
  ('ulasan', 'u1', '/ulasan/BTH-2026-0140', 'hariH'),
  ('u06', 'u1', '/riwayat', 'hariH'),
  ('u04b', 'u1', '/profil', 'hariH'),
  ('u04_', 'u1', '/profil-usaha', 'hariH'),
  ('u04c', 'u1', '/ubah-profil', 'hariH'),
  ('u08', 'u1', '/notifikasi', 'hariH'),
  ('u11', 'u1', '/panduan/BTH-2026-0201', 'hariH'),
  ('u12', 'u1', '/kendala', 'hariH'),
  ('e01d', '', '/daftar?sebagai=panitia', 'hariH'),
  ('e02b', 'e1', '/eo', 'hariH'),
  ('e08_', 'e1', '/eo/pendaftar', 'hariH'),
  ('e08a', 'e1', '/eo/pendaftar/BTH-2026-0198', 'hariH'),
  ('e08c_cekbayar', 'e1', '/eo/pendaftar/BTH-2026-0183', 'hariH'),
  ('e08b', 'e1', '/eo/pendaftar/BTH-2026-0195', 'hariH'),
  ('e08c', 'e1', '/eo/pengumuman', 'hariH'),
  ('e09b', 'e1', '/eo/scan', 'hariH'),
  ('e09c', 'e1', '/eo/event/ev1/kehadiran', 'hariH'),
  ('e09_', 'e1', '/eo/kendala', 'hariH'),
  ('b15', 'e1', '/eo/kendala/knd-2', 'hariH'),
  ('e10_', 'e1', '/eo/laporan', 'hariH'),
  ('e10b', 'e1', '/eo/event/ev1/ulasan', 'hariH'),
  ('e11', 'e1', '/eo/evaluasi', 'hariH'),
  ('e12', 'e1', '/eo/notifikasi', 'hariH'),
  ('e13', 'e1', '/eo/fee', 'hariH'),
  ('e01c', 'e1', '/eo/profil', 'hariH'),
  ('e01b', 'e1', '/eo/organisasi', 'hariH'),
  ('b4_', 'e1', '/eo/event/ev1', 'hariH'),
  ('b12', 'e1', '/eo/event/ev1/panduan', 'hariH'),
  ('b16', 'e1', '/eo/event/ev1/batal', 'hariH'),
  ('b9b', 'e1', '/eo/event/ev1/status', 'hariH'),
  ('e03_', 'e1', '/eo/event/ev1/ubah', 'hariH'),
  ('e03b', 'e1', '/eo/event/ev1/ubah?langkah=2', 'hariH'),
  ('e03c', 'e1', '/eo/event/ev1/ubah?langkah=3', 'hariH'),
  ('e03d', 'e1', '/eo/event/ev1/ubah?langkah=4', 'hariH'),
  ('e03-baru', 'e1', '/eo/event/baru', 'hariH'),
  ('p02', 'p1', '/pemilik', 'hariH'),
  ('p03', 'p1', '/pemilik/tinjau', 'hariH'),
  ('p04', 'p1', '/pemilik/fee', 'hariH'),
  ('p05', 'p1', '/pemilik/analisis', 'hariH'),
  ('p06', 'p1', '/pemilik/parameter', 'hariH'),
  ('p07', 'p1', '/pemilik/profil', 'hariH'),
  ('p08', 'p1', '/pemilik/laporan', 'hariH'),
  ('p09', 'p1', '/pemilik/notifikasi', 'hariH'),
];

/// Membuka satu layar dengan data contoh yang masih baru.
Future<void> buka(WidgetTester t, String akun, String alamat, String fase) async {
  SharedPreferences.setMockInitialValues({});
  store.kembalikanContoh();
  store.fase = fase;
  store.ubah(() => store.db['sesi'] = akun);
  if (alamat.contains('cekbayar')) {
    store.daftar('BTH-2026-0202')!.m.addAll({'cekBayar': true, 'bukti': 'assets/images/bukti_qris.jpg', 'waktuBayar': '13 Mar 2026, 10:00 WIB'});
  }
  appRouter = buatRouter(alamat);
  await t.pumpWidget(BoothHubApp(key: UniqueKey()));
  for (var i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
}
