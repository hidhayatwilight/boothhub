/// Model data BoothHub. Setiap model membungkus satu Map JSON, jadi langsung
/// bisa disimpan di HP (dan nanti dikirim ke Supabase) tanpa konversi.
library;

typedef Json = Map<String, dynamic>;

extension JsonX on Json {
  String s(String k) => (this[k] ?? '').toString();
  int i(String k) => (this[k] as num?)?.toInt() ?? 0;
  double d(String k) => (this[k] as num?)?.toDouble() ?? 0;
  bool b(String k) => this[k] == true;
  List<String> ls(String k) => [for (final x in (this[k] as List? ?? const [])) x.toString()];
  List<Json> lj(String k) => [for (final x in (this[k] as List? ?? const [])) x as Json];
  Json j(String k) => (this[k] ??= <String, dynamic>{}) as Json;
}

/// Angka ke rupiah: 195000 -> Rp195.000
String rp(num n) {
  final t = n.abs().round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
  return '${n < 0 ? '-' : ''}Rp$t';
}

/// Rp195.000 -> Rp195rb, 1.250.000 -> Rp1,25jt
String rpSingkat(num n) {
  if (n >= 1000000) {
    final t = (n / 1000000).toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '').replaceAll('.', ',');
    return 'Rp${t}jt';
  }
  return 'Rp${(n / 1000).round()}rb';
}

String ribuan(num n) => rp(n).substring(2);
int angka(String s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
String koma(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

const bulanPendek = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const bulanPanjang = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];

String tglTeks(DateTime d, {bool panjang = false}) => '${d.day.toString().padLeft(panjang ? 1 : 2, '0')} ${(panjang ? bulanPanjang : bulanPendek)[d.month - 1]} ${d.year}';

/// 12 Mar - 28 Mar 2026 -> "12–28 Mar 2026"
String rentang(DateTime a, DateTime b, {bool panjang = false, bool tahun = true}) {
  final nama = panjang ? bulanPanjang : bulanPendek;
  String h(int x) => panjang ? '$x' : x.toString().padLeft(2, '0');
  final t = tahun ? ' ${b.year}' : '';
  if (a == b) return '${h(a.day)} ${nama[a.month - 1]}$t';
  if (a.month == b.month) return '${h(a.day)}–${h(b.day)} ${nama[a.month - 1]}$t';
  return '${h(a.day)} ${nama[a.month - 1]} – ${h(b.day)} ${nama[b.month - 1]}$t';
}

/// 5 menit, 2 jam, atau 3 hari sejak [ms].
String lamanya(int ms, String awal, String akhir) {
  final n = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms)).inMinutes;
  if (n < 1) return 'Baru saja';
  return '$awal${n < 60 ? '$n menit' : (n < 1440 ? '${n ~/ 60} jam' : '${n ~/ 1440} hari')}$akhir';
}

enum Peran { umkm, eo, pemilik }

extension type Akun(Json m) {
  String get id => m.s('id');
  Peran get peran => Peran.values.byName(m.s('peran'));
  String get nama => m.s('nama');
  String get email => m.s('email');
  String get hp => m.s('hp');
  String get foto => m.s('foto');
  String get nik => m.s('nik');
  String get alamat => m.s('alamat');
  String get jabatan => m.s('jabatan');
  String get kota => m.s('kota');
  String get orgId => m.s('orgId');
  Json get usaha => m.j('usaha');
  Json get setelan => m.j('setelan');
  String get inisial => nama.split(' ').where((x) => x.isNotEmpty).take(2).map((x) => x[0].toUpperCase()).join();
}

extension type Organisasi(Json m) {
  String get id => m.s('id');
  String get nama => m.s('nama');
  String get pj => m.s('pj');
  String get hp => m.s('hp');
  String get email => m.s('email');
  String get rekening => m.s('rekening');
  String get dokumen => m.s('dokumen');
  String get status => m.s('status');
  bool get terverifikasi => status == 'terverifikasi';

  List<Json> get anggota => m.lj('anggota');
}

extension type PaketBooth(Json m) {
  String get nama => m.s('nama'); // Paket Kuliner
  String get ket => m.s('ket'); // Daya Sedang
  String get judul => ket.isEmpty ? nama : '$nama • $ket';
  int get watt => m.i('watt');
  int get harga => m.i('harga');
  List<String> get isi => m.ls('isi');
  String get cocok => m.s('cocok');
  String get singkat => '$nama ($watt W)';
}

extension type Booth(Json m) {
  String get kode => m.s('k');
  String get zona => m.s('z');
  String get status => m.s('s'); // kosong | terisi | nonaktif
}

extension type EventB(Json m) {
  String get id => m.s('id');
  String get nama => m.s('nama');
  String get orgId => m.s('orgId');
  String get eo => m.s('eo');
  String get kategori => m.s('kategori');
  DateTime get mulai => DateTime.parse(m.s('mulai'));
  DateTime get akhir => DateTime.parse(m.s('akhir'));
  String get tanggal => rentang(mulai, akhir);
  String get tanggalPanjang => rentang(mulai, akhir, panjang: true);
  String get tanggalPendek => rentang(mulai, akhir, tahun: false);
  String get jam => m.s('jam');
  String get venue => m.s('venue');
  String get alamat => m.s('alamat');
  String get kota => m.s('kota');
  String get daerah => m.s('daerah').isEmpty ? alamat : m.s('daerah');
  String get deskripsi => m.s('deskripsi');
  String get gambar => m.s('gambar');
  double get rating => m.d('rating');
  String get lencana => m.s('lencana');
  String get gerbang => m.s('gerbang');
  String get status => m.s('status'); // draf | ditinjau | tayang | ditolak | batal
  bool get selesai => m.b('selesai');
  bool get tutup => m.b('tutup');
  List<PaketBooth> get paket => [for (final x in m.lj('paket')) PaketBooth(x)];
  List<Booth> get booth => [for (final x in m.lj('booth')) Booth(x)];
  List<String> get zona => {for (final b in booth) b.zona}.toList();
  int get hargaMulai => paket.isEmpty ? 0 : paket.map((p) => p.harga).reduce((a, b) => a < b ? a : b);
  String get pic => m.s('pic');
  String get wa => m.s('wa');
  Json get panduan => m.j('panduan');
  bool get tayang => status == 'tayang' && !selesai;
}

/// Tahap pendaftaran UMKM di satu event.
enum Tahap { menunggu, tagihan, lunas, selesai, batal, ditolak, kedaluwarsa, eventBatal }

extension type Pendaftaran(Json m) {
  String get id => m.s('id');
  String get eventId => m.s('eventId');
  String get akunId => m.s('akunId');
  String get usaha => m.s('usaha');
  String get pemilik => m.s('pemilik');
  String get hp => m.s('hp');
  String get jenis => m.s('jenis');
  String get produk => m.s('produk');
  String get paket => m.s('paket');
  int get watt => m.i('watt');
  int get harga => m.i('harga');
  String get booth => m.s('booth');
  String get zona => m.s('zona');
  Tahap get tahap => Tahap.values.byName(m.s('tahap'));
  set tahap(Tahap t) => m['tahap'] = t.name;
  String get waktu => m.s('waktu');
  String get bukti => m.s('bukti');
  String get waktuBayar => m.s('waktuBayar');
  String get alasan => m.s('alasan');
  String get rekening => m.s('rekening');
  String get foto => m.s('foto');
  Json get hadir => m.j('hadir'); // {'2': '07.45'}
  bool get sudahUlas => m.b('sudahUlas');

  /// Panitia meminta data diperbaiki; masih memegang boothnya.
  bool get perbaikan => m.b('perbaikan');

  /// Batas bayar (milidetik). 0 = tagihan belum dibuka.
  int get batasBayar => m.i('batasBayar');
  bool get lunas => tahap == Tahap.lunas || tahap == Tahap.selesai;

  /// Bukti bayar sudah dikirim dan sedang dicek panitia. Tiket belum terbit.
  bool get cekBayar => tahap == Tahap.tagihan && m.b('cekBayar');

  /// Tagihan yang masih harus dibayar UMKM.
  bool get belumBayar => tahap == Tahap.tagihan && !m.b('cekBayar');

  /// Uangnya sudah dikirim, walau belum dicek panitia.
  bool get sudahBayar => lunas || cekBayar;

  /// Alasan panitia meminta bukti bayar diunggah ulang.
  String get alasanBayar => m.s('alasanBayar');
  String get paketTeks => watt == 0 ? paket : '$paket ($watt W)';
  String get tiket => 'TKT-$id';
  bool get aktif => tahap == Tahap.menunggu || tahap == Tahap.tagihan || tahap == Tahap.lunas;
}

extension type Kendala(Json m) {
  String get id => m.s('id');
  String get eventId => m.s('eventId');
  String get daftarId => m.s('daftarId');
  String get booth => m.s('booth');
  String get usaha => m.s('usaha');
  List<String> get kategori => m.ls('kategori');
  String get isi => m.s('isi');
  List<String> get foto => m.ls('foto');
  String get waktu => m.s('waktu');

  /// Lama menunggu, dihitung dari waktu laporan selama belum selesai.
  String get lama => m.i('ms') == 0 || status == 'Selesai' ? m.s('lama') : lamanya(m.i('ms'), 'Menunggu ', '');
  String get status => m.s('status');
  String get korlap => m.s('korlap');
  String get catatan => m.s('catatan');
}

extension type Notif(Json m) {
  String get untuk => m.s('untuk');
  String get jenis => m.s('jenis');
  String get label => m.s('label').isEmpty ? jenis : m.s('label');
  String get judul => m.s('judul');
  String get isi => m.s('isi');
  String get waktu => m.i('ms') == 0 ? m.s('waktu') : lamanya(m.i('ms'), '', ' lalu');
  String get hari {
    if (m.i('ms') == 0) return m.s('hari');
    final a = DateTime.now(), b = DateTime.fromMillisecondsSinceEpoch(m.i('ms')), n = DateTime(a.year, a.month, a.day).difference(DateTime(b.year, b.month, b.day)).inHours;
    return n < 12 ? 'Hari Ini' : (n < 36 ? 'Kemarin' : 'Sebelumnya');
  }
  String get rute => m.s('rute');
  bool get baca => m.b('baca');
}

/// Alat listrik dan perkiraan dayanya (watt), sesuai daftar di Profil Usaha.
const daftarAlat = <String, int>{
  'Cas HP / Tablet Kasir / EDC': 10,
  'Lampu LED Stand': 15,
  'Kipas Angin Meja / Stand': 45,
  'Speaker / Display Promo LED': 60,
  'Kulkas Mini / Cooler Box': 80,
  'Dispenser / Pemanas Air Mini': 190,
  'Blender / Juicer Minuman': 250,
  'Penghangat Nasi / Rice Cooker': 300,
  'Mesin Cup Sealer': 300,
  'Waffle Maker / Pemanggang': 500,
  'Mesin Kopi / Espresso': 650,
  'Kompor Listrik / Induksi': 700,
  'Air Fryer / Deep Fryer Listrik': 750,
};

int totalWatt(Iterable<String> alat) => alat.fold(0, (a, x) => a + (daftarAlat[x] ?? 0));

/// Perkiraan alat bila UMKM belum mengisi daftar alatnya.
List<String> tebakAlat(String kategori) {
  final k = kategori.toLowerCase();
  if (k.contains('minuman')) return ['Lampu LED Stand', 'Kulkas Mini / Cooler Box', 'Blender / Juicer Minuman'];
  if (k.contains('berat') || k.contains('nasi')) return ['Lampu LED Stand', 'Penghangat Nasi / Rice Cooker'];
  if (k.contains('jajanan')) return ['Lampu LED Stand', 'Cas HP / Tablet Kasir / EDC'];
  return ['Lampu LED Stand', 'Cas HP / Tablet Kasir / EDC'];
}

/// Paket termurah yang dayanya cukup. null bila tidak ada yang cukup.
PaketBooth? saranPaket(int watt, List<PaketBooth> paket) {
  final cukup = paket.where((p) => p.watt >= watt).toList()..sort((a, b) => a.harga - b.harga);
  return cukup.isEmpty ? null : cukup.first;
}
