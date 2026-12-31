import 'package:boothhub/app/router.dart';
import 'package:boothhub/features/umkm/katalog.dart';
import 'package:boothhub/widgets/kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bantu.dart';

/// Alur utama tiap peran, dijalankan lewat layar seperti dipakai orang:
/// mengetik, menekan tombol, lalu melihat hasilnya.
void main() {
  setUpAll(muatHuruf);

  Future<void> tunggu(WidgetTester t, [int n = 5]) async {
    for (var i = 0; i < n; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> tekan(WidgetTester t, String s, {bool awal = false}) async {
    final f = find.textContaining(s, findRichText: true).hitTestable();
    expect(f, findsWidgets, reason: 'Tombol "$s" tidak ada di ${appRouter.state.uri}');
    await t.tap(awal ? f.first : f.last);
    await tunggu(t);
  }

  Future<void> isi(WidgetTester t, String petunjuk, String teks, {int ke = 0}) async {
    final f = find.byWidgetPredicate((w) => w is TextField && (w.decoration?.hintText ?? '').startsWith(petunjuk)).hitTestable();
    expect(f, findsWidgets, reason: 'Kolom "$petunjuk" tidak ada');
    await t.enterText(f.at(ke), teks);
    await t.pump(const Duration(milliseconds: 100));
  }

  void ada(String s) => expect(find.textContaining(s, findRichText: true), findsWidgets, reason: 'Harus ada tulisan "$s" di ${appRouter.state.uri}');
  String alamat() => '${appRouter.state.uri}';

  Future<void> mulai(WidgetTester t, String akun, String ke, String fase) async {
    t.view.physicalSize = const Size(400, 4200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await buka(t, akun, ke, fase);
  }

  Future<void> selesai(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  }

  Future<void> masukAkun(WidgetTester t, String email, String sandi, String tujuan) async {
    store.keluar();
    appRouter.go('/masuk');
    await tunggu(t);
    await isi(t, 'Email atau', email);
    await isi(t, 'Kata Sandi', sandi);
    await tekan(t, 'Masuk', awal: true);
    if (tujuan.isNotEmpty) {
      appRouter.go(tujuan);
      await tunggu(t);
    }
  }

  /// Mengisi 3 langkah pendaftaran dan mengirimnya. Mengembalikan kode daftar.
  Future<String> daftarEvent(WidgetTester t, String booth, {bool baru = false}) async {
    if (baru) {
      await isi(t, 'Contoh: Pecel', 'Batik Ayu');
      await tekan(t, 'Fashion');
      await isi(t, 'Nama produk', 'Kemeja batik');
      await isi(t, 'Harga', '150000');
    }
    await tekan(t, 'Simpan & Lanjut Pilih Paket');
    ada('Rekomendasi Paket untuk Usahamu');
    await tekan(t, 'Pilih Booth');
    await tekan(t, booth);
    await tekan(t, 'Pilih Booth Ini');
    await tekan(t, 'Saya menyetujui seluruh');
    await tekan(t, 'Saya memahami bahwa');
    await tekan(t, 'Kirim Pendaftaran');
    await tunggu(t);
    expect(alamat(), startsWith('/status/'));
    return alamat().split('/').last;
  }

  /// Panitia memeriksa lalu mengirim tagihan, UMKM membukanya dari Riwayat.
  Future<void> panitiaKonfirmasi(WidgetTester t, String id) async {
    final org = store.event(store.daftar(id)!.eventId)!.orgId;
    final eo = store.semuaAkun.where((a) => a.orgId == org).firstOrNull;
    if (eo == null) return store.terima(store.daftar(id)!);
    await masukAkun(t, eo.email, eo.m.s('sandi'), '/eo/pendaftar/$id');
    await tekan(t, 'Konfirmasi & Kirim Tagihan');
  }

  Future<void> bayarTagihan(WidgetTester t, String id) async {
    ada('Selesaikan Pembayaran Tagihan');
    ada('Batas Pembayaran');
    await tekan(t, 'Kirim Bukti Pembayaran');
    ada('Unggah bukti pembayaran dulu');
    expect(store.daftar(id)!.tahap, Tahap.tagihan, reason: 'Tanpa bukti, tiket tidak terbit');
    await tekan(t, 'Pilih foto bukti');
    await tekan(t, 'Pakai bukti contoh');
    await tekan(t, 'Kirim Bukti Pembayaran');
    await tunggu(t, 10);
    final d = store.daftar(id)!;
    expect(d.lunas, false, reason: 'Panitia harus mengecek pembayaran dulu');
    expect(d.cekBayar, true);
    ada('Pembayaran Sedang Dicek Panitia');
    for (final r in ['tiket', 'panduan']) {
      appRouter.go('/$r/$id');
      await tunggu(t);
      expect(alamat(), '/status/$id', reason: '$r belum boleh dibuka');
    }
  }

  /// Panitia mencocokkan uang masuk, lalu tiket QR dan panduan terbuka.
  Future<void> panitiaCekBayar(WidgetTester t, String id, String email, String sandi) async {
    final d = store.daftar(id)!, org = store.event(d.eventId)!.orgId;
    final eo = store.semuaAkun.where((a) => a.orgId == org).firstOrNull;
    if (eo == null) {
      store.terimaBayar(d);
      await tunggu(t);
    } else {
      await masukAkun(t, eo.email, eo.m.s('sandi'), '/eo/pendaftar/$id');
      ada('Cek Pembayaran');
      await tekan(t, 'Konfirmasi & Terbitkan Tiket');
      ada('Centang kedua pengecekan dulu');
      expect(store.daftar(id)!.lunas, false);
      await tekan(t, 'sudah masuk');
      await tekan(t, 'Nama pengirim dan tanggal');
      await tekan(t, 'Konfirmasi & Terbitkan Tiket');
      expect(store.daftar(id)!.tahap, Tahap.lunas);
      await masukAkun(t, email, sandi, '/tiket/$id');
    }
    expect(store.daftar(id)!.tahap, Tahap.lunas);
    ada('Tiket Booth Kamu Sudah Aktif');
    appRouter.go('/panduan/$id');
    await tunggu(t);
    expect(alamat(), '/panduan/$id');
  }

  String kosong(String ev, [int i = 0]) {
    final e = store.event(ev)!;
    return e.booth.where((b) => store.statusBooth(e, b) == StatusBooth.kosong).elementAt(i).kode;
  }

  testWidgets('UMKM baru: lihat event tanpa akun, daftar akun, daftar event, bayar, dapat tiket', (t) async {
    await mulai(t, '', '/event/ev4', 'sebelum');
    await tekan(t, 'syarat dan ketentuan kepesertaan');
    await tekan(t, 'Daftar Event Ini');
    expect(alamat(), startsWith('/masuk'));
    await tekan(t, 'Daftar sekarang');
    await isi(t, 'Nama Lengkap', 'Ayu Lestari');
    await isi(t, 'Nomor WhatsApp', '081234567000');
    await isi(t, 'Email', 'ayu@contoh.id');
    await isi(t, 'Kata Sandi (min', 'rahasia1');
    await tekan(t, 'Daftar Sekarang');
    expect(store.akun?.nama, 'Ayu Lestari');
    expect(alamat(), '/daftar-event/ev4', reason: 'Langsung lanjut ke event yang tadi dipilih');
    final id = await daftarEvent(t, kosong('ev4'), baru: true);
    final d = store.daftar(id)!, e = store.event('ev4')!;
    expect(d.tahap, Tahap.menunggu, reason: 'Panitia harus memeriksa dulu');
    ada('Pendaftaran Sedang Diperiksa');
    // Pedagang baju tidak diarahkan ke paket listrik besar.
    expect(d.harga, e.paket.map((p) => p.harga).reduce((a, b) => a < b ? a : b));
    await panitiaKonfirmasi(t, id);
    expect(store.daftar(id)!.tahap, Tahap.tagihan);
    expect(store.daftar(id)!.batasBayar, 0, reason: 'Waktu 30 menit belum berjalan');
    await masukAkun(t, 'ayu@contoh.id', 'rahasia1', '/riwayat');
    await tekan(t, 'Bayar Tagihan');
    expect(store.daftar(id)!.batasBayar, greaterThan(0));
    await bayarTagihan(t, id);
    await panitiaCekBayar(t, id, 'ayu@contoh.id', 'rahasia1');
    await selesai(t);
  });

  testWidgets('Seleksi manual: UMKM menunggu, panitia minta perbaikan lalu menerima, UMKM bayar', (t) async {
    await mulai(t, 'u1', '/daftar-event/ev3', 'sebelum');
    final id = await daftarEvent(t, kosong('ev3'));
    expect(store.daftar(id)!.tahap, Tahap.menunggu);
    await masukAkun(t, 'budi@karyafest.id', 'karyafest123', '/eo/pendaftar/$id');
    await isi(t, 'Contoh: Menu', 'Foto produk kurang jelas');
    await tekan(t, 'Minta Perbaikan');
    expect(store.daftar(id)!.m['perbaikan'], true);
    await masukAkun(t, 'mboksri@umkm.id', 'mboksri123', '/status/$id');
    await tekan(t, 'Perbaiki Sekarang');
    await tekan(t, 'Kirim Perbaikan');
    expect(store.daftar(id)!.m['perbaikan'], false);
    await masukAkun(t, 'budi@karyafest.id', 'karyafest123', '/eo/pendaftar/$id');
    await tekan(t, 'Konfirmasi & Kirim Tagihan');
    if (store.daftar(id)!.tahap != Tahap.tagihan) await tekan(t, 'Ya');
    expect(store.daftar(id)!.tahap, Tahap.tagihan);
    await masukAkun(t, 'mboksri@umkm.id', 'mboksri123', '/status/$id');
    await bayarTagihan(t, id);
    // Bukti tidak sesuai: harus ada alasan, lalu UMKM mengunggah ulang.
    await masukAkun(t, 'budi@karyafest.id', 'karyafest123', '/eo/pendaftar/$id');
    await tekan(t, 'Minta Unggah Ulang Bukti');
    expect(store.daftar(id)!.cekBayar, true, reason: 'Alasan wajib diisi');
    await isi(t, 'Contoh: Nominal', 'Nominal kurang Rp20.000');
    await tekan(t, 'Minta Unggah Ulang Bukti');
    expect(store.daftar(id)!.belumBayar, true);
    expect(store.daftar(id)!.batasBayar, 0);
    await masukAkun(t, 'mboksri@umkm.id', 'mboksri123', '/status/$id');
    ada('Nominal kurang Rp20.000');
    expect(store.daftar(id)!.batasBayar, greaterThan(0), reason: 'Waktu bayar baru');
    await bayarTagihan(t, id);
    await panitiaCekBayar(t, id, 'mboksri@umkm.id', 'mboksri123');
    await selesai(t);
  });

  testWidgets('Selama pembayaran dicek: tidak kedaluwarsa, tiket terbuka sendiri, batal berarti hangus', (t) async {
    await mulai(t, 'u1', '/status/BTH-2026-0202', 'hariH');
    final d = store.daftar('BTH-2026-0202')!;
    await bayarTagihan(t, d.id);
    store.periksaWaktu();
    expect(d.cekBayar, true);
    store.terimaBayar(d);
    await tunggu(t);
    expect(alamat(), '/tiket/${d.id}', reason: 'Layar yang terbuka pindah ke tiket');
    ada('Tiket Booth Kamu Sudah Aktif');
    d.tahap = Tahap.tagihan;
    d.m['cekBayar'] = true;
    store.batalkan(d);
    expect(d.tahap, Tahap.batal);
    expect(d.alasan, contains('tidak dikembalikan'));
    await selesai(t);
  });

  testWidgets('Waktu bayar: 30 menit sejak tagihan dibuka dan 24 jam sejak tagihan dikirim', (t) async {
    await mulai(t, 'u1', '/daftar-event/ev4', 'sebelum');
    final id = await daftarEvent(t, kosong('ev4'));
    store.terima(store.daftar(id)!);
    final d = store.daftar(id)!, booth = d.booth;
    d.m['batasBayar'] = 0;
    d.m['batasMulai'] = AppStore.ms - 1;
    store.periksaWaktu();
    await tunggu(t);
    expect(store.daftar(id)!.tahap, Tahap.kedaluwarsa);
    ada('Waktu Bayar Habis');
    final e = store.event('ev4')!;
    expect(store.statusBooth(e, e.booth.firstWhere((b) => b.kode == booth)), StatusBooth.kosong, reason: 'Booth kembali kosong');
    await tekan(t, 'Daftar Ulang');
    final id2 = await daftarEvent(t, booth);
    store.terima(store.daftar(id2)!);
    await tunggu(t);
    expect(store.daftar(id2)!.batasBayar, greaterThan(0), reason: 'Waktu berjalan saat tagihan dibuka');
    store.daftar(id2)!.m['batasBayar'] = AppStore.ms - 1;
    store.periksaWaktu();
    expect(store.daftar(id2)!.tahap, Tahap.kedaluwarsa);
    await selesai(t);
  });

  testWidgets('Batal sesudah bayar: uang hangus, booth dilepas', (t) async {
    await mulai(t, 'u1', '/status/BTH-2026-0201', 'sebelum');
    await tekan(t, 'Batalkan Pendaftaran');
    ada('hangus');
    await tekan(t, 'Ya, Batalkan & Lepas Booth');
    expect(store.daftar('BTH-2026-0201')!.tahap, Tahap.batal);
    expect(store.tabel('refund').where((r) => r.s('daftarId') == 'BTH-2026-0201'), isEmpty);
    await selesai(t);
  });

  testWidgets('Hari-H: UMKM lapor kendala, panitia menugaskan korlap dan menyelesaikan', (t) async {
    await mulai(t, 'u1', '/kendala', 'hariH');
    final n = store.semuaKendala.length;
    await tekan(t, 'Listrik', awal: true);
    await t.enterText(find.byType(TextField).hitTestable().first, 'Listrik booth mati sejak jam 4');
    await tekan(t, 'Kirim Laporan');
    expect(store.semuaKendala.length, n + 1);
    final k = store.semuaKendala.firstWhere((k) => k.isi.contains('mati sejak jam 4'));
    await masukAkun(t, 'budi@karyafest.id', 'karyafest123', '');
    if (store.event(k.eventId)!.orgId == 'o1') {
      appRouter.go('/eo/kendala/${k.id}');
      await tunggu(t);
      ada('Listrik booth mati');
      await tekan(t, 'Selesai');
      await tekan(t, 'Simpan Status');
      expect(store.kendala(k.id)!.status, 'Selesai');
    }
    // Yang belum ditangani lewat 2 jam naik ke pemilik.
    store.ubah(() => k.m
      ..['status'] = 'Baru'
      ..['ms'] = AppStore.ms - 3 * 3600000);
    final l = store.laporan.length;
    store.periksaWaktu();
    expect(store.laporan.length, l + 1);
    await selesai(t);
  });

  testWidgets('Sesudah event: UMKM memberi ulasan dan panitia melihatnya', (t) async {
    await mulai(t, 'u1', '/ulasan/BTH-2026-0140', 'hariH');
    await t.enterText(find.byType(TextField).hitTestable().last, 'Ramai dan panitianya ramah');
    await tekan(t, 'Kirim Rating & Ulasan');
    expect(store.tabel('ulasan').any((u) => u.s('isi') == 'Ramai dan panitianya ramah'), isTrue);
    await selesai(t);
  });

  testWidgets('Panitia: check-in dengan kode tiket, kode dobel ditolak', (t) async {
    await mulai(t, 'e1', '/eo/scan', 'hariH');
    final d = store.daftarEvent('ev1').firstWhere((d) => d.lunas && d.hadir['${store.hariKe(store.event('ev1')!)}'] == null);
    final kolom = find.byType(TextField).hitTestable().last;
    await t.enterText(kolom, d.tiket);
    await tekan(t, 'Cek Kode');
    expect(d.hadir['${store.hariKe(store.event('ev1')!)}'], isNotNull);
    await t.enterText(find.byType(TextField).hitTestable().last, d.tiket);
    await tekan(t, 'Cek Kode');
    ada('sudah check-in');
    await selesai(t);
  });

  testWidgets('Panitia membatalkan event: semua UMKM yang sudah bayar kembali 100%', (t) async {
    await mulai(t, 'e1', '/eo/event/ev1/batal', 'hariH');
    final lunas = store.daftarEvent('ev1').where((d) => d.tahap == Tahap.lunas || d.cekBayar).toList(), total = lunas.fold(0, (a, d) => a + d.harga);
    await tekan(t, 'Saya memahami event');
    await tekan(t, 'Batalkan Event & Proses Refund');
    await tekan(t, 'Ya, batalkan event');
    expect(store.event('ev1')!.status, 'batal');
    final r = store.tabel('refund').where((r) => r.s('eventId') == 'ev1').toList();
    expect(r.length, lunas.length);
    expect(r.fold(0, (a, x) => a + x.i('nominal')), total);
    await tekan(t, 'Buka Daftar Refund');
    await tekan(t, 'Tandai Sudah Dikembalikan', awal: true);
    await tekan(t, 'Ya, sudah');
    expect(store.tabel('refund').where((r) => r.b('selesai')), isNotEmpty);
    await selesai(t);
  });

  Future<void> buatEvent(WidgetTester t, String nama) async {
    await tekan(t, 'Pakai Contoh', awal: true);
    await isi(t, 'Contoh: Pasar Ramadan', nama);
    await isi(t, 'Ceritakan event', 'Bazar makanan dan kerajinan warga.');
    for (final i in [0, 0]) {
      await t.tap(find.text('Pilih tanggal').hitTestable().at(i));
      await tunggu(t);
      await tekan(t, '28');
      if (find.text('OK').evaluate().isNotEmpty) await tekan(t, 'OK');
      if (find.text('Pilih').evaluate().isNotEmpty) await tekan(t, 'Pilih');
    }
    await isi(t, 'Contoh: Halaman', 'Lapangan Kota');
    await isi(t, 'Contoh: Laweyan', 'Banjarsari, Surakarta');
    await tekan(t, 'Pakai Contoh Surat');
    await tekan(t, 'Lanjut ke Denah');
    await tekan(t, 'Lanjut ke Paket');
    await tekan(t, 'Lanjut ke Ajukan');
    await isi(t, 'https', 'https://drive.google.com/file/d/contoh');
    await tekan(t, 'Ajukan Event');
  }

  testWidgets('Panitia baru: event dicek pemilik dulu, lalu tayang di katalog', (t) async {
    await mulai(t, '', '/daftar?sebagai=panitia', 'hariH');
    await isi(t, 'Nama Penyelenggara', 'Warga Kreatif');
    await isi(t, 'NIB', '9120001234567');
    await isi(t, 'Email', 'warga@contoh.id');
    await isi(t, 'Nomor WhatsApp', '081298765432');
    await isi(t, 'Kata Sandi', 'rahasia1');
    await tekan(t, 'Daftar Sebagai Panitia');
    expect(alamat(), '/eo');
    appRouter.go('/eo/event/baru');
    await tunggu(t);
    await buatEvent(t, 'Bazar Warga Kreatif');
    final e = store.semuaEvent.firstWhere((e) => e.nama == 'Bazar Warga Kreatif');
    expect(e.status, isNot('tayang'));
    expect(store.katalog.any((x) => x.id == e.id), isFalse);
    ada('Sedang Dicek');
    store.keluar();
    await masukAkun(t, 'admin@boothhub.id', 'pemilik123', '');
    expect(alamat(), '/pemilik');
    ada('Warga Kreatif');
    final o = store.semuaOrg.firstWhere((o) => o.nama == 'Warga Kreatif');
    store.putuskanOrg(o, 'terverifikasi');
    store.putuskanEvent(store.event(e.id)!, true);
    expect(store.katalog.any((x) => x.id == e.id), isTrue);
    await selesai(t);
  });

  testWidgets('Panitia lama: event tetap ditinjau pemilik; yang dibekukan tidak bisa', (t) async {
    await mulai(t, 'e1', '/eo/event/baru', 'hariH');
    await buatEvent(t, 'Bazar Cepat Tayang');
    expect(store.semuaEvent.firstWhere((e) => e.nama == 'Bazar Cepat Tayang').status, 'ditinjau');
    store.putuskanOrg(store.org('o1')!, 'dibekukan', alasan: 'Uji');
    await expectLater(store.ajukanEvent({'nama': 'X'}), throwsA(isA<Galat>()));
    await selesai(t);
  });

  testWidgets('Pemilik: tinjau event, setujui panitia, tangani laporan', (t) async {
    await mulai(t, 'p1', '/pemilik/tinjau', 'hariH');
    final n = store.katalog.length;
    await tekan(t, 'Konfirmasi & Tayangkan', awal: true);
    if (store.katalog.length == n) await tekan(t, 'Ya');
    expect(store.katalog.length, n + 1);
    appRouter.go('/pemilik');
    await tunggu(t);
    final m = store.semuaOrg.where((o) => o.status == 'terverifikasi').length;
    await tekan(t, 'Setujui', awal: true);
    if (store.semuaOrg.where((o) => o.status == 'terverifikasi').length == m) await tekan(t, 'Ya');
    expect(store.semuaOrg.where((o) => o.status == 'terverifikasi').length, m + 1);
    appRouter.go('/pemilik/laporan');
    await tunggu(t);
    await isi(t, 'Tulis hasil', 'Panitia sudah mengirim uangnya.');
    await t.tap(find.text('Tandai Selesai').hitTestable().first);
    await tunggu(t);
    expect(store.laporan.where((l) => l.s('hasil').contains('mengirim uangnya')), isNotEmpty);
    await selesai(t);
  });

  testWidgets('Data tersimpan dan terbaca lagi', (t) async {
    await mulai(t, 'u1', '/beranda', 'hariH');
    store.simpanEvent('ev5');
    final ada0 = store.tersimpan('ev5');
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(store.init);
    expect(store.tersimpan('ev5'), ada0);
    await selesai(t);
  });

  for (final (peran, email, sandi, beranda, profil) in [
    ('UMKM', 'mboksri@umkm.id', 'mboksri123', '/beranda', '/profil'),
    ('Panitia', 'budi@karyafest.id', 'karyafest123', '/eo', '/eo/profil'),
    ('Pemilik', 'admin@boothhub.id', 'pemilik123', '/pemilik', '/pemilik/profil'),
  ]) {
    testWidgets('$peran: splash, masuk di halaman yang sama ke beranda, keluar kembali ke halaman masuk', (t) async {
      await mulai(t, '', '/', 'hariH');
      await tunggu(t, 15);
      expect(alamat(), '/kenalan', reason: 'Pengguna baru melihat perkenalan');
      await tekan(t, 'Lewati');
      expect(alamat(), '/masuk');
      await tekan(t, 'Masuk sebagai Tamu');
      expect(alamat(), '/beranda', reason: 'Tamu tetap boleh melihat katalog');
      await tekan(t, 'Masuk', awal: true);
      expect(alamat(), '/masuk');
      await isi(t, 'Email atau', email);
      await isi(t, 'Kata Sandi', 'salah12345');
      await tekan(t, 'Masuk', awal: true);
      expect(alamat(), '/masuk', reason: 'Sandi salah tidak boleh masuk');
      await masukAkun(t, email, sandi, '');
      expect(alamat(), beranda);
      appRouter.go('/masuk');
      await tunggu(t);
      expect(alamat(), beranda, reason: 'Yang sudah masuk tidak melihat halaman masuk lagi');
      appRouter.go(profil);
      await tunggu(t);
      await tekan(t, 'Keluar');
      if (peran != 'UMKM') await tekan(t, 'Ya, keluar');
      expect(store.akun, isNull);
      expect(alamat(), '/masuk');
      appRouter.go(profil);
      await tunggu(t);
      expect(alamat(), startsWith('/masuk'), reason: 'Sesudah keluar, halaman akun tertutup');
      await selesai(t);
    });
  }

  testWidgets('Tiap peran tidak bisa membuka halaman peran lain', (t) async {
    await mulai(t, 'u1', '/beranda', 'hariH');
    for (final (akun, l, rumah) in [
      ('u1', ['/eo', '/eo/scan', '/pemilik', '/pemilik/fee'], '/beranda'),
      ('e1', ['/riwayat', '/daftar-event/ev4', '/pemilik'], '/eo'),
      ('p1', ['/riwayat', '/eo', '/eo/laporan'], '/pemilik'),
    ]) {
      for (final a in l) {
        store.ubah(() => store.db['sesi'] = akun);
        appRouter.go(a);
        await tunggu(t, 2);
        expect(alamat(), rumah, reason: '$akun membuka $a');
      }
    }
    await selesai(t);
  });

  testWidgets('Lupa kata sandi: tiga langkah lalu masuk dengan sandi baru', (t) async {
    await mulai(t, '', '/lupa', 'hariH');
    await isi(t, 'nama@email', 'mboksri@umkm.id');
    await tekan(t, 'Kirim');
    await tekan(t, 'Buka tautan contoh');
    await isi(t, 'Minimal', 'sandibaru9');
    await isi(t, 'Ulangi kata', 'sandibaru9');
    await tekan(t, 'Simpan');
    await masukAkun(t, 'mboksri@umkm.id', 'mboksri123', '');
    expect(alamat(), '/masuk', reason: 'Sandi lama tidak berlaku');
    await masukAkun(t, 'mboksri@umkm.id', 'sandibaru9', '');
    expect(alamat(), '/beranda');
    await selesai(t);
  });

  testWidgets('Sudah masuk: splash langsung ke beranda peran', (t) async {
    for (final (akun, rumah) in [('u1', '/beranda'), ('e1', '/eo'), ('p1', '/pemilik')]) {
      await mulai(t, akun, '/', 'hariH');
      await tunggu(t, 15);
      expect(alamat(), rumah);
    }
    await selesai(t);
  });

  testWidgets('Semua Event: saring lokasi dan paket yang cocok dengan alat', (t) async {
    await mulai(t, 'u1', '/jelajahi', 'hariH');
    final s = SaringEvent(), semua = s.hasil().length;
    s.daya = 'alatku';
    final cocok = s.hasil();
    expect(cocok, isNotEmpty);
    expect(cocok.every((e) => e.paket.any((p) => p.watt >= SaringEvent.wattku)), isTrue);
    s
      ..daya = ''
      ..kota = 1;
    expect(s.hasil().length, lessThan(semua));
    await selesai(t);
  });

  testWidgets('Fee: tagihan terbit sesudah event, panitia kirim bukti, pemilik tandai lunas', (t) async {
    await mulai(t, 'e1', '/eo', 'selesai');
    store.periksaWaktu();
    Json f() => store.fee.firstWhere((f) => f.s('eventId') == 'ev1');
    final masuk = store.daftarEvent('ev1').where((d) => d.lunas).fold(0, (a, d) => a + d.harga);
    expect(f().i('fee'), (masuk * .4).round());
    final n = store.fee.length;
    store.periksaWaktu();
    expect(store.fee.length, n, reason: 'Tidak dibuat dua kali');
    // Tagihan lain dilunasi dulu supaya hanya satu yang tampil.
    for (final x in store.fee.where((x) => x.s('orgId') == 'o1' && x.s('eventId') != 'ev1')) {
      x['status'] = 'Lunas';
    }
    appRouter.go('/eo/fee');
    await tunggu(t);
    await tekan(t, 'Unggah Bukti Bayar Fee');
    await tekan(t, 'Pakai bukti contoh');
    await tekan(t, 'Kirim Bukti Bayar Fee');
    expect(f().s('status'), 'Perlu Dicek');
    await masukAkun(t, 'admin@boothhub.id', 'pemilik123', '/pemilik/fee');
    await tekan(t, f().s('event'));
    await tekan(t, 'Tandai Lunas');
    expect(f().s('status'), 'Lunas');
    await selesai(t);
  });
}
