import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'awan.dart';
import 'galat.dart';
import 'models.dart';
import 'seed.dart';

export 'galat.dart';

/// Satu-satunya sumber data aplikasi. Semua aturan alur ada di sini, layar
/// hanya menampilkan dan memanggil fungsi di bawah.
///
/// Dua cara kerja:
/// • Tersambung ([awan] terisi): data dari Supabase, perubahan dikirim ke
///   server, dan perubahan dari perangkat lain masuk sendiri. Salinan terakhir
///   disimpan di HP supaya aplikasi langsung tampil saat dibuka.
/// • Lokal ([awan] null, dipakai pengujian): semua data di perangkat ini.
final store = AppStore();

const menitForm = 15, menitBayar = 30, minSandi = 8;

enum StatusBooth { kosong, terisi, ditahan, nonaktif }

class AppStore extends ChangeNotifier {
  Json db = _salin(dataContoh());
  SharedPreferences? _pref;
  Timer? _tunda, _detak, _tundaCatat;
  String get _kunci => awan == null ? 'boothhub_data' : 'boothhub_awan';

  /// Sambungan Supabase. null = data lokal.
  Awan? awan;
  bool get daring => awan != null;

  /// Tidak ada internet: data terakhir tetap tampil.
  bool luring = false;

  /// Menampilkan pesan bila perubahan gagal terkirim.
  void Function(String pesan)? kabarGalat;

  static Json _salin(Object x) => jsonDecode(jsonEncode(x)) as Json;

  Future<void> init({Awan? awan}) async {
    this.awan = awan;
    if (awan != null) db = _kosong();
    _pref = await SharedPreferences.getInstance();
    final teks = _pref!.getString(_kunci);
    if (teks != null) {
      try {
        final d = jsonDecode(teks) as Json;
        if (d['versi'] == versiData) {
          db = d;
          // Data versi 3: kembalikan ke tagihan fee.
          for (final f in daring ? const <Json>[] : fee) {
            if (!f.containsKey('tempo')) {
              f
                ..['status'] = f.s('status') == 'Sudah Dikirim' ? 'Lunas' : 'Belum Dibayar'
                ..['terbit'] = f.s('selesai')
                ..['tempo'] = f.s('dikirim').isEmpty ? f.s('selesai') : f.s('dikirim')
                ..['bukti'] = ''
                ..['sub'] = '${f.i('booth')} booth';
            }
          }
        }
        // Tanpa "Ingat Saya", sesi berakhir saat aplikasi ditutup.
        if (db['ingat'] == false) {
          db['sesi'] = '';
          await awan?.keluar();
        }
      } catch (_) {
        // Data rusak: mulai lagi dari data contoh.
      }
    }
    if (awan != null) await _mulaiAwan(awan);
    _detak ??= Timer.periodic(const Duration(seconds: 1), (_) => periksaWaktu());
  }

  void hentikan() {
    _detak?.cancel();
    _detak = null;
    _tunda?.cancel();
    awan?.berhentiDengar();
  }

  void ubah([VoidCallback? f]) {
    f?.call();
    notifyListeners();
    if (_pref == null) return;
    _tunda?.cancel();
    _tunda = Timer(const Duration(milliseconds: 300), _simpan);
  }

  Future<void> _simpan() async {
    try {
      await _pref?.setString(_kunci, jsonEncode(db));
    } catch (_) {
      // Penyimpanan browser penuh (foto besar): data tetap ada selama aplikasi terbuka.
    }
  }

  void kembalikanContoh() => daring ? _jalan('contoh', {}, () {}, penuh: true) : ubah(() => db = _salin(dataContoh()));

  // ───────────────────────── Supabase ─────────────────────────
  static const _semuaTabel = ['akun', 'org', 'event', 'daftar', 'kendala', 'refund', 'ulasan', 'pengumuman', 'fee', 'laporan', 'arsip', 'saran', 'catatan', 'notif', 'param'];

  /// Tabel yang boleh dibaca tiap peran. Server menerapkan aturan yang sama.
  List<String> get _tabelSaya => switch (peran) {
        null => const ['event', 'ulasan', 'param'],
        Peran.umkm => const ['akun', 'event', 'daftar', 'kendala', 'refund', 'ulasan', 'notif', 'param'],
        Peran.eo => [for (final t in _semuaTabel) if (t != 'laporan') t],
        Peran.pemilik => _semuaTabel,
      };

  /// Isi awal sebelum data server datang.
  static Json _kosong() {
    final d = _salin(dataContoh());
    for (final t in _semuaTabel) {
      if (d[t] is List) d[t] = <dynamic>[];
    }
    return d;
  }

  /// Waktu dibuat dan diubah tiap baris (`tabel/id`), untuk urutan dan supaya
  /// kabar lama tidak menimpa yang lebih baru.
  final _dibuat = <String, DateTime>{}, _diubah = <String, DateTime>{};
  DateTime? _terakhir;
  bool _tersambung = false, _sedangSalin = false;
  int _tunggu = 0, _detik = 0, _babak = 0;
  Future<void> _antre = Future.value();

  Future<void> _mulaiAwan(Awan a) async {
    if (!a.adaSesi) _bersihkan();
    a.keluarSendiri.listen((_) {
      // Sesi dicabut dari tempat lain.
      if (db.s('sesi').isNotEmpty) {
        ubah(_bersihkan);
        _sambung();
      }
    });
    try {
      await _muatAwal().timeout(const Duration(seconds: 6));
    } catch (_) {
      // Tampilkan salinan terakhir dulu, lalu coba lagi di belakang layar.
      luring = true;
    }
    _sambung();
  }

  Future<void> _muatAwal() async {
    if (awan!.adaSesi && akun == null) {
      await _bukaAkun(db['ingat'] != false, sambung: false);
    } else {
      await salin(penuh: true);
    }
  }

  /// Sesudah masuk atau daftar: ambil data milik akun ini, baru tampilkan.
  Future<Akun> _bukaAkun(bool ingat, {bool sambung = true}) async {
    try {
      final id = (await awan!.aksi('saya', {})).s('id');
      _babak++;
      final data = {for (final (t, r) in await Future.wait([for (final t in _semuaTabel) awan!.ambil(t).then((r) => (t, r))])) t: r};
      ubah(() {
        for (final MapEntry(:key, :value) in data.entries) {
          _terapSemua(key, value);
        }
        db
          ..['sesi'] = id
          ..['ingat'] = ingat;
      });
      final a = akun;
      if (a == null) throw Galat('Data akun belum bisa dibuka. Coba lagi.');
      if (sambung) _sambung();
      return a;
    } catch (_) {
      await awan!.keluar();
      ubah(_bersihkan);
      rethrow;
    }
  }

  /// Menghapus data milik akun dari perangkat. Event tetap bisa dilihat tamu.
  void _bersihkan() {
    _babak++;
    db['sesi'] = '';
    for (final t in _semuaTabel) {
      if (const ['event', 'ulasan', 'param'].contains(t)) continue;
      db[t] = t == 'catatan' ? <String, dynamic>{} : <dynamic>[];
      _dibuat.removeWhere((k, _) => k.startsWith('$t/'));
      _diubah.removeWhere((k, _) => k.startsWith('$t/'));
    }
    (db['event'] as List).removeWhere((e) => !const ['tayang', 'batal'].contains((e as Json).s('status')));
  }

  /// Mulai mendengarkan perubahan dari perangkat lain.
  void _sambung() {
    _tersambung = false;
    awan!.dengar(_tabelSaya, (t, id, baris) => ubah(() => baris == null ? _buang(t, id) : _terap(t, baris)), (ok) {
      final baru = ok && !_tersambung;
      _tersambung = ok;
      // Yang terlewat selama terputus diambil sekaligus.
      if (baru) unawaited(salin(penuh: true).catchError((_) {}));
    });
  }

  /// Menyamakan data dengan server. Tanpa [penuh] hanya yang berubah.
  Future<void> salin({bool penuh = false}) async {
    final babak = _babak, sejak = penuh ? null : _terakhir?.subtract(const Duration(seconds: 10));
    final data = await Future.wait([for (final t in _tabelSaya) awan!.ambil(t, sejak: sejak).then((r) => (t, r))]).catchError((Object g) {
      if (g is Galat && g.internet && !luring) ubah(() => luring = true);
      throw g;
    });
    // Akun berganti selama menunggu: hasil ini bukan untuk akun sekarang.
    if (babak != _babak) return;
    ubah(() {
      luring = false;
      for (final (t, r) in data) {
        sejak == null ? _terapSemua(t, r) : _terapSebagian(t, r);
      }
    });
  }

  void _terapSebagian(String t, List<Json> baris) {
    for (final x in baris) {
      _terap(t, x);
    }
  }

  void _terapSemua(String t, List<Json> baris) {
    final ada = {for (final x in baris) x.s('id')};
    if (t == 'catatan') {
      db[t] = <String, dynamic>{};
    } else if (t != 'param') {
      (db[t] as List).removeWhere((x) => !ada.contains((x as Json).s('id')));
    }
    for (final x in baris) {
      _terap(t, x, urut: false);
    }
    _urutkan(t);
  }

  void _terap(String t, Json x, {bool urut = true}) {
    final id = x.s('id'), k = '$t/$id', isi = x['data'], diubah = DateTime.tryParse(x.s('diubah'));
    if (isi is! Map || diubah == null || (_diubah[k]?.isAfter(diubah) ?? false)) return;
    _diubah[k] = diubah;
    if (_terakhir?.isBefore(diubah) ?? true) _terakhir = diubah;
    final baru = _salin(isi)..['id'] = id;
    if (t == 'param') {
      db['fase'] = baru.s('fase');
      db.j('param')
        ..clear()
        ..addAll(baru);
    } else if (t == 'catatan') {
      catatan[baru.s('eventId')] = baru.s('isi');
    } else {
      _dibuat[k] = DateTime.tryParse(x.s('dibuat')) ?? diubah;
      // Diisi ke Map yang sama, supaya layar yang sedang terbuka ikut berubah.
      final lama = tabel(t).where((y) => y.s('id') == id).firstOrNull;
      if (lama != null) {
        lama
          ..clear()
          ..addAll(baru);
      } else {
        (db[t] as List).add(baru);
        if (urut) _urutkan(t);
      }
    }
  }

  void _urutkan(String t) {
    if (db[t] is! List) return;
    final nol = DateTime(2000);
    (db[t] as List).sort((a, b) => (_dibuat['$t/${(b as Json).s('id')}'] ?? nol).compareTo(_dibuat['$t/${(a as Json).s('id')}'] ?? nol));
  }

  void _buang(String t, String id) {
    _diubah.remove('$t/$id');
    _dibuat.remove('$t/$id');
    if (db[t] is List) (db[t] as List).removeWhere((x) => (x as Json).s('id') == id);
  }

  /// Menjalankan satu perubahan. Di layar langsung terlihat, lalu dikirim ke
  /// server. Bila server menolak, data dikembalikan dan alasannya ditampilkan.
  void _jalan(String aksi, Json isi, VoidCallback lokal, {bool penuh = false}) {
    final kirim = daring ? _salin(isi) : isi;
    ubah(lokal);
    if (daring) unawaited(_kirim(aksi, kirim, penuh: penuh, pasti: false).then((_) {}, onError: (Object g) => kabarGalat?.call(g is Galat ? g.pesan : Awan.tanpaInternet)));
  }

  /// Aksi dikirim satu per satu menurut urutan ditekan.
  Future<Json> _kirim(String aksi, Json isi, {bool penuh = false, bool pasti = true}) async {
    _tunggu++;
    final sebelum = _antre, selesai = Completer<void>();
    _antre = selesai.future;
    final babak = _babak;
    try {
      await sebelum;
      if (babak != _babak) return {};
      final Json r;
      try {
        r = await awan!.aksi(aksi, isi);
      } catch (_) {
        _diubah.clear();
        unawaited(salin(penuh: true).catchError((_) {}));
        rethrow;
      }
      if (_tunggu == 1 || penuh || pasti) await salin(penuh: penuh).catchError((_) {});
      return r;
    } finally {
      _tunggu--;
      selesai.complete();
    }
  }

  /// Tiap detik: cadangan bila sambungan langsung terputus, dan meminta server
  /// memeriksa tagihan yang baru saja lewat waktu.
  void _periksaAwan() {
    _detik++;
    final habis = daftarSaya.any((d) => d.belumBayar && (d.batasBayar > 0 ? ms >= d.batasBayar : d.m.i('batasMulai') > 0 && ms >= d.m.i('batasMulai')));
    if (habis && _detik % 10 == 0 && _tunggu == 0) _jalan('periksa', {}, () {});
    if (_sedangSalin || _detik % (_tersambung ? 10 : 5) != 0) return;
    _sedangSalin = true;
    unawaited(salin().catchError((_) {}).whenComplete(() => _sedangSalin = false));
  }

  List<Json> tabel(String t) => db.lj(t);
  /// Saat tersambung, baris baru dibuat oleh server.
  void _tambah(String t, Json x, {bool awal = true}) => daring ? null : awal ? (db[t] as List).insert(0, _salin(x)) : (db[t] as List).add(_salin(x));

  // ───────────────────────── Waktu contoh ─────────────────────────
  /// sebelum | hariH | selesai | asli. Mengatur "hari ini" untuk data contoh
  /// yang tanggalnya Maret 2026. asli = tanggal sebenarnya (hanya tersambung).
  String get fase => db.s('fase');
  set fase(String f) => _jalan('fase', {'fase': f}, () {
        db['fase'] = f;
        if (daring) return;
        for (final d in semuaDaftar) {
          final e = event(d.eventId);
          if (e == null || !d.lunas) continue;
          d.tahap = faseEvent(e) == 'selesai' ? Tahap.selesai : Tahap.lunas;
        }
      });
  DateTime get sekarang {
    final n = DateTime.now();
    if (fase == 'asli') return n;
    final (b, h) = switch (fase) { 'sebelum' => (3, 10), 'selesai' => (3, 29), _ => (3, 13) };
    return DateTime(2026, b, h, n.hour, n.minute);
  }

  /// Fase satu event: menurut tanggalnya, kecuali event yang boothnya sudah
  /// dibayar sebuah akun UMKM. Event itu ikut fase pilihan, supaya hari-H dan
  /// ulasannya bisa dicoba tanpa menunggu tanggal sebenarnya.
  String faseEvent(EventB e) {
    if (e.selesai) return 'selesai';
    final h = DateTime(sekarang.year, sekarang.month, sekarang.day);
    if (h.isAfter(e.akhir)) return 'selesai';
    final ikut = daring ? e.m.b('ikut') : semuaDaftar.any((d) => d.eventId == e.id && d.lunas && d.akunId.isNotEmpty);
    if ((fase == 'hariH' || fase == 'selesai') && ikut) return fase;
    return h.isBefore(e.mulai) ? 'sebelum' : 'hariH';
  }
  String get jamTeks => '${sekarang.hour.toString().padLeft(2, '0')}:${sekarang.minute.toString().padLeft(2, '0')}';
  String get kini => '${tglTeks(sekarang)}, $jamTeks WIB';
  static int get ms => DateTime.now().millisecondsSinceEpoch;

  /// Dipanggil tiap detik: tagihan yang lewat 30 menit, atau belum mulai dibayar
  /// 24 jam setelah diterima, otomatis kedaluwarsa.
  void periksaWaktu() {
    if (daring) return _periksaAwan();
    var berubah = false;
    for (final d in semuaDaftar) {
      final bayar = d.batasBayar, mulai = d.m.i('batasMulai');
      if (d.belumBayar && (bayar > 0 ? ms >= bayar : mulai > 0 && ms >= mulai)) {
        d.tahap = Tahap.kedaluwarsa;
        d.m['alasan'] = bayar > 0 ? 'Batas waktu pembayaran $menitBayar menit terlewat.' : 'Tagihan tidak dibuka dalam 24 jam.';
        _kabari(d.akunId, 'Kedaluwarsa', 'Waktu bayar habis', 'Booth ${d.booth} di ${event(d.eventId)?.nama} dilepas.', '/status/${d.id}');
        berubah = true;
      }
    }
    // Kendala yang belum selesai lewat batas waktu diteruskan ke pemilik.
    for (final k in semuaKendala) {
      final lapor = k.m.i('ms');
      if (lapor == 0 || k.m.b('naik') || k.status == 'Selesai' || ms - lapor < param.i('jam') * 3600000) continue;
      final e = event(k.eventId), o = e == null ? null : org(e.orgId);
      k.m['naik'] = true;
      _tambah('laporan', {
        'id': 'LP-${k.id.substring(4).toUpperCase()}', 'tgl': tglTeks(sekarang), 'usaha': k.usaha, 'akunId': daftar(k.daftarId)?.akunId ?? '', 'event': e?.nama ?? '', 'status': 'Baru', 'jenis': 'Kendala > ${param.i('jam')} jam belum ditangani', //
        'isi': k.isi, 'foto': k.foto.isEmpty ? '' : 'Foto dari Booth ${k.booth}', 'gambar': k.foto.firstOrNull ?? '', 'eo': o?.nama ?? '', 'orgId': o?.id ?? '', 'pj': o?.pj ?? '', 'hp': o?.hp ?? '', 'riwayat': ['${k.waktu} — Kendala dilaporkan ke panitia.'], 'hasil': '', 'selesai': '',
      });
      _kabari('pemilik', 'Laporan UMKM', 'Kendala Booth ${k.booth} belum ditangani', '${k.usaha} • ${e?.nama}', '/pemilik/laporan');
      berubah = true;
    }
    // Event selesai: tagihan fee terbit, jatuh tempo 3 hari kemudian.
    for (final e in semuaEvent) {
      if (e.status != 'tayang' || faseEvent(e) != 'selesai' || fee.any((f) => f.s('eventId') == e.id || f.s('event') == e.nama)) continue;
      final l = [for (final d in daftarEvent(e.id)) if (d.lunas) d], o = org(e.orgId), masuk = l.fold(0, (a, d) => a + d.harga);
      if (masuk == 0 || o == null) continue;
      final akhir = e.akhir.isAfter(sekarang) ? sekarang : e.akhir, tempo = akhir.add(const Duration(days: 3)), f = (masuk * feePersen / 100).round();
      _tambah('fee', {'id': e.id.toUpperCase(), 'eventId': e.id, 'orgId': o.id, 'event': e.nama, 'eo': o.nama, 'booth': l.length, 'gross': masuk, 'fee': f, 'status': 'Belum Dibayar', 'terbit': tglTeks(akhir), 'tempo': tglTeks(tempo), 'tempoTgl': tempo.toIso8601String(), 'email': semuaAkun.where((a) => a.orgId == o.id).firstOrNull?.email ?? '', 'bukti': '', 'sub': tglTeks(tempo)});
      _kabari(o.id, 'Fee', 'Tagihan fee ${e.nama}', '${rp(f)}, jatuh tempo ${tglTeks(tempo)}', '/eo/fee');
      berubah = true;
    }
    for (final f in fee) {
      final t = DateTime.tryParse(f.s('tempoTgl'));
      if (t == null || f.s('status') != 'Belum Dibayar' || !sekarang.isAfter(t.add(const Duration(days: 1)))) continue;
      f['status'] = 'Terlambat';
      _kabari(f.s('orgId'), 'Fee', 'Fee ${f.s('event')} terlambat', 'Lunasi dulu agar bisa mengajukan event baru.', '/eo/fee');
      _kabari('pemilik', 'Fee', 'Fee ${f.s('eo')} terlambat', '${f.s('event')} • ${rp(f.i('fee'))}', '/pemilik/fee?f=2', label: 'Fee Terlambat');
      berubah = true;
    }
    if (berubah) ubah();
  }

  // ───────────────────────── Akun ─────────────────────────
  List<Akun> get semuaAkun => [for (final x in tabel('akun')) Akun(x)];
  Akun? get akun => semuaAkun.where((a) => a.id == db.s('sesi')).firstOrNull;
  Peran? get peran => akun?.peran;

  /// 0812-3456-789, +62 812..., dan 62812... dianggap nomor yang sama.
  static String nomorHp(String s) => s.replaceAll(RegExp(r'[^0-9]'), '').replaceFirst(RegExp(r'^62'), '0');

  /// Satu pintu masuk untuk semua peran; perannya dikenali dari akun.
  Future<Akun> masuk(String email, String sandi, {bool ingat = true}) async {
    final e = email.trim().toLowerCase(), n = e.contains('@') ? '' : nomorHp(e);
    if (daring) {
      if (n.isEmpty && !e.contains('@')) throw Galat('Tulis email atau nomor HP yang benar.');
      await awan!.masuk(n.isEmpty ? e : '', n, sandi);
      return _bukaAkun(ingat);
    }
    final a = semuaAkun.where((x) => x.email.toLowerCase() == e || (n.length >= 9 && nomorHp(x.hp) == n)).firstOrNull;
    if (a == null) throw Galat('Email atau nomor ini belum terdaftar.');
    if (a.m.s('sandi') != sandi) throw Galat('Kata sandi salah. Coba lagi.');
    ubah(() => db
      ..['sesi'] = a.id
      ..['ingat'] = ingat);
    return a;
  }

  void keluar() {
    if (!daring) return ubah(() => db['sesi'] = '');
    ubah(_bersihkan);
    unawaited(awan!.keluar().then((_) => _sambung()));
  }

  void _cekAkun(String email, String hp) {
    if (semuaAkun.any((x) => x.email.toLowerCase() == email.trim().toLowerCase())) throw Galat('Email ini sudah terdaftar. Silakan masuk.');
    if (semuaAkun.any((x) => nomorHp(x.hp) == nomorHp(hp))) throw Galat('Nomor WhatsApp ini sudah terdaftar. Silakan masuk.');
  }

  Future<Akun> daftarUmkm({required String nama, required String usaha, required String email, required String hp, required String sandi, String nik = '', String kategori = 'Kuliner Berat (Nasi / Lauk)'}) async {
    if (daring) {
      await awan!.daftar(eo: false, nama: nama.trim(), email: email.trim().toLowerCase(), hp: nomorHp(hp), sandi: sandi);
      return _bukaAkun(true);
    }
    _cekAkun(email, hp);
    final id = 'u${ms.toRadixString(36)}';
    ubah(() {
      _tambah('akun', {
        'id': id, 'peran': 'umkm', 'nama': nama.trim(), 'email': email.trim(), 'hp': hp.trim(), 'sandi': sandi, 'foto': '', 'nik': nik, 'alamat': '', //
        'usaha': {'nama': usaha.trim(), 'kategori': kategori, 'alamat': '', 'kontak': hp.trim(), 'medsos': '', 'produk': <Json>[], 'alat': <String>[]},
        'setelan': {'bahasa': 0, 'wa': true, 'pengingat': true},
      }, awal: false);
      db
        ..['sesi'] = id
        ..['ingat'] = true;
      _kabari(id, 'Selamat datang', 'Akun kamu sudah jadi', 'Pilih event, lalu daftar booth dalam 3 langkah.', '/beranda');
    });
    return akun!;
  }

  Future<Akun> daftarEo({required String nama, required String organisasi, required String email, required String hp, required String sandi, String dokumen = '', String jabatan = 'Ketua Panitia'}) async {
    if (daring) {
      await awan!.daftar(eo: true, nama: nama.trim(), email: email.trim().toLowerCase(), hp: nomorHp(hp), sandi: sandi);
      final a = await _bukaAkun(true);
      if (dokumen.isNotEmpty) _jalan('org', {'dokumen': dokumen}, () {});
      return a;
    }
    _cekAkun(email, hp);
    final k = ms.toRadixString(36);
    ubah(() {
      _tambah('org', {
        'id': 'o$k', 'nama': organisasi.trim(), 'pj': nama.trim(), 'hp': hp.trim(), 'email': email.trim(), 'status': 'menunggu', 'rekening': '', 'dokumen': dokumen, 'jenisDok': 'NIB', 'telepon': '', 'alasan': '', 'tepercaya': false, 'qris': '', //
        'detail': {'dokumen': dokumen.isEmpty ? 'Belum diunggah' : dokumen, 'riwayat': '0 event selesai (Pengajuan pertama di platform)', 'rating': 'Belum ada rating', 'kendala': '0 laporan kendala', 'tunggakan': 'Rp0 (Tidak ada tunggakan fee)'},
        'anggota': [{'nama': nama.trim(), 'hp': hp.trim(), 'peran': 'Admin'}],
      });
      _tambah('akun', {'id': 'e$k', 'peran': 'eo', 'nama': nama.trim(), 'email': email.trim(), 'hp': hp.trim(), 'sandi': sandi, 'foto': '', 'jabatan': jabatan, 'kota': 'Surakarta', 'orgId': 'o$k', 'setelan': {'daftar': true, 'bayar': true, 'kendala': true}}, awal: false);
      db
        ..['sesi'] = 'e$k'
        ..['ingat'] = true;
      _kabari('pemilik', 'Verifikasi EO', '${organisasi.trim()} menunggu verifikasi', 'Penanggung jawab: ${nama.trim()}', '/pemilik');
    });
    return akun!;
  }

  /// Mengganti kata sandi akun yang sedang masuk. Mengembalikan alasan gagal.
  Future<String?> gantiSandiSaya(String lama, String baru) async {
    if (!daring) {
      if (akun!.m.s('sandi') != lama) return 'Kata sandi sekarang salah.';
      gantiSandi(akun!.email, baru);
      return null;
    }
    try {
      await awan!.gantiSandi(lama, baru);
      return null;
    } on Galat catch (g) {
      return g.pesan;
    }
  }

  /// Alasan email tidak bisa dipakai, atau null.
  String? cekEmail(String email) {
    final a = akun!, e = email.trim().toLowerCase();
    if (e == a.email.toLowerCase()) return null;
    if (daring) return 'Email dipakai untuk masuk dan belum bisa diganti.';
    return semuaAkun.any((x) => x.id != a.id && x.email.toLowerCase() == e) ? 'Email ini dipakai akun lain.' : null;
  }

  /// Menyimpan bagian profil akun sendiri (nama, foto, usaha, setelan, ...).
  void ubahAkun(Json isi) {
    final a = akun!, kirim = _salin(isi)..remove('email');
    // Nomor yang tidak berubah tidak dikirim ulang.
    if (isi.containsKey('hp') && nomorHp(isi.s('hp')) == nomorHp(a.hp)) kirim.remove('hp');
    _jalan('ubah_akun', kirim, () => a.m.addAll(_salin(isi)));
  }

  void ubahSetelan(String k) => ubahAkun({'setelan': {...akun!.setelan, k: !akun!.setelan.b(k)}});

  bool gantiSandi(String email, String baru) {
    final a = semuaAkun.where((x) => x.email.toLowerCase() == email.trim().toLowerCase() || x.hp == email.trim()).firstOrNull;
    if (a == null) return false;
    ubah(() => a.m['sandi'] = baru);
    return true;
  }

  // ───────────────────────── Event & booth ─────────────────────────
  List<EventB> get semuaEvent => [for (final x in tabel('event')) EventB(x)];
  EventB? event(String id) => semuaEvent.where((e) => e.id == id).firstOrNull;
  List<EventB> get katalog => [for (final e in semuaEvent) if (e.tayang) e];
  List<EventB> eventOrg(String orgId) => [for (final e in semuaEvent) if (e.orgId == orgId) e];
  List<Organisasi> get semuaOrg => [for (final x in tabel('org')) Organisasi(x)];
  Organisasi? org(String id) => semuaOrg.where((o) => o.id == id).firstOrNull;
  Organisasi? get orgSaya => akun == null ? null : org(akun!.orgId);
  List<EventB> get eventSaya => eventOrg(akun?.orgId ?? '-');

  StatusBooth statusBooth(EventB e, Booth b) {
    if (b.status == 'nonaktif') return StatusBooth.nonaktif;
    if (b.status == 'terisi') return StatusBooth.terisi;
    // Data pendaftar lain tidak dikirim ke HP; server hanya memberi status boothnya.
    if (daring) return switch (e.m.j('isi')[b.kode]) { 'terisi' => StatusBooth.terisi, 'ditahan' => StatusBooth.ditahan, _ => StatusBooth.kosong };
    for (final d in semuaDaftar) {
      if (d.eventId != e.id || d.booth != b.kode) continue;
      if (d.lunas) return StatusBooth.terisi;
      if (d.aktif) return StatusBooth.ditahan;
    }
    return StatusBooth.kosong;
  }

  int jumlahBooth(EventB e) => e.booth.where((b) => b.status != 'nonaktif').length;
  int terisi(EventB e) => e.booth.where((b) => const [StatusBooth.terisi, StatusBooth.ditahan].contains(statusBooth(e, b))).length;
  int sisa(EventB e) => jumlahBooth(e) - terisi(e);
  bool bisaDaftar(EventB e) => e.tayang && !e.tutup && masaDaftar(e) && faseEvent(e) != 'selesai' && sisa(e) > 0;

  /// Hari ini berada di antara tanggal buka dan tutup daftar (bila diisi).
  bool masaDaftar(EventB e) {
    final h = DateTime(sekarang.year, sekarang.month, sekarang.day), a = DateTime.tryParse(e.m.s('buka')), b = DateTime.tryParse(e.m.s('tutupTgl'));
    return (a == null || !h.isBefore(a)) && (b == null || !h.isAfter(b));
  }

  /// Event yang disimpan, terpisah untuk tiap akun.
  Json get _simpanan => daring && akun != null ? akun!.m.j('tersimpan') : db.j('tersimpan').j(akun?.id ?? 'tamu');
  bool tersimpan(String id) => _simpanan[id] == true;
  void simpanEvent(String id) => akun != null && daring ? ubahAkun({'tersimpan': {..._simpanan, id: !tersimpan(id)}}) : ubah(() => _simpanan[id] = !tersimpan(id));

  // ───────────────────────── Pendaftaran UMKM ─────────────────────────
  List<Pendaftaran> get semuaDaftar => [for (final x in tabel('daftar')) Pendaftaran(x)];
  Pendaftaran? daftar(String id) => semuaDaftar.where((d) => d.id == id).firstOrNull;
  List<Pendaftaran> get daftarSaya => [for (final d in semuaDaftar) if (akun != null && d.akunId == akun!.id) d];
  List<Pendaftaran> daftarEvent(String eventId) => [for (final d in semuaDaftar) if (d.eventId == eventId) d];
  List<Pendaftaran> get daftarOrg {
    final ids = {for (final e in eventSaya) e.id};
    return [for (final d in semuaDaftar) if (ids.contains(d.eventId)) d];
  }

  Json get _draf => db.j('drafDaftar');

  /// Isian formulir yang belum dikirim; tetap ada walau waktunya habis.
  Json drafDaftar(String eventId) => _draf.putIfAbsent('${akun?.id}|$eventId', () => <String, dynamic>{}) as Json;
  void hapusDraf(String eventId) => _draf.remove('${akun?.id}|$eventId');

  Future<Pendaftaran> kirimDaftar({required EventB e, required String usaha, required String jenis, required String hp, required String produk, required PaketBooth paket, required Booth booth, required List<String> foto, required List<String> alat}) async {
    if (!bisaDaftar(e)) throw Galat('Pendaftaran event ini sudah ditutup.');
    if (statusBooth(e, booth) != StatusBooth.kosong) throw Galat('Booth ${booth.kode} baru saja diambil. Pilih booth lain.');
    if (daring) {
      final r = await _kirim('kirim_daftar', {'eventId': e.id, 'usaha': usaha, 'jenis': jenis, 'hp': hp, 'produk': produk, 'paket': paket.nama, 'booth': booth.kode, 'foto': foto, 'alat': alat});
      ubah(() => hapusDraf(e.id));
      return daftar(r.s('id')) ?? (throw Galat('Pendaftaran terkirim. Buka Riwayat untuk melihatnya.'));
    }
    final no = db['nomor'] = db.i('nomor') + 1;
    final id = 'BTH-2026-0$no';
    ubah(() {
      _tambah('daftar', {
        'id': id, 'eventId': e.id, 'akunId': akun!.id, 'usaha': usaha, 'pemilik': akun!.nama, 'hp': hp, 'jenis': jenis, 'produk': produk, 'alat': alat, 'fotoProduk': foto, //
        'paket': paket.nama, 'watt': paket.watt, 'harga': paket.harga, 'booth': booth.kode, 'zona': booth.zona, 'foto': foto.isEmpty ? e.gambar : foto.first,
        'tahap': Tahap.menunggu.name, 'waktu': kini, 'bukti': '', 'waktuBayar': '', 'alasan': '', 'rekening': '', 'hadir': <String, dynamic>{}, 'sudahUlas': false, 'perbaikan': false,
        'batasBayar': 0, 'batasMulai': 0,
      });
      hapusDraf(e.id);
      _kabari(akun!.id, 'Pendaftaran', 'Pendaftaran ${e.nama} terkirim', 'Panitia sedang mengecek datamu.', '/status/$id');
      _kabari(e.orgId, 'Pendaftaran', '$usaha mendaftar', 'Menunggu seleksi • $jenis', '/eo/pendaftar/$id', label: 'Pendaftaran Baru');
    });
    return daftar(id)!;
  }

  /// Hitung mundur 30 menit dimulai saat UMKM membuka tagihannya.
  void mulaiBayar(Pendaftaran d) {
    if (!d.belumBayar || d.batasBayar > 0) return;
    _jalan('mulai_bayar', {'id': d.id}, () => d.m['batasBayar'] = ms + menitBayar * 60000);
  }

  /// Simulasi payment gateway: bukti dikirim, lalu dicek panitia. Tiket baru
  /// terbit setelah [terimaBayar]. Selama dicek, waktu bayar tidak berjalan.
  Future<void> bayar(Pendaftaran d, {required String bukti}) async {
    if (!d.belumBayar) throw Galat('Tagihan ini sudah tidak bisa dibayar.');
    if (bukti.isEmpty) throw Galat('Unggah bukti pembayaran dulu.');
    if (daring) {
      await _kirim('bayar', {'id': d.id, 'bukti': bukti});
      return;
    }
    final e = event(d.eventId)!;
    ubah(() {
      d.m
        ..['cekBayar'] = true
        ..['alasanBayar'] = ''
        ..['bukti'] = bukti
        ..['waktuBayar'] = kini
        ..['batasBayar'] = 0
        ..['batasMulai'] = 0;
      _kabari(d.akunId, 'Pembayaran Dicek', 'Bukti bayar ${e.nama} terkirim', 'Panitia sedang mengecek pembayaranmu. Tiket terbit setelah dikonfirmasi.', '/status/${d.id}');
      _kabari(e.orgId, 'Pembayaran', '${d.usaha} mengirim bukti bayar', 'Booth ${d.booth} • ${rp(d.harga)}, perlu dicek', '/eo/pendaftar/${d.id}', label: 'Cek Pembayaran');
    });
  }

  /// Panitia memastikan uangnya masuk: tiket QR dan panduan terbuka.
  void terimaBayar(Pendaftaran d) {
    if (!d.cekBayar) return;
    _jalan('bayar_ok', {'id': d.id}, () {
      d.tahap = Tahap.lunas;
      d.m['cekBayar'] = false;
      final e = event(d.eventId);
      _kabari(d.akunId, 'Verifikasi Selesai', 'Pembayaran ${e?.nama} dikonfirmasi', 'Booth ${d.booth} resmi milikmu. Tiket QR dan panduan sudah tersedia.', '/tiket/${d.id}');
      if (daring) return;
      // Dikonfirmasi setelah tagihan fee terbit: booth ini ikut dihitung.
      for (final f in fee) {
        if (f.s('eventId') != d.eventId || f.s('status') != 'Belum Dibayar') continue;
        final lama = f.i('gross'), baru = lama + d.harga;
        f
          ..['booth'] = f.i('booth') + 1
          ..['gross'] = baru
          ..['fee'] = (f.i('fee') * baru / lama).round();
      }
    });
  }

  /// Bukti tidak sesuai: UMKM mengunggah ulang, dengan waktu bayar yang baru.
  void mintaBayarUlang(Pendaftaran d, String alasan) {
    if (!d.cekBayar) return;
    _jalan('bayar_ulang', {'id': d.id, 'alasan': alasan}, () {
      d.m
        ..['cekBayar'] = false
        ..['alasanBayar'] = alasan
        ..['bukti'] = ''
        ..['waktuBayar'] = ''
        ..['batasBayar'] = 0
        ..['batasMulai'] = ms + 24 * 3600000;
      _kabari(d.akunId, 'Perlu Perbaikan', 'Unggah ulang bukti bayar ${event(d.eventId)?.nama}', alasan, '/status/${d.id}');
    });
  }

  void batalkan(Pendaftaran d) => _jalan('batal', {'id': d.id}, () {
        final hangus = d.sudahBayar;
        d.tahap = Tahap.batal;
        d.m['alasan'] = hangus ? 'Dibatalkan UMKM. Uang sewa tidak dikembalikan.' : 'Dibatalkan oleh UMKM.';
        _kabari(event(d.eventId)!.orgId, 'Pendaftaran', '${d.usaha} membatalkan', 'Booth ${d.booth} kembali tersedia', '/eo/pendaftar/${d.id}', label: 'Pembatalan');
      });

  void terima(Pendaftaran d) {
    if (d.tahap != Tahap.menunggu) return;
    _jalan('terima', {'id': d.id}, () {
        d.tahap = Tahap.tagihan;
        d.m['alasan'] = '';
        d.m['perbaikan'] = false;
        d.m['batasBayar'] = 0;
        d.m['batasMulai'] = ms + 24 * 3600000;
        _kabari(d.akunId, 'Hasil Kurasi', 'Pendaftaran ${event(d.eventId)?.nama} lolos', 'Tagihan sudah dikirim. Buka dan bayar paling lambat 24 jam dari sekarang.', '/status/${d.id}');
      });
  }

  void tolak(Pendaftaran d, String alasan) {
    if (d.tahap != Tahap.menunggu) return;
    _jalan('tolak', {'id': d.id, 'alasan': alasan}, () {
        d.tahap = Tahap.ditolak;
        d.m['alasan'] = alasan;
        d.m['perbaikan'] = false;
        _kabari(d.akunId, 'Hasil Kurasi', 'Pendaftaran ${event(d.eventId)?.nama} ditolak', alasan, '/status/${d.id}');
      });
  }

  void mintaPerbaikan(Pendaftaran d, String alasan) {
    if (d.tahap != Tahap.menunggu) return;
    _jalan('minta', {'id': d.id, 'alasan': alasan}, () {
        d.m['perbaikan'] = true;
        d.m['alasan'] = alasan;
        _kabari(d.akunId, 'Perlu Perbaikan', 'Perbaiki data ${event(d.eventId)?.nama}', alasan, '/status/${d.id}');
      });
  }

  void kirimPerbaikan(Pendaftaran d, {required String produk, required List<String> foto}) => _jalan('perbaikan', {'id': d.id, 'produk': produk, 'foto': foto}, () {
        d.m
          ..['perbaikan'] = false
          ..['alasan'] = ''
          ..['produk'] = produk;
        if (foto.isNotEmpty) {
          d.m['fotoProduk'] = foto;
          d.m['foto'] = foto.first;
        }
        _kabari(event(d.eventId)!.orgId, 'Pendaftaran', '${d.usaha} memperbaiki data', 'Siap dicek ulang', '/eo/pendaftar/${d.id}', label: 'Data Diperbaiki');
      });

  // ───────────────────────── Kehadiran ─────────────────────────
  int hariKe(EventB e) {
    final n = e.akhir.difference(e.mulai).inDays + 1;
    if (faseEvent(e) == 'selesai') return n;
    return (sekarang.difference(e.mulai).inDays + 1).clamp(1, n);
  }

  /// Mengembalikan null bila berhasil, atau alasan gagal.
  Future<String?> checkIn(String kode, String eventId, {int? hari}) async {
    if (daring) {
      try {
        await _kirim('hadir', {'eventId': eventId, 'kode': kode, 'hari': hari ?? hariKe(event(eventId)!)});
        return null;
      } on Galat catch (g) {
        return g.pesan;
      }
    }
    final k = kode.trim().toUpperCase().replaceFirst('TKT-', '');
    final d = semuaDaftar.where((x) => x.id == k || (x.eventId == eventId && x.booth == k)).where((x) => x.lunas).firstOrNull;
    if (d == null) return 'Tiket "$kode" tidak ditemukan atau belum lunas.';
    if (d.eventId != eventId) return 'Tiket ini untuk event ${event(d.eventId)?.nama}.';
    final e = event(eventId)!;
    if (faseEvent(e) == 'sebelum') return 'Check-in baru dibuka pada hari event, ${tglTeks(e.mulai)}.';
    final h = '${hari ?? hariKe(e)}';
    if (d.hadir[h] != null) return '${d.usaha} sudah check-in pukul ${d.hadir[h]}.';
    ubah(() {
      d.hadir[h] = jamTeks.replaceAll(':', '.');
      _kabari(d.akunId, 'Check-in', 'Check-in berhasil', 'Selamat berjualan di Booth ${d.booth}.', '/status/${d.id}');
    });
    return null;
  }

  void batalHadir(Pendaftaran d, int hari) => _jalan('batal_hadir', {'id': d.id, 'hari': '$hari'}, () => d.hadir.remove('$hari'));

  /// Checklist persiapan UMKM di Panduan Event.
  void tandaiSiap(Pendaftaran d, List<int> siap) => _jalan('siap', {'id': d.id, 'siap': siap}, () => d.m['siap'] = siap);

  // ───────────────────────── Kendala ─────────────────────────
  List<Kendala> get semuaKendala => [for (final x in tabel('kendala')) Kendala(x)];
  Kendala? kendala(String id) => semuaKendala.where((k) => k.id == id).firstOrNull;
  List<Kendala> get kendalaSaya {
    final ids = {for (final d in daftarSaya) d.id};
    return [for (final k in semuaKendala) if (ids.contains(k.daftarId)) k];
  }

  List<Kendala> get kendalaOrg {
    final ids = {for (final e in eventSaya) e.id};
    return [for (final k in semuaKendala) if (ids.contains(k.eventId)) k];
  }

  /// Pendaftaran yang boleh melapor: sudah lunas dan eventnya sedang berjalan.
  List<Pendaftaran> get bisaLapor => [for (final d in daftarSaya) if (d.tahap == Tahap.lunas && faseEvent(event(d.eventId)!) == 'hariH') d];

  void lapor(Pendaftaran d, List<String> kategori, String isi, List<String> foto) => _jalan('lapor', {'id': d.id, 'kategori': kategori, 'isi': isi, 'foto': foto}, () {
        final id = 'knd-${ms.toRadixString(36)}';
        _tambah('kendala', {'id': id, 'ms': ms, 'eventId': d.eventId, 'daftarId': d.id, 'booth': d.booth, 'usaha': d.usaha, 'kategori': kategori, 'isi': isi, 'foto': foto, 'waktu': kini, 'lama': 'Baru saja', 'status': 'Belum Ditangani', 'korlap': '', 'catatan': ''});
        _kabari(event(d.eventId)!.orgId, 'Kendala', 'Booth ${d.booth} lapor kendala ${kategori.join(', ')}', isi, '/eo/kendala/$id', label: 'Kendala Baru');
      });

  void kendalaBeres(Kendala k) => _jalan('beres', {'id': k.id}, () => k.m['dikonfirmasi'] = true);

  void ubahKendala(Kendala k, {String? status, String? korlap, String? catatan}) => _jalan('ubah_kendala', {'id': k.id, 'status': ?status, 'korlap': ?korlap, 'catatan': ?catatan}, () {
        if (korlap != null) k.m['korlap'] = korlap;
        if (korlap != null && k.status == 'Belum Ditangani') k.m['status'] = 'Sedang Ditangani';
        if (catatan != null) k.m['catatan'] = catatan;
        if (status != null) k.m['status'] = status;
        if (k.status == 'Selesai') k.m['lama'] = 'Selesai ditangani';
        final d = daftar(k.daftarId);
        if (d != null) _kabari(d.akunId, 'Kendala', 'Kendala Booth ${k.booth}: ${k.status}', k.catatan.isNotEmpty ? k.catatan : (k.korlap.isEmpty ? 'Panitia memperbarui laporanmu.' : 'Ditangani ${k.korlap}.'), '/kendala');
      });

  /// Tim korlap = data yang dicatat panitia (tanpa akun).
  List<Json> get korlap => [for (final a in orgSaya?.anggota ?? <Json>[]) if (a.s('peran') == 'Korlap') a];

  void tanyaPanitia(Pendaftaran d, String isi) => _jalan('tanya', {'id': d.id, 'isi': isi}, () => _kabari(event(d.eventId)!.orgId, 'Pertanyaan', '${d.usaha} (Booth ${d.booth}) bertanya', isi, '/eo/pendaftar/${d.id}', label: 'Pertanyaan Tenant'));

  // ───────────────────────── Notifikasi ─────────────────────────
  void _kabari(String untuk, String jenis, String judul, String isi, String rute, {String label = ''}) {
    if (untuk.isEmpty || daring) return;
    // Panitia bisa mematikan kabar pendaftar dan pembayaran di Profil.
    final saklar = const {'Pendaftaran': 'daftar', 'Pembayaran': 'bayar'}[jenis];
    if (saklar != null) {
      final tim = [for (final a in semuaAkun) if (a.peran == Peran.eo && a.orgId == untuk) a];
      if (tim.isNotEmpty && tim.every((a) => a.setelan[saklar] == false)) return;
    }
    _tambah('notif', {'untuk': untuk, 'jenis': jenis, 'judul': judul, 'isi': isi, 'waktu': 'Baru saja', 'hari': 'Hari Ini', 'rute': rute, 'baca': false, 'label': label});
  }

  String get _alamatNotif => switch (peran) { Peran.umkm => akun!.id, Peran.eo => akun!.orgId, Peran.pemilik => 'pemilik', null => '-' };
  List<Notif> get notifSaya => [for (final x in tabel('notif')) if (x.s('untuk') == _alamatNotif) Notif(x)];
  int get belumBaca => notifSaya.where((n) => !n.baca).length;
  void baca(Notif n) => n.baca ? null : _jalan('baca', {'id': n.m.s('id')}, () => n.m['baca'] = true);
  void bacaSemua() => _jalan('baca', {}, () {
        for (final n in notifSaya) {
          n.m['baca'] = true;
        }
      });

  // ───────────────────────── Ulasan & pengumuman ─────────────────────────
  List<Json> ulasanEvent(String eventId) => [for (final u in tabel('ulasan')) if (u.s('eventId') == eventId) u];
  void kirimUlasan(Pendaftaran d, int nilai, String isi, String foto) => _jalan('ulas', {'id': d.id, 'nilai': nilai, 'isi': isi, 'foto': foto}, () {
        d.m['sudahUlas'] = true;
        _tambah('ulasan', {'eventId': d.eventId, 'nama': d.usaha, 'nilai': nilai, 'isi': isi, 'waktu': tglTeks(sekarang), 'lama': 'baru saja', 'booth': 'Booth ${d.booth} • ${d.zona.split(' — ').last}', 'jenis': d.jenis, 'foto': foto.isEmpty ? d.foto : foto, 'jumlah': 1, 'baru': true});
        _kabari(event(d.eventId)!.orgId, 'Ulasan', '${d.usaha} memberi $nilai bintang', isi, '/eo/event/${d.eventId}/ulasan', label: 'Ulasan Tenant');
      });

  void umumkan(EventB e, String judul, String isi, String sasaran) => _jalan('umumkan', {'eventId': e.id, 'judul': judul, 'isi': isi, 'sasaran': sasaran}, () {
        final tujuan = [for (final d in daftarEvent(e.id)) if (d.lunas && (!sasaran.startsWith('Zona') || d.zona.startsWith(sasaran))) d];
        _tambah('pengumuman', {'eventId': e.id, 'event': e.nama, 'judul': judul, 'isi': isi, 'sasaran': sasaran, 'tgl': tglTeks(sekarang), 'baca': '0 / ${tujuan.length} membaca'});
        for (final d in tujuan) {
          _kabari(d.akunId, 'Pengumuman', judul, isi, '/status/${d.id}');
        }
      });

  // ───────────────────────── Event milik panitia ─────────────────────────
  /// Draf formulir Buat Event, satu untuk tiap organisasi.
  Json get drafEvent => db.j('drafEvent').j(akun?.orgId ?? '-');
  void simpanDrafEvent(Json isi) => ubah(() => db.j('drafEvent')[akun!.orgId] = isi);

  /// Mengajukan event. Semua event ditinjau pemilik sebelum tayang.
  Future<EventB> ajukanEvent(Json data, {String? ganti}) async {
    final o = orgSaya!;
    if (o.status == 'dibekukan' || o.status == 'ditolak') throw Galat('Akun panitia sedang ${o.status}. Lihat alasannya di menu Organisasi.');
    if (fee.any((f) => f.s('orgId') == o.id && f.s('status') == 'Terlambat')) throw Galat('Lunasi dulu tagihan fee yang terlambat.');
    if (daring) {
      final r = await _kirim('ajukan_event', {'data': data, 'ganti': ?ganti});
      ubah(() => db.j('drafEvent').remove(o.id));
      return event(r.s('id')) ?? (throw Galat('Event terkirim. Buka menu Event untuk melihatnya.'));
    }
    final pertama = !eventOrg(o.id).any((e) => e.status == 'tayang');
    final id = ganti ?? 'ev${ms.toRadixString(36)}';
    ubah(() {
      final lama = ganti == null ? null : event(ganti);
      final isi = {
        ..._salin(data), 'id': id, 'orgId': o.id, 'eo': o.nama, 'rating': lama?.rating ?? 0, 'selesai': false, 'tutup': lama?.tutup ?? false, 'lencana': 'Booth Tersedia', //
        'status': 'ditinjau', 'pertama': pertama, 'sisaTinjau': 24, 'kode': lama?.m.s('kode') ?? 'EVT-2026-0${db['nomor'] = db.i('nomor') + 1}', 'diperbarui': kini,
      };
      if (lama != null) {
        lama.m
          ..clear()
          ..addAll(_salin(isi));
      } else {
        _tambah('event', isi);
      }
      db.j('drafEvent').remove(o.id);
      _kabari('pemilik', 'Tinjau Event', '${data['nama']} menunggu tinjauan', o.nama, '/pemilik/tinjau');
    });
    return event(id)!;
  }

  void ubahPanduan(EventB e, Json isi) => _jalan('panduan', {'eventId': e.id, 'data': isi}, () => e.panduan.addAll(isi));

  void ubahEvent(EventB e, Json isi) => _jalan('ubah_event', {'eventId': e.id, 'data': isi}, () => e.m
    ..addAll(_salin(isi))
    ..['diperbarui'] = kini);

  /// Panitia membatalkan event: semua yang sudah bayar masuk daftar refund 100%.
  void batalkanEvent(EventB e, String alasan) => _jalan('batal_event', {'eventId': e.id, 'alasan': alasan}, () {
        e.m['status'] = 'batal';
        e.m['alasanBatal'] = alasan;
        for (final d in daftarEvent(e.id)) {
          if (d.tahap == Tahap.lunas || d.cekBayar) {
            _tambah('refund', {'eventId': e.id, 'daftarId': d.id, 'event': e.nama, 'usaha': d.usaha, 'booth': d.booth, 'paket': d.paket, 'nominal': d.harga, 'rekening': d.rekening.isEmpty ? 'Transfer ke ${d.hp}' : d.rekening, 'selesai': false, 'tgl': '', 'bukti': ''}, awal: false);
          }
          if (d.aktif) {
            final bayar = d.sudahBayar;
            d.tahap = Tahap.eventBatal;
            d.m['alasan'] = alasan;
            _kabari(d.akunId, 'Event Dibatalkan', '${e.nama} dibatalkan panitia', bayar ? 'Uang ${rp(d.harga)} dikembalikan 100%.' : alasan, '/status/${d.id}');
          }
        }
        _kabari('pemilik', 'Pembatalan', '${e.nama} dibatalkan', e.eo, '/pemilik/analisis');
      });

  List<Json> get refundOrg {
    final ids = {for (final e in eventSaya) e.id, if (akun?.orgId == 'o1') ''};
    return [for (final r in tabel('refund')) if (ids.contains(r.s('eventId'))) r];
  }

  void rekeningRefund(Json r, String rekening) => _jalan('rekening_refund', {'id': r.s('daftarId'), 'rekening': rekening}, () => r['rekening'] = rekening);

  void ubahOrg(Json isi) => _jalan('org', isi, () {
        final o = orgSaya!;
        o.m.addAll(isi);
        for (final e in eventSaya) {
          e.m['eo'] = o.nama;
        }
        if (o.status == 'ditolak' || o.status == 'belum') o.m['status'] = 'menunggu';
      });

  void ubahAnggota(List<Json> anggota) => _jalan('anggota', {'anggota': anggota}, () => orgSaya!.m['anggota'] = anggota);

  /// Catatan panitia untuk satu laporan event.
  void ubahCatatan(String eventId, String isi) => _jalan('catatan', {'eventId': eventId, 'isi': isi}, () => catatan[eventId] = isi);
  void tanggapiSaran(String judul, String label, String ket) => _jalan('saran', {'judul': judul, 'label': label, 'ket': ket}, () => _tambah('saran', {'judul': judul, 'label': label, 'ket': ket}));

  void tandaiRefund(Json r, String bukti) => _jalan('refund', {'id': r.s('id'), 'bukti': bukti}, () {
        r
          ..['selesai'] = true
          ..['bukti'] = bukti
          ..['tgl'] = tglTeks(sekarang);
        final d = daftar(r.s('daftarId'));
        if (d != null) _kabari(d.akunId, 'Refund', 'Refund ${rp(r.i('nominal'))} dikirim', r.s('event'), '/status/${d.id}');
      });

  // ───────────────────────── Pemilik sistem ─────────────────────────
  /// Catatan telepon disimpan setelah pemilik berhenti mengetik.
  void catatTelepon(Organisasi o, String isi) {
    o.m['telepon'] = isi;
    _tundaCatat?.cancel();
    _tundaCatat = Timer(const Duration(milliseconds: 800), () => _jalan('telepon', {'id': o.id, 'isi': isi}, () => o.m['telepon'] = isi));
  }

  void ubahParam(Json isi) => _jalan('param', isi, () => param.addAll(_salin(isi)));

  void putuskanOrg(Organisasi o, String status, {String alasan = ''}) => _jalan('putus_org', {'id': o.id, 'status': status, 'alasan': alasan}, () {
        o.m['status'] = status;
        o.m['alasan'] = alasan;
        final baru = switch (status) { 'terverifikasi' => 'Organisasi kamu terverifikasi', 'ditolak' => 'Verifikasi ditolak', 'dibekukan' => 'Akun panitia dibekukan', _ => 'Lengkapi data organisasi' };
        _kabari(o.id, 'Verifikasi', baru, alasan.isEmpty ? 'Kamu bisa mengajukan event.' : alasan, '/eo/organisasi');
      });

  void putuskanEvent(EventB e, bool setuju, {String alasan = ''}) => _jalan('putus_event', {'id': e.id, 'setuju': setuju, 'alasan': alasan}, () {
        e.m['status'] = setuju ? 'tayang' : 'ditolak';
        e.m['alasanTolak'] = alasan;
        _kabari(e.orgId, 'Tinjau Event', setuju ? '${e.nama} sudah tayang' : '${e.nama} perlu diperbaiki', setuju ? 'UMKM sudah bisa mendaftar.' : alasan, '/eo/event/${e.id}/status');
      });

  List<Json> get fee => tabel('fee');
  void ubahFee(Json f, String status, {String bukti = '', String meta = ''}) => _jalan(status == 'Perlu Dicek' ? 'bayar_fee' : 'putus_fee', {'id': f.s('id'), if (status == 'Perlu Dicek') ...{'bukti': bukti, 'meta': meta} else 'status': status}, () {
        f['status'] = status;
        if (bukti.isNotEmpty) {
          f['bukti'] = bukti;
          f['buktiMeta'] = meta;
        }
        if (status == 'Perlu Dicek') _kabari('pemilik', 'Fee', 'Bukti fee ${f.s('eo')}', '${f.s('event')} • ${rp(f.i('fee'))}', '/pemilik/fee', label: 'Bukti Fee');
        if (status == 'Lunas') _kabari(f.s('orgId'), 'Fee', 'Fee ${f.s('event')} lunas', rp(f.i('fee')), '/eo/fee');
        if (status == 'Belum Dibayar') _kabari(f.s('orgId'), 'Fee', 'Bukti fee ditolak', 'Unggah ulang bukti transfer ${f.s('event')}.', '/eo/fee');
      });

  List<Json> get laporan => tabel('laporan');
  void ubahLaporan(Json l, String status, String catatan) => _jalan('laporan', {'id': l.s('id'), 'status': status, 'catatan': catatan}, () {
        l['status'] = status;
        if (catatan.isNotEmpty) l['hasil'] = catatan;
        if (status == 'Selesai') {
          l['selesai'] = tglTeks(sekarang);
          _kabari(l.s('akunId'), 'Kendala', 'Laporanmu sudah ditangani BoothHub', catatan, '/notifikasi');
        }
        (l['riwayat'] as List).insert(0, '${tglTeks(sekarang).substring(0, 6)}, ${jamTeks.replaceAll(':', '.')} — ${catatan.isEmpty ? 'Status menjadi $status.' : catatan}');
      });

  Json get param => db.j('param');

  /// Fee yang berlaku hari ini. Tarif baru baru dipakai mulai tanggalnya.
  int get feePersen {
    final baru = param.i('feeBaru'), mulai = DateTime.tryParse(param.s('feeBerlaku'));
    return baru > 0 && mulai != null && !sekarang.isBefore(mulai) ? baru : param.i('fee');
  }

  /// Pesan pemilik ke satu panitia, tampil di notifikasi panitia itu.
  void kabariPanitia(String orgId, String judul, String isi) => _jalan('kabari', {'orgId': orgId, 'judul': judul, 'isi': isi}, () => _kabari(orgId, 'BoothHub', judul, isi, '/eo/notifikasi', label: 'Pesan BoothHub'));
  Json get catatan => db.j('catatan');

  /// Foto pilihan pengguna. Dipakai saat menyimpan ke data.
  static String keDataUri(Uint8List b, String mime) => 'data:$mime;base64,${base64Encode(b)}';
}
