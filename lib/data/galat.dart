/// Penjelasan kesalahan yang boleh ditampilkan ke pengguna.
class Galat implements Exception {
  Galat(this.pesan, {this.internet = false});
  final String pesan;

  /// Penyebabnya sambungan internet, bukan aturan aplikasi.
  final bool internet;
  @override
  String toString() => pesan;
}
