// Layar sengaja dibuat tanpa `const` supaya isinya ikut diperbarui saat data berubah.
// ignore_for_file: prefer_const_constructors

import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../data/models.dart';
import '../umkm/notifikasi.dart';
import 'analisis.dart';
import 'beranda.dart';
import 'fee.dart';
import 'laporan.dart';
import 'profil.dart';
import 'tinjau.dart';

final rutePemilik = <RouteBase>[
  hal('/pemilik', (_) => BerandaPemilik(), tab: true, untuk: Peran.pemilik),
  hal('/pemilik/tinjau', (_) => TinjauEvent(), tab: true, untuk: Peran.pemilik),
  hal('/pemilik/fee', (s) => FeePemilik(awal: int.tryParse(s.uri.queryParameters['f'] ?? '') ?? 0), tab: true, untuk: Peran.pemilik),
  hal('/pemilik/analisis', (_) => AnalisisPemilik(), tab: true, untuk: Peran.pemilik),
  hal('/pemilik/laporan', (_) => LaporanUmkm(), tab: true, untuk: Peran.pemilik),
  hal('/pemilik/parameter', (_) => ParameterAnalisis(), untuk: Peran.pemilik),
  hal('/pemilik/profil', (_) => ProfilPemilik(), tab: true, untuk: Peran.pemilik),
  hal('/pemilik/notifikasi', (_) => Notifikasi(), untuk: Peran.pemilik),
];
