import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'galat.dart';
import 'models.dart';

/// Sambungan ke Supabase: masuk, membaca tabel, mengirim aksi, dan foto.
///
/// Kunci di bawah memang boleh ada di aplikasi (publishable). Yang menjaga
/// data adalah aturan di database: tiap peran hanya membaca miliknya, dan
/// semua perubahan lewat fungsi `bh_aksi`.
class Awan {
  Awan(this.c);
  final SupabaseClient c;

  static const url = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://gtkidqxpjrevggtcmgee.supabase.co');
  static const kunci = String.fromEnvironment('SUPABASE_KEY', defaultValue: 'sb_publishable_tqviBR04VNMdn5uuva4V2w_NUK0XTc8');
  static const _batas = Duration(seconds: 20);

  static Future<Awan> mulai() async => Awan((await Supabase.initialize(url: url, publishableKey: kunci, debug: false)).client);

  bool get adaSesi => c.auth.currentSession != null;
  Stream<bool> get keluarSendiri => c.auth.onAuthStateChange.where((s) => s.event == AuthChangeEvent.signedOut).map((_) => true);

  /// Kesalahan apa pun menjadi kalimat yang bisa dibaca pengguna.
  Future<T> _coba<T>(Future<T> Function() f, {Duration batas = _batas}) async {
    try {
      return await f().timeout(batas);
    } on Galat {
      rethrow;
    } on PostgrestException catch (e) {
      if (e.hint == 'boothhub') throw Galat(e.message);
      if (e.code == 'PGRST301' || e.code == 'PGRST303' || e.code == '42501') throw Galat('Sesi kamu sudah berakhir. Masuk lagi, ya.');
      debugPrint('Supabase ${e.code}: ${e.message}');
      throw Galat('Belum berhasil disimpan. Coba lagi sebentar.');
    } on AuthRetryableFetchException {
      throw Galat(tanpaInternet, internet: true);
    } on AuthException catch (e) {
      throw Galat(switch (e.code) {
        'invalid_credentials' => 'Email atau kata sandi salah. Coba lagi.',
        'weak_password' => 'Kata sandi minimal 8 karakter, berisi huruf dan angka.',
        'same_password' => 'Kata sandi baru harus berbeda dari yang lama.',
        'over_request_rate_limit' => 'Terlalu banyak percobaan. Tunggu sebentar, lalu coba lagi.',
        _ => 'Belum berhasil masuk. Coba lagi sebentar.',
      });
    } on FunctionException catch (e) {
      final d = e.details;
      throw Galat(d is Map && d['message'] is String ? d['message'] as String : 'Belum berhasil. Coba lagi sebentar.');
    } on StorageException catch (e) {
      debugPrint('Foto: ${e.message}');
      throw Galat('Foto belum terkirim. Coba lagi, maksimal 5 MB.');
    } catch (e) {
      debugPrint('Sambungan: $e');
      throw Galat(tanpaInternet, internet: true);
    }
  }

  static const tanpaInternet = 'Tidak tersambung ke internet. Coba lagi.';

  // ───────── Akun ─────────
  Future<void> _akunBaru(Json isi) => _coba(() async {
        final r = await c.functions.invoke('akun', body: isi);
        await c.auth.setSession((r.data as Map)['refresh_token'] as String);
      });

  Future<void> masuk(String email, String hp, String sandi) => email.isEmpty ? _akunBaru({'aksi': 'masuk_hp', 'phone': hp, 'password': sandi}) : _coba(() => c.auth.signInWithPassword(email: email, password: sandi));

  Future<void> daftar({required bool eo, required String nama, required String email, required String hp, required String sandi}) =>
      _akunBaru({'aksi': 'daftar', 'role': eo ? 'eo' : 'umkm', 'name': nama, 'email': email, 'phone': hp, 'password': sandi, eo ? 'organization_name' : 'business_name': nama});

  Future<void> keluar() async {
    try {
      await c.auth.signOut(scope: SignOutScope.local).timeout(const Duration(seconds: 5));
    } catch (_) {
      // Sesi di perangkat ini tetap dihapus walau sedang tidak ada internet.
    }
  }

  Future<void> gantiSandi(String lama, String baru) => _coba(() async {
        try {
          await c.auth.signInWithPassword(email: c.auth.currentUser!.email, password: lama);
        } on AuthException catch (e) {
          if (e.code == 'invalid_credentials') throw Galat('Kata sandi sekarang salah.');
          rethrow;
        }
        await c.auth.updateUser(UserAttributes(password: baru));
      });

  // ───────── Data ─────────
  Future<Json> aksi(String nama, Json isi) async {
    final kirim = await _unggahFoto(nama, isi) as Json;
    final r = await _coba(() => c.rpc<dynamic>('bh_aksi', params: {'p_aksi': nama, 'p': kirim}));
    return r is Map ? Map<String, dynamic>.from(r) : {};
  }

  /// Baris tabel yang berubah setelah [sejak], atau semuanya.
  Future<List<Json>> ambil(String tabel, {DateTime? sejak}) => _coba(() async {
        final hasil = <Json>[];
        for (var n = 0;; n += 1000) {
          var q = c.from('bh_$tabel').select('id,data,dibuat,diubah');
          if (sejak != null) q = q.gt('diubah', sejak.toUtc().toIso8601String());
          final r = await q.order('dibuat').order('id').range(n, n + 999);
          hasil.addAll(r);
          if (r.length < 1000) return hasil;
        }
      });

  RealtimeChannel? _saluran;

  /// Mendengarkan perubahan dari perangkat lain. [baris] null berarti dihapus.
  void dengar(List<String> tabel, void Function(String tabel, String id, Json? baris) ada, void Function(bool tersambung) status) {
    berhentiDengar();
    var s = c.channel('bh-${DateTime.now().microsecondsSinceEpoch}');
    for (final t in tabel) {
      s = s.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'bh_$t',
        callback: (p) => p.eventType == PostgresChangeEvent.delete ? ada(t, '${p.oldRecord['id']}', null) : ada(t, '${p.newRecord['id']}', p.newRecord),
      );
    }
    _saluran = s;
    s.subscribe((x, e) {
      if (_saluran == s) status(x == RealtimeSubscribeStatus.subscribed);
    });
  }

  void berhentiDengar() {
    final s = _saluran;
    _saluran = null;
    if (s != null) unawaited(c.removeChannel(s).then((_) {}, onError: (_) {}));
  }

  // ───────── Foto ─────────
  /// Foto yang sudah terkirim tidak diunggah dua kali.
  final _terkirim = <String, String>{};
  static const _pribadi = {'bukti', 'izin', 'berkasDok'};

  Future<dynamic> _unggahFoto(String aksi, dynamic x, {bool pribadi = false}) async {
    if (x is Map) return <String, dynamic>{for (final e in x.entries) '${e.key}': await _unggahFoto(aksi, e.value, pribadi: pribadi || aksi == 'lapor' || _pribadi.contains(e.key))};
    if (x is List) return [for (final y in x) await _unggahFoto(aksi, y, pribadi: pribadi)];
    return x is String && x.startsWith('data:') ? _unggah(x, pribadi) : x;
  }

  Future<String> _unggah(String data, bool pribadi) async {
    final ada = _terkirim['$pribadi$data'];
    if (ada != null) return ada;
    final uid = c.auth.currentUser?.id;
    if (uid == null) throw Galat('Sesi kamu sudah berakhir. Masuk lagi, ya.');
    final jenis = data.substring(5, data.indexOf(';')), b = base64Decode(data.substring(data.indexOf(',') + 1));
    final ember = pribadi ? 'bh-berkas' : 'bh-foto', nama = '$uid/${DateTime.now().microsecondsSinceEpoch}.${jenis.split('/').last.replaceFirst('jpeg', 'jpg')}';
    await _coba(() => c.storage.from(ember).uploadBinary(nama, b, fileOptions: FileOptions(contentType: jenis)), batas: const Duration(seconds: 60));
    return _terkirim['$pribadi$data'] = pribadi ? 'berkas:$nama' : c.storage.from(ember).getPublicUrl(nama);
  }

  /// Berkas pribadi (bukti bayar, izin, kendala), hanya untuk yang berhak.
  Future<Uint8List> unduh(String alamat) => _coba(() => c.storage.from('bh-berkas').download(alamat.substring(7)));
}
