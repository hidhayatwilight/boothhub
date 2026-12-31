// Layar sengaja dibuat tanpa `const` supaya isinya ikut diperbarui saat data berubah.
// ignore_for_file: prefer_const_constructors

import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../data/models.dart';
import '../umkm/notifikasi.dart';
import 'dashboard.dart';
import 'form_event.dart';
import 'lapangan.dart';
import 'laporan.dart';
import 'pendaftar.dart';
import 'profil.dart';

String _id(GoRouterState s) => s.pathParameters['id']!;
String? _q(GoRouterState s, String k) => s.uri.queryParameters[k];

final ruteEo = <RouteBase>[
  hal('/eo', (_) => DashboardEo(), tab: true, untuk: Peran.eo),
  hal('/eo/pendaftar', (s) => DaftarPendaftar(eventId: _q(s, 'event'), awal: int.tryParse(_q(s, 'f') ?? '') ?? 0), tab: true, untuk: Peran.eo),
  hal('/eo/pendaftar/:id', (s) => DetailPendaftar(_id(s)), untuk: Peran.eo),
  hal('/eo/scan', (_) => ScanQr(), tab: true, untuk: Peran.eo),
  hal('/eo/laporan', (s) => LaporanEo(eventId: _q(s, 'event')), tab: true, untuk: Peran.eo),
  hal('/eo/profil', (_) => ProfilEo(), tab: true, untuk: Peran.eo),
  hal('/eo/event/baru', (_) => FormEvent(), untuk: Peran.eo),
  hal('/eo/event/:id', (s) => KelolaEvent(_id(s)), untuk: Peran.eo),
  hal('/eo/event/:id/ubah', (s) => FormEvent(id: _id(s), langkah: int.tryParse(_q(s, 'langkah') ?? '') ?? 1), untuk: Peran.eo),
  hal('/eo/event/:id/status', (s) => StatusTinjauan(_id(s)), untuk: Peran.eo),
  hal('/eo/event/:id/panduan', (s) => IsiPanduan(_id(s)), untuk: Peran.eo),
  hal('/eo/event/:id/batal', (s) => BatalEvent(_id(s)), untuk: Peran.eo),
  hal('/eo/event/:id/ulasan', (s) => UlasanEo(_id(s)), untuk: Peran.eo),
  hal('/eo/event/:id/kehadiran', (s) => Kehadiran(_id(s)), untuk: Peran.eo),
  hal('/eo/pengumuman', (s) => Pengumuman(eventId: _q(s, 'event')), untuk: Peran.eo),
  hal('/eo/kendala', (s) => KendalaEo(eventId: _q(s, 'event')), untuk: Peran.eo),
  hal('/eo/kendala/:id', (s) => DetailKendala(_id(s)), untuk: Peran.eo),
  hal('/eo/notifikasi', (_) => Notifikasi(), untuk: Peran.eo),
  hal('/eo/organisasi', (_) => OrganisasiEo(), untuk: Peran.eo),
  hal('/eo/fee', (_) => FeeEo(), untuk: Peran.eo),
  hal('/eo/evaluasi', (s) => Evaluasi(eventId: _q(s, 'event')), untuk: Peran.eo),
];
