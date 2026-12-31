import 'package:boothhub/app/router.dart';
import 'package:boothhub/widgets/common.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bantu.dart';

/// Menekan setiap tombol di setiap layar, termasuk tombol di lembar, dialog,
/// dan bagian lipat yang baru muncul, lalu memastikan ada hasilnya: pindah
/// halaman, tampilan berubah, atau perangkat dipanggil (telepon, peta, berbagi).
///
/// Cepat: `flutter test test/tombol_test.dart --total-shards 4 --shard-index 0`
void main() {
  setUpAll(muatHuruf);

  // Pilihan yang memang sudah aktif saat layar dibuka, jadi menekannya lagi
  // tidak mengubah apa pun.
  const sudahAktif = <String>[
    'Semua', 'Baru', 'Menunggu', 'Membantu', 'Terapkan', 'Atur per Zona', 'Saran 1', 'Ringkasan', 'Batalkan Event', 'Sedang Ditangani', 'Pilih sendiri', //
    'EO Menunggu Verifikasi', 'BARU', 'A1', 'Atur Ulang', 'Kosongkan', 'Reset', 'Korlap', 'Lihat Semua', 'Tinjau Event', 'Laporan UMKM',
  ];
  // Menu bawah yang sedang dibuka, titik/bintang yang sedang terpilih, dan
  // unduhan gambar yang baru jalan di perangkat asli.
  const wajar = <String>['Beranda', 'Jelajahi', 'Riwayat', 'Profil', 'Pendaftaran', 'Scan QR', 'Laporan &Analisis', 'Tinjau', 'Fee', 'Analisis', 'Laporan', 'Unduh Tiket', 'Unduh Tiket QR', '(ikon 12)', '(ikon 5)', 'UMKM', 'Panitia'];

  String lokasi() => '${appRouter.routerDelegate.currentConfiguration.matches.map((m) => m.matchedLocation).join('>')} ${appRouter.routerDelegate.currentConfiguration.uri}';

  String tampak(WidgetTester t) {
    final b = StringBuffer(lokasi());
    void lihat(RenderObject o) {
      if (o is RenderParagraph) b.write('|${o.text.toPlainText()}${o.text.style?.color}');
      if (o is RenderDecoratedBox) b.write('|${o.decoration}');
      if (o is RenderEditable) b.write('|${o.plainText}${o.obscureText}');
      if (o is RenderBox && o.hasSize) b.write(o.size);
      if (o is RenderViewport) b.write('@${o.offset.pixels.round()}');
      o.visitChildren(lihat);
    }

    lihat(t.binding.renderViews.first);
    return '$b';
  }

  String nama(RenderObject r) {
    final l = <String>[];
    void lihat(RenderObject o) {
      if (o is RenderParagraph) l.add(o.text.toPlainText().replaceAll(RegExp(r'[^\x20-\x7E]'), '').trim());
      o.visitChildren(lihat);
    }

    lihat(r);
    return l.where((x) => x.isNotEmpty).join(' ');
  }

  /// Titik yang benar-benar mengenai tombol ini, null bila sedang tersembunyi.
  Offset? titik(WidgetTester t, Element e) {
    final r = e.renderObject! as RenderBox;
    if (!r.attached || !r.hasSize || r.size.isEmpty) return null;
    for (final o in [r.size.center(Offset.zero), const Offset(6, 6), Offset(r.size.width / 2, 5), Offset(8, r.size.height / 2), Offset(r.size.width - 8, r.size.height - 8)]) {
      final g = r.localToGlobal(o);
      for (final h in t.hitTestOnBinding(g).path) {
        final x = h.target;
        if (x is RenderPointerListener) {
          // Tombol terdalam di titik ini harus tombol yang sama.
          RenderObject? n = x;
          var kena = false;
          while (n != null) {
            if (n == r) {
              kena = true;
              break;
            }
            n = n.parent;
          }
          if (kena && x.size == r.size) return g;
          break;
        }
      }
    }
    return null;
  }

  final tombol = find.byWidgetPredicate((w) => w is Tap && w.onTap != null);
  List<(String, Offset)> terlihat(WidgetTester t) => [
        for (final e in tombol.evaluate())
          if (titik(t, e) case final Offset o) (nama(e.renderObject!), o),
      ];

  Future<void> tekan(WidgetTester t, Offset o) async {
    await t.tapAt(o);
    for (var k = 0; k < 3; k++) {
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  final sudah = <String>{};
  for (final (judul, akun, alamat, fase) in layar) {
    testWidgets('$judul $alamat', (t) async {
      t.view.physicalSize = const Size(360, 5200);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var perangkat = 0, jumlah = 0;
      t.binding.defaultBinaryMessenger.allMessagesHandler = (kanal, tangani, pesan) {
        if (!kanal.startsWith('flutter/') && !kanal.contains('shared_preferences')) perangkat++;
        return tangani?.call(pesan);
      };
      // Kamera tidak ada di dalam uji.
      for (final k in ['method', 'event', 'deviceOrientation']) {
        t.binding.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel('dev.steenbakker.mobile_scanner/scanner/$k'), (_) async => null);
      }
      final masalah = <String>[];
      Future<void> periksa(String label, Offset o) async {
        jumlah++;
        final sebelum = tampak(t), p0 = perangkat;
        await tekan(t, o);
        final galat = t.takeException();
        if (galat != null) masalah.add('GALAT $label: ${'$galat'.split('\n').take(3).join(' ')}');
        if (tampak(t) == sebelum && perangkat == p0 && !sudahAktif.any(label.split('» ').last.startsWith) && !wajar.contains(label.split('» ').last)) masalah.add('TANPA HASIL $label');
      }

      await buka(t, akun, alamat, fase);
      final awal = terlihat(t), tempat = lokasi();
      for (var i = 0; i < awal.length; i++) {
        if (i > 0) await buka(t, akun, alamat, fase);
        await periksa(awal[i].$1.isEmpty ? '(ikon $i)' : awal[i].$1, awal[i].$2);
        if (lokasi() != tempat) continue;
        // Tombol baru yang muncul di tempat yang sama: lembar, dialog, lipatan.
        final lama = {for (final a in awal) a.$1};
        final baru = [for (final b in terlihat(t)) if (!lama.contains(b.$1) && sudah.add('$judul|${b.$1}')) b];
        for (final b in baru) {
          await buka(t, akun, alamat, fase);
          await tekan(t, awal[i].$2);
          await periksa('${awal[i].$1} » ${b.$1}', b.$2);
        }
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
      debugPrint('$judul: $jumlah tombol');
      expect(masalah.join('\n'), '');
    });
  }
}
