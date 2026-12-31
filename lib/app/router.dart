// Layar sengaja dibuat tanpa `const` supaya isinya ikut diperbarui saat data berubah.
// ignore_for_file: prefer_const_constructors

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth.dart';
import '../features/auth/kenalan.dart';
import '../features/eo/rute.dart';
import '../features/owner/rute.dart';
import '../features/umkm/detail_event.dart';
import '../features/umkm/form_daftar.dart';
import '../features/umkm/katalog.dart';
import '../features/umkm/notifikasi.dart';
import '../features/umkm/profil.dart';
import '../features/umkm/riwayat.dart';
import '../features/umkm/status.dart';
import '../widgets/kit.dart';

typedef Bangun = Widget Function(GoRouterState s);

/// Halaman dengan transisi halus. [tab] memudar silang (pindah menu),
/// selain itu bergeser dari kanan. Isinya ikut berubah saat data berubah.
/// Tombol kembali HP di menu selain beranda membawa ke beranda peran dulu.
GoRoute hal(String path, Bangun b, {bool tab = false, Peran? untuk}) => GoRoute(
      path: path,
      pageBuilder: (_, s) => CustomTransitionPage(
        key: s.pageKey,
        transitionDuration: Duration(milliseconds: tab ? 260 : 360),
        reverseTransitionDuration: Duration(milliseconds: tab ? 200 : 280),
        child: ListenableBuilder(
          listenable: store,
          builder: (c, _) {
            if (untuk != null && store.peran != untuk) return const ColoredBox(color: AppColors.surface, child: SizedBox.expand());
            final asal = rumah(store.peran);
            if (!tab || path == '/' || path == '/masuk' || path == asal || c.canPop()) return b(s);
            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (sudah, _) {
                if (!sudah) c.go(asal);
              },
              child: b(s),
            );
          },
        ),
        transitionsBuilder: (_, a, k, child) {
          final masuk = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
          if (tab) return FadeTransition(opacity: masuk, child: ScaleTransition(scale: Tween(begin: .985, end: 1.0).animate(masuk), child: child));
          final keluar = CurvedAnimation(parent: k, curve: Curves.easeOutCubic);
          return SlideTransition(
            position: Tween(begin: Offset.zero, end: const Offset(-.18, 0)).animate(keluar),
            child: SlideTransition(position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(masuk), child: FadeTransition(opacity: Tween(begin: .4, end: 1.0).animate(masuk), child: child)),
          );
        },
      ),
    );

/// Halaman yang boleh dibuka tanpa akun.
const _bebas = ['/beranda', '/jelajahi', '/event/'];

/// Halaman untuk yang belum masuk.
const _pintu = ['/masuk', '/daftar', '/lupa'];

/// Penjaga alur. Satu aturan untuk semua peran:
/// belum masuk → halaman masuk, sudah masuk → hanya halaman perannya sendiri,
/// dan alamat yang isinya tidak ada atau milik orang lain dikembalikan.
String? _jaga(GoRouterState s) {
  final l = s.matchedLocation, p = store.peran, u = s.uri.pathSegments;
  if (l == '/') return null;
  if (l == '/kenalan') return p == null ? null : rumah(p);
  if (_pintu.contains(l)) return p == null ? null : rumah(p);
  if (l.startsWith('/event/')) return null;
  if (_bebas.contains(l)) return p == null || p == Peran.umkm ? null : rumah(p);
  if (p == null) return l.startsWith('/daftar-event/') ? '/masuk?dari=${Uri.encodeComponent(l)}' : '/masuk';
  final milik = switch (p) { Peran.eo => 'eo', Peran.pemilik => 'pemilik', Peran.umkm => '' };
  if ((const ['eo', 'pemilik'].contains(u.first) ? u.first : '') != milik) return rumah(p);
  return switch (p) { Peran.umkm => _jagaUmkm(u), Peran.eo => _jagaEo(u), Peran.pemilik => null };
}

String? _jagaUmkm(List<String> u) {
  if (u.length < 2) return null;
  final id = u[1];
  if (u.first == 'daftar-event') {
    final e = store.event(id);
    return e == null || !store.bisaDaftar(e) ? '/event/$id' : null;
  }
  if (u.first == 'sesi-berakhir') return store.event(id) == null ? '/riwayat' : null;
  final d = store.daftarSaya.where((x) => x.id == id).firstOrNull;
  if (d == null) return '/riwayat';
  // Tiket, panduan, dan ulasan baru ada setelah pembayaran lunas.
  return const ['tiket', 'panduan', 'ulasan'].contains(u.first) && !d.lunas ? '/status/$id' : null;
}

String? _jagaEo(List<String> u) {
  if (u.length < 3 || u[2] == 'baru') return null;
  final id = u[2];
  if (u[1] == 'pendaftar') return store.daftarOrg.any((d) => d.id == id) ? null : '/eo/pendaftar';
  if (u[1] == 'kendala') return store.kendalaOrg.any((k) => k.id == id) ? null : '/eo/kendala';
  if (u[1] != 'event') return null;
  final e = store.eventSaya.where((e) => e.id == id).firstOrNull;
  if (e == null) return '/eo';
  // Event yang sudah lewat atau dibatalkan tidak bisa diubah lagi.
  final beres = store.faseEvent(e) == 'selesai' && e.status == 'tayang';
  if (u.length > 3 && ((u[3] == 'ubah' && (beres || e.status == 'batal')) || (u[3] == 'batal' && beres))) return '/eo/event/$id';
  return null;
}

/// Tujuan setelah masuk: beranda peran, kecuali sedang mendaftar satu event.
String? _dari(GoRouterState s) {
  final d = s.uri.queryParameters['dari'];
  return d != null && d.startsWith('/daftar-event/') ? d : null;
}

GoRouter buatRouter([String awal = '/']) => GoRouter(
      initialLocation: awal,
      redirect: (_, s) => _jaga(s),
      errorPageBuilder: (c, s) => NoTransitionPage(child: MobilePage(child: Center(child: Padding(padding: const EdgeInsets.all(24), child: Kosong(Symbols.explore_off, 'Halaman tidak ditemukan', 'Alamat ini tidak ada di BoothHub.', tombol: 'Ke Beranda', onTap: () => c.go('/')))))),
      routes: [
        hal('/', (_) => Pembuka(), tab: true),
        hal('/kenalan', (_) => Kenalan(), tab: true),
        hal('/masuk', (s) => Masuk(key: ValueKey(s.uri.query), dari: _dari(s), email: s.uri.queryParameters['email'] ?? ''), tab: true),
        hal('/daftar', (s) => DaftarAkun(dari: _dari(s), eo: s.uri.queryParameters['sebagai'] == 'panitia')),
        hal('/lupa', (_) => LupaSandi()),
        // UMKM
        hal('/beranda', (_) => Katalog(), tab: true),
        hal('/jelajahi', (_) => Jelajahi(), tab: true),
        hal('/riwayat', (_) => Riwayat(), tab: true, untuk: Peran.umkm),
        hal('/profil', (_) => ProfilUmkm(), tab: true, untuk: Peran.umkm),
        hal('/event/:id', (s) => DetailEvent(s.pathParameters['id']!)),
        hal('/daftar-event/:id', (s) => FormDaftar(s.pathParameters['id']!), untuk: Peran.umkm),
        hal('/sesi-berakhir/:id', (s) => SesiBerakhir(s.pathParameters['id']!), tab: true, untuk: Peran.umkm),
        hal('/status/:id', (s) => StatusDaftar(s.pathParameters['id']!), untuk: Peran.umkm),
        hal('/tiket/:id', (s) => StatusDaftar(s.pathParameters['id']!, tiket: true), tab: true, untuk: Peran.umkm),
        hal('/panduan/:id', (s) => PanduanEvent(s.pathParameters['id']!), untuk: Peran.umkm),
        hal('/ulasan/:id', (s) => LayarUlasan(s.pathParameters['id']!), untuk: Peran.umkm),
        hal('/kendala', (s) => LaporKendala(untuk: s.uri.queryParameters['untuk']), untuk: Peran.umkm),
        hal('/notifikasi', (_) => Notifikasi(), untuk: Peran.umkm),
        hal('/profil-usaha', (_) => ProfilUsaha(), untuk: Peran.umkm),
        hal('/ubah-profil', (_) => UbahProfil(), untuk: Peran.umkm),
        ...ruteEo,
        ...rutePemilik,
      ],
    );

GoRouter appRouter = buatRouter();
