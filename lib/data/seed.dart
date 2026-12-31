import '../widgets/common.dart' show Img;
import 'models.dart';

/// Data contoh, mengikuti isi layar desain. Dipakai saat aplikasi pertama
/// dibuka dan saat "Kembalikan data contoh" ditekan.
Json dataContoh() => {
      'versi': versiData,
      'sesi': '',
      'fase': 'hariH',
      'nomor': 210,
      'akun': _akun,
      'org': _org,
      'event': _event(),
      'daftar': _daftar(),
      'kendala': _kendala,
      'notif': _notif,
      'ulasan': _ulasan,
      'pengumuman': _pengumuman,
      'refund': _refund,
      'fee': _fee,
      'laporan': _laporan,
      'arsip': _arsip,
      'catatan': <String, dynamic>{},
      'saran': _saran,
      'tersimpan': <String, dynamic>{},
      'param': {
        'fee': 40,
        'feeBerlaku': '2027-01-01',
        'minEvent': 3,
        'jam': 2,
        'q1': 'Ramadan & Awal Tahun',
        'q2': 'Lebaran & Libur Sekolah',
        'q3': 'Libur Sekolah & HUT RI',
        'q4': 'Libur Akhir Tahun & Natal',
        'riwayat': [
          {'judul': 'Kendala naik ke pemilik: 3 jam → 2 jam', 'tgl': '12 Feb 2026', 'oleh': 'Dian Pratama (Pemilik Sistem)', 'ket': 'Mempercepat respon kendala listrik saat event ramai'},
        ],
      },
    };

const versiData = 1;

final _akun = [
  {
    'id': 'u1', 'peran': 'umkm', 'nama': 'Sri Wahyuni', 'email': 'mboksri@umkm.id', 'hp': '081329448810', 'sandi': 'mboksri123', 'foto': Img.kuliner, 'nik': '3372045208880004', //
    'alamat': 'Jl. Dr. Radjiman No. 42, Surakarta',
    'usaha': {
      'nama': 'Dapur Mbok Sri', 'kategori': 'Kuliner Berat (Nasi / Lauk)', 'alamat': 'Jl. Dr. Radjiman No. 42, Laweyan, Surakarta', 'kontak': '081329448810', 'medsos': '@dapurmboksri.solo', //
      'produk': [
        {'nama': 'Nasi Liwet Komplit', 'harga': 18000, 'deskripsi': 'Nasi liwet gurih dengan ayam suwir, telur pindang', 'foto': Img.kuliner},
        {'nama': 'Teh Kampul', 'harga': 5000, 'deskripsi': '', 'foto': Img.malam},
      ],
      'alat': ['Lampu LED Stand', 'Penghangat Nasi / Rice Cooker'],
    },
    'setelan': {'bahasa': 0, 'wa': true, 'pengingat': true},
  },
  {
    'id': 'e1', 'peran': 'eo', 'nama': 'Budi Santoso', 'email': 'budi@karyafest.id', 'hp': '081234567890', 'sandi': 'karyafest123', 'foto': Img.eo, 'jabatan': 'Ketua Panitia', 'kota': 'Surakarta', 'orgId': 'o1', //
    'setelan': {'daftar': true, 'bayar': true, 'kendala': true},
  },
  {'id': 'p1', 'peran': 'pemilik', 'nama': 'Dian Pratama', 'email': 'admin@boothhub.id', 'hp': '081188990011', 'sandi': 'pemilik123', 'foto': '', 'jabatan': 'Pemilik Sistem'},
];

Json _o(String id, String nama, String pj, String hp, String status, {String rek = '', String dok = '', String telp = '', String alasan = '', bool percaya = false, String email = '', Json? detail, List<Json>? anggota}) => {
      'id': id, 'nama': nama, 'pj': pj, 'hp': hp, 'status': status, 'rekening': rek, 'dokumen': dok, 'telepon': telp, 'alasan': alasan, 'tepercaya': percaya, 'email': email, 'jenisDok': 'NIB', 'qris': '', //
      'detail': detail ?? {'dokumen': '$dok, Rekening $rek', 'riwayat': '0 event selesai (Pengajuan pertama di platform)', 'rating': 'Belum ada rating', 'kendala': '0 laporan kendala', 'tunggakan': 'Rp0 (Tidak ada tunggakan fee)'},
      'anggota': anggota ??
          [
            {'nama': pj, 'hp': hp, 'peran': 'Admin'},
          ],
    };

final _org = [
  _o('o1', 'Karya Fest Indonesia', 'Budi Santoso', '0812-3456-7890', 'terverifikasi',
      rek: 'BCA 0154-8892-11 a.n. Karya Fest Indonesia', dok: 'NIB_Karya_Fest_Indonesia.pdf', percaya: true, email: 'keuangan@karyafest.id', //
      detail: {'dokumen': 'NIB, KTP PJ, Rekening BCA 0154-8892-11 (Terverifikasi)', 'riwayat': '5 event selesai (Pekan UMKM Solo Raya, Expo Akhir Tahun, dan lainnya)', 'rating': '4,7 / 5,0 (75 ulasan)', 'kendala': '1 laporan (selesai)', 'tunggakan': 'Rp0 (Tidak ada tunggakan fee)'},
      anggota: [
        {'nama': 'Budi Santoso', 'hp': '0812-3456-7890', 'peran': 'Admin'},
        {'nama': 'Pak Hendra', 'hp': '0857-4728-1699', 'peran': 'Korlap'},
        {'nama': 'Agus Setiawan', 'hp': '0813-9876-5432', 'peran': 'Korlap'},
      ]),
  _o('o2', 'Kreasi Lokal Solo', 'Bayu Santoso', '0812-4567-7811', 'menunggu', rek: 'BCA 0154-8892-77 a.n. Kreasi Lokal Solo', dok: 'Surat_Identitas_Kreasi_Lokal.pdf', telp: 'Dihubungi 16 Des 2026: PJ mengonfirmasi jadwal & rekening resmi.', email: 'halo@kreasilokal.id'),
  _o('o3', 'Komunitas Kuliner Taman', 'Rina Kusuma', '0813-9901-4422', 'menunggu', rek: 'BRI 0091-0102-33 a.n. Rina Kusuma', dok: 'Surat_Pengantar_Komunitas.pdf', email: 'rina@kulinertaman.id', //
      detail: {'dokumen': 'KTP PJ, Surat_Pengantar_Komunitas.pdf, Rekening BRI 0091-0102-33', 'riwayat': '1 event selesai (Pasar Takjil Taman)', 'rating': '4,6 / 5,0 (18 ulasan)', 'kendala': '0 laporan kendala', 'tunggakan': 'Rp0 (Tidak ada tunggakan fee)'}),
  _o('o4', 'Expo Timur', 'Laras Wening', '0851-2210-3344', 'menunggu', rek: 'Mandiri 138-00-771122-9 a.n. Expo Timur', dok: 'NIB_Expo_Timur.pdf', email: 'laras@expotimur.id'),
  _o('o5', 'Paguyuban UMKM Solo Raya', 'Hendro Wijaya', '0811-2233-4455', 'terverifikasi', percaya: true, rek: 'Mandiri 138-00-112233-4 a.n. Paguyuban UMKM', dok: 'Akta_Paguyuban.pdf', email: 'bendahara@umkmsoloraya.id', //
      detail: {'dokumen': 'Akta Paguyuban, NPWP, Surat Domisili, Rekening Mandiri 138-00-112233-4 (Lengkap)', 'riwayat': '4 event selesai', 'rating': '4,8 / 5,0', 'kendala': '0 laporan', 'tunggakan': 'Rp0 (Lunas tepat waktu)', 'refund': '100% (6/6)'}),
  _o('o6', 'Bazar Dadakan Barat', 'Andi Pratama', '0857-4411-0092', 'ditolak', alasan: 'Nama pemilik rekening berbeda dengan organisasi maupun PJ, serta telepon tidak dapat dihubungi saat verifikasi.'),
  _o('o7', 'Bazar Kreatif Nusantara', 'Dimas Saputra', '0819-7788-2211', 'terverifikasi', rek: 'BCA 8810-2233-44 a.n. Bazar Kreatif', dok: 'Izin_Event_Lama.pdf', email: 'keuangan@bazarkreatif.id', //
      detail: {'dokumen': 'KTP PJ, Surat Izin Event Lama, Rekening BCA 8810-2233-44', 'riwayat': '3 event selesai, 1 event dibatalkan H-7', 'rating': '3,4 / 5,0 (31 ulasan)', 'kendala': '2 laporan kendala aktif (Refund & Jadwal)', 'tunggakan': 'Rp960.000 (Jatuh tempo terlambat 4 hari)'}),
  _o('o8', 'Pasar Malam Kemuning', 'Bagus Prakoso', '0821-5566-9900', 'dibekukan', alasan: 'Dibekukan sejak 10 Des 2026 karena keterlambatan refund 3 tenant. Seluruh refund kini telah dilampirkan bukti transfernya.'),
  _o('o9', 'Kreasi Muda Nusantara', 'Tegar Prasetya', '0812-9090-1188', 'terverifikasi', rek: 'BNI 0712-3381-20 a.n. Kreasi Muda', dok: 'NIB_Kreasi_Muda.pdf', email: 'tegar@kreasimuda.id'),
];

List<Json> paketStandar(int dasar) => [
      {'nama': 'Paket Hemat', 'ket': 'Lampu & Cas', 'watt': 45, 'harga': dasar, 'cocok': 'Lampu stand & cas HP', 'isi': ['Tenda 2×2 m', 'Meja Lipat', 'Kursi', 'Lampu Stand']},
      {'nama': 'Paket Kuliner', 'ket': 'Daya Sedang', 'watt': 350, 'harga': dasar + 45000, 'cocok': 'Penghangat, kulkas mini, blender', 'isi': ['Tenda 2×2 m', 'Meja Lipat', '2 Kursi', 'Lampu Stand']},
      {'nama': 'Paket Katering', 'ket': 'Daya Besar', 'watt': 750, 'harga': dasar + 95000, 'cocok': 'Kompor listrik, fryer, mesin kopi', 'isi': ['Tenda 3×3 m', 'Meja Lipat', '2 Kursi', 'Lampu Stand', 'Stopkontak']},
    ];

Json panduanContoh(String tanggalBriefing, String venue) => {
      'terbit': true,
      'brfTanggal': tanggalBriefing,
      'brfJam': '14:00 – 15:30',
      'brfLokasi': 'Pendopo $venue',
      'brfCatatan': 'Wajib dihadiri perwakilan usaha untuk pembagian ID card tenant dan pengecekan posisi booth.',
      'ldMulai': '09:00',
      'ldSelesai': '14:00',
      'ldGerbang': 'Gerbang Timur (Depan Parkir Motor)',
      'ldCatatan': 'Kendaraan barang maksimal berhenti 20 menit di area drop-off. Troli barang disediakan di pos panitia.',
      'bkMulai': '21:00',
      'bkSelesai': '22:30',
      'bkCatatan': 'Tenant wajib membersihkan area booth dan mengembalikan meja/kursi pinjaman sebelum meninggalkan lokasi.',
      'listrik': 'Daya sesuai paket yang dipilih. Tenant wajib membawa kabel roll SNI minimal 5 meter.',
      'air': 'Kran air bersih tersedia di sisi utara halaman. Dilarang membuang minyak atau sisa kuah ke selokan.',
      'tataTertib': '• Produk wajib halal, bersih, dan sesuai jenis usaha yang didaftarkan.\n• Dilarang memindahkan meja atau etalase ke luar area booth.\n• Sampah basah dan kering wajib dipisah.\n• Dilarang memutar pengeras suara pribadi.',
    };

/// Membuat daftar booth: [zona] berisi (awalan, nama, jumlah).
List<Json> buatBooth(List<(String, String, int)> zona, {Set<String> terisi = const {}}) => [
      for (final (h, n, jml) in zona)
        for (var i = 1; i <= jml; i++) {'k': '$h$i', 'z': n, 's': terisi.contains('$h$i') ? 'terisi' : 'kosong'},
    ];

Set<String> _isi(List<(String, int)> zona, int n) {
  final semua = [for (final (h, jml) in zona) for (var i = 1; i <= jml; i++) '$h$i'];
  // Pola menyebar supaya denah tampak wajar.
  final urut = [...semua]..sort((a, b) => _acak(a) - _acak(b));
  return urut.take(n).toSet();
}

int _acak(String s) => s.codeUnits.fold(7, (a, c) => (a * 31 + c * 17) % 101);

Json _e(String id, String nama, String org, String eo, String kat, String mulai, String akhir, String daerah, String gambar, double rating, String lencana, int harga, int terisi, int total,
    {String jam = '09.00 – 21.00', String? venue, String? alamat, String deskripsi = '', bool tutup = false, bool selesai = false, String pic = 'Panitia Event (Koordinator Lapangan)', String wa = '085747281699', String status = 'tayang'}) {
  final a = (total / 2).ceil(), b = total - a;
  return {
    'id': id, 'nama': nama, 'orgId': org, 'eo': eo, 'kategori': kat, 'mulai': mulai, 'akhir': akhir, 'daerah': daerah, 'gambar': gambar, 'rating': rating, 'lencana': lencana, //
    'jam': jam, 'venue': venue ?? daerah.split(',').first, 'alamat': alamat ?? daerah, 'kota': daerah.split(',').last.trim(), //
    'deskripsi': deskripsi.isEmpty ? '$nama mempertemukan pelaku UMKM dengan pengunjung di $daerah. Booth, listrik, dan keamanan disiapkan panitia.' : deskripsi,
    'paket': paketStandar(harga), 'gerbang': 'Gerbang Masuk Utama', //
    'booth': buatBooth([('A', 'Zona A — Depan Gerbang', a), ('B', 'Zona B — Tenda Tengah', b)], terisi: _isi([('A', a), ('B', b)], terisi)),
    'status': status, 'tutup': tutup, 'selesai': selesai, 'pic': pic, 'wa': wa, 'izin': 'Surat_Izin_Lokasi.pdf', //
    'sk': 'https://drive.google.com/', 'kode': 'EVT-2026-00${id.substring(2).padLeft(2, '0')}', 'panduan': panduanContoh(mulai, venue ?? daerah.split(',').first), 'diperbarui': '24 Feb 2026 • 14:20 WIB',
  };
}

List<Json> _event() {
  final pasar = _e('ev1', 'Pasar Ramadan Masjid Al-Falah', 'o1', 'Karya Fest Indonesia', 'Kuliner', '2026-03-12', '2026-03-28', 'Surakarta, Jawa Tengah', Img.ramadan, 4.8, 'Event Musiman', 150000, 0, 20,
      jam: '15.30 – 21.00', venue: 'Halaman Masjid Al-Falah', alamat: 'Laweyan, Surakarta', pic: 'Pak Hendra (Koordinator Lapangan)', //
      deskripsi: 'Bazar sore menjelang berbuka puasa untuk pedagang kuliner, takjil, minuman, dan produk UMKM lokal.');
  // Booth terisi berasal dari pendaftaran lunas (15 dari 20).
  final fkn = _e('ev2', 'Festival Kuliner Nusantara', 'o1', 'Karya Fest Indonesia', 'Kuliner', '2026-04-04', '2026-04-06', 'Solo, Jawa Tengah', Img.kuliner, 4.9, 'Populer', 120000, 5, 30, venue: 'Benteng Vastenburg', alamat: 'Pasar Kliwon, Solo', pic: 'Pak Hendra (Koordinator Lapangan)');
  fkn['booth'] = buatBooth([('A', 'Zona A — Makanan Berat', 10), ('B', 'Zona B — Minuman', 10), ('D', 'Zona D — Area Belakang', 10)], terisi: {'A1', 'A4', 'A7', 'B2', 'B6', 'D1'});
  final kreatif = _e('ev3', 'Bazar UMKM Kreatif Solo', 'o1', 'Karya Fest Indonesia', 'Kriya', '2026-04-15', '2026-04-20', 'Solo, Jawa Tengah', Img.malam, 4.7, 'Booth Tersedia', 130000, 0, 14, venue: 'Plaza Sriwedari', alamat: 'Laweyan, Solo', pic: 'Pak Hendra (Koordinator Lapangan)');
  kreatif['booth'] = buatBooth([('A', 'Zona A — Depan Gerbang', 5), ('B', 'Zona B — Zona Tengah', 5), ('C', 'Zona C — Zona Kriya', 4)], terisi: {'A1', 'A2', 'A4', 'B1', 'B3', 'B5', 'C1'});
  return [
    fkn,
    pasar,
    _e('ev4', 'Car Free Day & Pasar Kreatif', 'o5', 'Paguyuban UMKM Solo Raya', 'Fesyen', '2026-03-29', '2026-03-29', 'Slamet Riyadi, Solo', Img.malam, 4.7, 'Booth Tersedia', 100000, 10, 30, jam: '05.30 – 11.00', venue: 'Jl. Slamet Riyadi'),
    _e('ev5', 'Pameran Kriya & Wastra Lokal', 'o5', 'Paguyuban UMKM Solo Raya', 'Kriya', '2026-04-11', '2026-04-12', 'Taman Kota, Solo', Img.kuliner, 4.6, 'Event Musiman', 140000, 7, 18),
    _e('ev6', 'Konser Indie & Bazar Komunitas', 'o5', 'Paguyuban UMKM Solo Raya', 'Acara', '2026-04-25', '2026-04-26', 'Alun-Alun Kidul, Solo', Img.malam, 4.5, 'Penuh', 200000, 24, 24, tutup: true),
    kreatif,
    _e('ev7', 'Pekan Kopi & Minuman Kekinian', 'o5', 'Paguyuban UMKM Solo Raya', 'Minuman', '2026-04-18', '2026-04-19', 'Manahan, Solo', Img.malam, 4.8, 'Booth Tersedia', 110000, 9, 24),
    _e('ev8', 'Bazar Kecantikan & Skincare Lokal', 'o7', 'Bazar Kreatif Nusantara', 'Kecantikan', '2026-05-02', '2026-05-03', 'Malioboro, Yogyakarta', Img.kuliner, 4.9, 'Populer', 160000, 14, 20),
    _e('ev9', 'Festival Wirausaha Mahasiswa', 'o5', 'Paguyuban UMKM Solo Raya', 'Kampus', '2026-05-09', '2026-05-10', 'Kampus UNS, Solo', Img.ramadan, 4.7, 'Booth Tersedia', 85000, 6, 24),
    _e('ev10', 'Pasar Malam Takjil & Jajanan', 'o7', 'Bazar Kreatif Nusantara', 'Kuliner', '2026-03-20', '2026-03-27', 'Kotagede, Yogyakarta', Img.ramadan, 4.6, 'Event Musiman', 95000, 11, 20, jam: '15.00 – 21.00'),
    _e('ev11', 'Expo Craft & Dekorasi Rumah', 'o7', 'Bazar Kreatif Nusantara', 'Kriya', '2026-05-16', '2026-05-17', 'Simpang Lima, Semarang', Img.kuliner, 4.8, 'Booth Tersedia', 175000, 5, 20),
    _e('ev12', 'Fun Run & Bazar Sehat Solo', 'o5', 'Paguyuban UMKM Solo Raya', 'Olahraga', '2026-05-17', '2026-05-17', 'Manahan, Solo', Img.malam, 4.8, 'Booth Tersedia', 125000, 8, 20, jam: '05.00 – 12.00'),
    _e('ev13', 'Solo Tech & Startup Expo', 'o5', 'Paguyuban UMKM Solo Raya', 'Teknologi', '2026-05-23', '2026-05-24', 'Jebres, Surakarta', Img.kuliner, 4.9, 'Populer', 185000, 15, 24),
    _e('ev14', 'Festival Hobi, Komik & Koleksi', 'o7', 'Bazar Kreatif Nusantara', 'Hobi', '2026-05-30', '2026-05-31', 'Sleman, Yogyakarta', Img.ramadan, 4.7, 'Booth Tersedia', 115000, 4, 20),
    _e('ev15', 'Pekan Keluarga & Anak Ceria', 'o7', 'Bazar Kreatif Nusantara', 'Keluarga', '2026-06-06', '2026-06-07', 'Tugu Muda, Semarang', Img.kuliner, 4.8, 'Booth Tersedia', 135000, 3, 20),
    _e('ev16', 'Bursa Otomotif & Aksesoris', 'o5', 'Paguyuban UMKM Solo Raya', 'Otomotif', '2026-06-13', '2026-06-14', 'Alun-Alun Kidul, Solo', Img.malam, 4.6, 'Booth Tersedia', 190000, 2, 20),
    _e('ev17', 'Pekan Kreatif Surakarta', 'o5', 'Paguyuban UMKM Solo Raya', 'Kriya', '2026-03-18', '2026-03-20', 'Laweyan, Surakarta', Img.malam, 4.7, 'Booth Tersedia', 150000, 6, 20),
    _e('ev18', 'Bazar Kuliner Nusantara', 'o5', 'Paguyuban UMKM Solo Raya', 'Kuliner', '2026-04-25', '2026-04-27', 'Banjarsari, Solo', Img.kuliner, 4.8, 'Booth Tersedia', 150000, 7, 20),
    _e('ev19', 'Pekan UMKM Solo Raya', 'o1', 'Karya Fest Indonesia', 'Kuliner', '2026-02-22', '2026-02-24', 'Banjarsari, Solo', Img.ramadan, 4.6, 'Selesai', 150000, 17, 20, selesai: true),
    _e('ev20', 'Festival Jajanan Nusantara', 'o5', 'Paguyuban UMKM Solo Raya', 'Kuliner', '2026-05-05', '2026-05-07', 'Jebres, Solo', Img.kuliner, 4.7, 'Booth Tersedia', 150000, 5, 20),
    {
      ..._e('ev21', 'Festival Karya Nusantara', 'o9', 'Kreasi Muda Nusantara', 'Kriya', '2026-12-18', '2026-12-20', 'Alun-alun Kidul Solo', Img.kuliner, 0, 'Booth Tersedia', 350000, 0, 42, status: 'ditinjau',
          deskripsi: 'Festival kuliner & kriya UMKM akhir tahun dengan panggung musik akustik, area duduk pengunjung, dan 42 booth terkurasi di Alun-alun Kidul Solo.'),
      'paket': [
        {'nama': 'Lapak Takjil 2x2', 'ket': '', 'watt': 450, 'harga': 350000, 'cocok': 'Lampu dan penghangat', 'isi': ['Meja', '2 Kursi']},
        {'nama': 'Tenda Kuliner 3x3', 'ket': '', 'watt': 900, 'harga': 550000, 'cocok': 'Kompor listrik kecil', 'isi': ['Tenda kerucut', 'Meja', '2 Kursi']},
        {'nama': 'Stan Pojok 3x3', 'ket': '', 'watt': 1300, 'harga': 850000, 'cocok': 'Alat masak besar', 'isi': ['Tenda kerucut', 'Lampu sorot', 'Meja', '2 Kursi']},
      ],
      'izin': 'Izin_Alun_Alun_Kidul.pdf', 'izinTanggal': '18–20 Des 2026', 'izinCatatan': 'Nomor Surat: 420/118/Pem-Solo/XII/2026', 'pertama': true, 'sisaTinjau': 18, //
    },
    {
      ..._e('ev22', 'Bazar Kuliner Malam Taman', 'o3', 'Komunitas Kuliner Taman', 'Kuliner', '2026-12-26', '2026-12-28', 'Taman Balekambang Solo', Img.malam, 0, 'Booth Tersedia', 950000, 0, 28, status: 'ditinjau',
          deskripsi: 'Bazar kuliner malam tematik di area taman kota dengan 28 booth makanan siap saji dan pertunjukan lampu hias.'),
      'paket': [
        {'nama': 'Stan Taman 2x2', 'ket': '', 'watt': 450, 'harga': 950000, 'cocok': '', 'isi': ['Meja', '2 Kursi']},
        {'nama': 'Tenda Malam 3x3', 'ket': '', 'watt': 900, 'harga': 1250000, 'cocok': '', 'isi': ['Tenda', 'Meja']},
        {'nama': 'Paviliun Utama', 'ket': '', 'watt': 1300, 'harga': 1600000, 'cocok': '', 'isi': ['Paviliun', 'Meja']},
      ],
      'izin': 'Surat_Izin_Taman.pdf', 'izinTanggal': '12–14 Des 2026', 'izinCatatan': 'Nomor Surat: 510/042/Disp-Solo/XII/2026', 'pertama': false, 'sisaTinjau': 0, //
    },
  ];
}

Json _d(int no, String ev, String usaha, String pemilik, String hp, String jenis, String produk, String paket, int watt, int harga, String booth, String zona, String tahap, String waktu,
        {String akun = '', String bukti = '', String bayar = '', String alasan = '', String foto = Img.kuliner, String rek = '', Json? hadir, bool ulas = false, bool perbaikan = false, bool cekBayar = false}) =>
    {
      'id': 'BTH-2026-0$no', 'eventId': ev, 'akunId': akun, 'usaha': usaha, 'pemilik': pemilik, 'hp': hp, 'jenis': jenis, 'produk': produk, 'paket': paket, 'watt': watt, 'harga': harga, 'booth': booth, 'zona': zona, //
      'tahap': tahap, 'waktu': waktu, 'bukti': bukti, 'waktuBayar': bayar, 'alasan': alasan, 'foto': foto, 'rekening': rek, 'hadir': hadir ?? <String, dynamic>{}, 'sudahUlas': ulas, 'perbaikan': perbaikan,
      if (cekBayar) 'cekBayar': true,
    };

const _zA = 'Zona A — Depan Gerbang', _zB = 'Zona B — Tenda Tengah';

List<Json> _daftar() {
  Json lunas(int no, String usaha, String pemilik, String hp, String jenis, String produk, String booth, {int paket = 1, Json? hadir, String rek = ''}) {
    final p = paketStandar(150000)[paket];
    return _d(no, 'ev1', usaha, pemilik, hp, jenis, produk, p['nama'], p['watt'], p['harga'], booth, booth.startsWith('A') ? _zA : _zB, 'lunas', '02 Mar 2026, 10:0${no % 10} WIB', //
        bukti: Img.bukti, bayar: '03 Mar 2026, 09:1${no % 10} WIB', hadir: hadir, rek: rek);
  }

  Json h(String j1, [String? j2]) => {'1': j1, '2': ?j2};

  return [
    _d(195, 'ev1', 'Dapur Mbok Sri', 'Sri Wahyuni', '081329448810', 'Kuliner Berat', 'Nasi Liwet Komplit Rp18.000, Teh Kampul Rp5.000', 'Paket Kuliner', 350, 195000, 'A2', _zA, 'menunggu', '05 Mar 2026, 09:12 WIB', akun: 'u1', rek: 'BCA 015-382-9910 (Sri W.)'),
    _d(196, 'ev1', 'Kue Basah Mbak Rina', 'Rina Kusuma', '081399881122', 'Jajanan', 'Klepon, Lemper Ayam, Kue Lumpur Rp5.000–Rp10.000', 'Paket Hemat', 45, 150000, 'A4', _zA, 'menunggu', '05 Mar 2026, 10:40 WIB', foto: Img.malam),
    _d(197, 'ev2', 'Es Buah Segar Pak Budi', 'Budi Hartanto', '085722114433', 'Minuman Segar', 'Es Buah Campur Rp10.000, Es Kelapa Muda Rp8.000', 'Paket Kuliner', 350, 165000, 'B1', 'Zona B — Minuman', 'menunggu', '06 Mar 2026, 08:15 WIB', foto: Img.ramadan),
    _d(198, 'ev3', 'Kopi Kenangan Solo', 'Dimas Pratama', '082177665544', 'Minuman', 'Es Kopi Susu Gula Aren Rp18.000, Matcha Latte Rp20.000', 'Paket Kuliner', 350, 175000, 'C2', 'Zona C — Zona Kriya', 'lunas', '06 Mar 2026, 11:05 WIB', bukti: Img.bukti, bayar: '06 Mar 2026, 13:02 WIB', foto: Img.malam),
    lunas(181, 'Dimsum Ceria', 'Hendra Wijaya', '081122334455', 'Kuliner Ringan', 'Dimsum Ayam Udang Rp18.000, Hakau Rp20.000', 'A1', hadir: h('15.02', '15.10'), rek: 'BCA 015-771-2098 (Hendra W.)'),
    _d(183, 'ev1', 'Warung Mbak Yanti', 'Yanti Lestari', '081566778899', 'Kuliner Berat', 'Soto Ayam Lamongan Rp18.000, Rawon Daging Rp25.000', 'Paket Kuliner', 350, 195000, 'B1', _zB, 'tagihan', '04 Mar 2026, 15:10 WIB', bukti: Img.bukti, bayar: '13 Mar 2026, 09:40 WIB', cekBayar: true, foto: Img.kuliner),
    _d(184, 'ev2', 'Bakso Malang Mas Adi', 'Adi Nugroho', '081733445566', 'Kuliner Berat', 'Bakso Campur Komplit Rp20.000, Siomay Kuah Rp15.000', 'Paket Katering', 750, 215000, 'B3', 'Zona B — Minuman', 'lunas', '03 Mar 2026, 10:00 WIB', bukti: Img.bukti, bayar: '04 Mar 2026, 09:15 WIB'),
    _d(185, 'ev2', 'Seblak Hot Merapi', 'Tania Putri', '081944556677', 'Kuliner Pedas', 'Seblak Ceker Rp15.000, Seblak Bakso Rp18.000', 'Paket Katering', 750, 215000, 'D3', 'Zona D — Area Belakang', 'lunas', '04 Mar 2026, 16:05 WIB', bukti: Img.bukti, bayar: '04 Mar 2026, 16:40 WIB', foto: Img.malam),
    _d(186, 'ev3', 'Kerajinan Batik Sari', 'Sari Wulandari', '082299001122', 'Kriya & Fesyen', 'Batik Cap Rp85.000, Tote Bag Batik Rp60.000', 'Paket Hemat', 45, 130000, 'C4', 'Zona C — Zona Kriya', 'menunggu', '05 Mar 2026, 11:20 WIB', alasan: 'Foto produk kurang jelas, mohon unggah ulang.', perbaikan: true),
    _d(187, 'ev1', 'Minuman Boba Kekinian', 'Reza Mahendra', '085677889900', 'Minuman', 'Brown Sugar Boba Rp18.000', 'Paket Kuliner', 350, 195000, 'B4', _zB, 'ditolak', '03 Mar 2026, 08:50 WIB', alasan: 'Kuota minuman di Zona B sudah penuh.', foto: Img.ramadan),
    lunas(161, 'Kopi Kenangan Senja', 'Arif Rahman', '081234110022', 'Minuman', 'Kopi Susu Rp15.000', 'B3', hadir: h('15.20', '15.52')),
    lunas(162, 'Es Buah Segar Nusantara', 'Hendra Purnomo', '081234110033', 'Minuman Segar', 'Es Buah Rp12.000', 'B2', paket: 0, hadir: h('15.11', '15.18'), rek: 'BRI 0031-01-088120-50-4 (Hendra P.)'),
    lunas(163, 'Batik Tulis Laweyan', 'Ratna Kartika', '081234110044', 'Kriya & Fesyen', 'Batik Tulis Rp250.000', 'A3', paket: 0, hadir: h('15.25'), rek: 'Mandiri 138-00-2219044-8 (Ratna K.)'),
    lunas(164, 'Warung Teh Solo', 'Wahyu Tri', '081234110055', 'Minuman', 'Teh Oplosan Rp6.000', 'A5', paket: 0, hadir: h('15.32', '16.32')),
    lunas(165, 'Sate Kere Mbah Tun', 'Tun Sartinah', '081234110066', 'Kuliner Berat', 'Sate Kere Rp15.000', 'A6', hadir: h('15.14', '15.21')),
    lunas(166, 'Kolak Pisang Bu Ani', 'Ani Suryani', '081234110077', 'Jajanan', 'Kolak Pisang Rp8.000', 'A7', paket: 0, hadir: h('15.05', '15.09')),
    lunas(167, 'Martabak Mini Mas Rio', 'Rio Febrian', '081234110088', 'Jajanan', 'Martabak Mini Rp10.000', 'A8', hadir: h('15.41', '15.44')),
    lunas(168, 'Es Teler Sultan', 'Sultan Akbar', '081234110099', 'Minuman Segar', 'Es Teler Rp15.000', 'A9', hadir: h('15.36', '15.29')),
    lunas(169, 'Kopi Senja Nusantara', 'Galih Prabowo', '081234110110', 'Minuman', 'Kopi Tubruk Rp10.000', 'B5', hadir: h('15.19', '15.27')),
    lunas(170, 'Takjil Berkah Laweyan', 'Nur Aini', '081234110121', 'Jajanan', 'Gorengan & Kurma Rp10.000', 'B6', paket: 0, hadir: h('15.08', '15.12')),
    lunas(171, 'Mie Ayam Jamur', 'Joko Susilo', '081234110132', 'Kuliner Berat', 'Mie Ayam Rp15.000', 'B7', hadir: h('15.17')),
    lunas(172, 'Sosis Bakar Jumbo 99', 'Rizky Aditya', '081234110143', 'Jajanan', 'Sosis Bakar Rp12.000', 'B8', hadir: h('15.28')),
    // Riwayat Mbok Sri di event lain.
    _d(201, 'ev17', 'Dapur Mbok Sri', 'Sri Wahyuni', '081329448810', 'Kuliner Berat', 'Nasi Liwet Komplit Rp18.000', 'Paket Hemat', 45, 150000, 'B1', _zB, 'lunas', '01 Mar 2026, 08:20 WIB', akun: 'u1', bukti: Img.bukti, bayar: '01 Mar 2026, 08:44 WIB', foto: Img.malam),
    _d(140, 'ev19', 'Dapur Mbok Sri', 'Sri Wahyuni', '081329448810', 'Kuliner Berat', 'Nasi Liwet Komplit Rp18.000', 'Paket Kuliner', 350, 195000, 'A2', _zA, 'selesai', '10 Feb 2026, 10:02 WIB', akun: 'u1', bukti: Img.bukti, bayar: '10 Feb 2026, 10:20 WIB', foto: Img.ramadan, hadir: {'1': '07.45', '2': '07.50', '3': '07.48'}),
    _d(202, 'ev18', 'Dapur Mbok Sri', 'Sri Wahyuni', '081329448810', 'Kuliner Berat', 'Nasi Liwet Komplit Rp18.000', 'Paket Kuliner', 350, 195000, 'A4', _zA, 'tagihan', '12 Mar 2026, 19:05 WIB', akun: 'u1'),
    _d(182, 'ev20', 'Dapur Mbok Sri', 'Sri Wahyuni', '081329448810', 'Kuliner Berat', 'Nasi Liwet Komplit Rp18.000', 'Paket Hemat', 45, 150000, 'A6', _zA, 'kedaluwarsa', '02 Mar 2026, 13:40 WIB', akun: 'u1', alasan: 'Batas waktu pembayaran 30 menit terlewat.'),
  ];
}

final _kendala = [
  {'id': 'knd-1', 'eventId': 'ev1', 'daftarId': 'BTH-2026-0165', 'booth': 'A6', 'usaha': 'Sate Kere Mbah Tun', 'kategori': ['Air', 'Kebersihan'], 'isi': 'Air di keran cuci booth A6 keruh dan berbau saat hari ke-2 acara, serta tempat sampah di belakang jalur A penuh sehingga air cucian menggenang.', 'foto': [Img.ramadan, Img.malam], 'waktu': '13 Mar 2026, 14:10 WIB', 'lama': 'Menunggu 3 jam 20 mnt', 'status': 'Belum Ditangani', 'korlap': '', 'catatan': ''},
  {'id': 'knd-2', 'eventId': 'ev1', 'daftarId': 'BTH-2026-0169', 'booth': 'B5', 'usaha': 'Kopi Senja Nusantara', 'kategori': ['Listrik', 'Tenda & Meja'], 'isi': 'Colokan listrik di tiang tengah padam saat beban puncak. Satu kaki meja display juga goyang dan butuh ganjalan.', 'foto': [Img.malam], 'waktu': '13 Mar 2026, 15:45 WIB', 'lama': 'Menunggu 1 jam 45 mnt', 'status': 'Sedang Ditangani', 'korlap': 'Agus Setiawan', 'catatan': 'Pindahkan jalur daya Booth B5 ke panel cadangan dan bawa meja pengganti.'},
  {'id': 'knd-3', 'eventId': 'ev19', 'daftarId': '', 'booth': 'B1', 'usaha': 'Batik Sekar Arum', 'kategori': ['Cuaca', 'Keamanan', 'Sinyal'], 'isi': 'Tampias hujan masuk dari sisi gerbang selatan dan sinyal pembayaran QRIS sempat terputus di area tenda.', 'foto': <String>[], 'waktu': '23 Feb 2026, 14:15 WIB', 'lama': 'Selesai ditangani', 'status': 'Selesai', 'korlap': 'Pak Hendra', 'catatan': 'Sudah dipasang terpal tambahan dan router Wi-Fi panitia dibagikan ke zona B.'},
];

Json _n(String untuk, String jenis, String judul, String isi, String waktu, String rute, {String hari = 'Hari Ini', bool baca = false, String label = ''}) => {'untuk': untuk, 'jenis': jenis, 'judul': judul, 'isi': isi, 'waktu': waktu, 'rute': rute, 'hari': hari, 'baca': baca, 'label': label};

final _notif = [
  _n('u1', 'Hasil Kurasi', 'Pendaftaran Bazar Kuliner Nusantara Lolos', 'Menu nasi liwet dan teh kampul lolos seleksi. Tagihan sudah bisa dibayar.', '10 mnt lalu', '/status/BTH-2026-0202'),
  _n('u1', 'Pengingat Bayar', 'Tagihan Bazar Kuliner Nusantara', 'Booth A4 ditahan untukmu. Setelah membuka tagihan, kamu punya waktu 30 menit untuk melunasi Rp195.000.', '2 jam lalu', '/status/BTH-2026-0202'),
  _n('u1', 'Verifikasi Selesai', 'Pembayaran Pekan UMKM Solo Raya Terverifikasi', 'Booth A2 resmi terkonfirmasi. Tanda terima digital dan panduan event sudah tersedia.', '20 Feb 2026', '/status/BTH-2026-0140', hari: 'Kemarin', baca: true),
  _n('o1', 'Pembayaran', 'Warung Mbak Yanti mengirim bukti bayar', 'Booth B1 • Rp195.000, perlu dicek', '2 mnt lalu', '/eo/pendaftar/BTH-2026-0183', label: 'Cek Pembayaran'),
  _n('o1', 'Pendaftaran', 'Es Buah Segar Pak Budi mendaftar', 'Menunggu seleksi • Minuman Segar', '5 mnt lalu', '/eo/pendaftar/BTH-2026-0197', label: 'Pendaftaran Baru'),
  _n('o1', 'Pembayaran', 'Kopi Kenangan Solo sudah membayar', 'Booth C2 • Rp175.000 lunas, tiket terbit', '25 mnt lalu', '/eo/pendaftar/BTH-2026-0198', label: 'Pembayaran Masuk'),
  _n('o1', 'Kendala', 'Booth B5 lapor kendala Listrik', 'Colokan tiang tengah padam saat beban puncak', '1 jam lalu', '/eo/kendala/knd-2', label: 'Kendala Baru', baca: true),
  _n('o1', 'Check-in', '10 dari 13 tenant sudah check-in', 'Pasar Ramadan Al-Falah • 3 belum hadir', 'Kemarin', '/eo/event/ev1/kehadiran', hari: 'Kemarin', baca: true, label: 'Rekap Kehadiran'),
  _n('o1', 'Ulasan', '3 ulasan baru untuk Pasar Ramadan', 'Rata-rata penilaian 4,7 / 5 bintang', '2 hari lalu', '/eo/event/ev1/ulasan', hari: 'Kemarin', baca: true, label: 'Ulasan Tenant'),
  _n('pemilik', 'Laporan UMKM', '2 laporan UMKM baru menunggu ditangani', 'Terbaru: Kopi Senja Nusantara • Refund H-7 belum diterima', '15 mnt lalu', '/pemilik/laporan'),
  _n('pemilik', 'Verifikasi EO', '3 EO menunggu verifikasi akun', 'Kreasi Lokal, Expo Timur & 1 lainnya', '1 jam lalu', '/pemilik'),
  _n('pemilik', 'Tinjau Event', '2 event menunggu tinjauan pemilik', 'Bazar Kuliner Malam Taman & Festival Karya Nusantara', 'Lewat batas', '/pemilik/tinjau', label: 'Tinjau Event • Lewat 1×24 Jam'),
  _n('pemilik', 'Fee', '1 bukti transfer fee menunggu dicek', 'Bazar Syawal Komunitas • Rp1.368.000', 'Kemarin', '/pemilik/fee', hari: 'Kemarin', baca: true, label: 'Bukti Fee'),
  _n('pemilik', 'Fee', '1 tagihan fee melewati jatuh tempo', 'Bazar Kreatif Nusantara • Rp960.000 belum dilunasi', '2 hari lalu', '/pemilik/fee', hari: 'Kemarin', baca: true, label: 'Fee Terlambat'),
];

final _ulasan = [
  {'eventId': 'ev1', 'nama': 'Dapur Mbok Sri', 'nilai': 5, 'isi': 'Pengunjung ramai sejak sore hingga malam. Panitia sigap membantu saat butuh tambahan air bersih.', 'waktu': '25 Feb 2026', 'lama': 'sebulan lalu', 'booth': 'Booth A2 • Zona Kuliner', 'jenis': 'Usaha Kuliner', 'foto': Img.kuliner, 'jumlah': 6},
  {'eventId': 'ev1', 'nama': 'Es Buah Segar Nusantara', 'nilai': 4, 'isi': 'Jalur antrean cukup rapi. Saran tambah lampu sorot di pojok timur.', 'waktu': '25 Feb 2026', 'lama': 'sebulan lalu', 'booth': 'Booth B1 • Zona Minuman', 'jenis': 'Usaha Minuman', 'foto': Img.malam, 'jumlah': 2},
  {'eventId': 'ev1', 'nama': 'Batik Tulis Laweyan', 'nilai': 3, 'isi': 'Sinyal pembayaran QRIS di tenda dalam agak lambat pada jam ramai, mohon sediakan Wi-Fi panitia di event berikutnya.', 'waktu': '24 Feb 2026', 'lama': 'sebulan lalu', 'booth': 'Booth C3 • Zona Kriya', 'jenis': 'Usaha Kriya', 'foto': Img.ramadan, 'jumlah': 4},
  {'eventId': '', 'nama': 'Warung Teh Solo', 'nilai': 5, 'isi': 'Pengunjung ramai menjelang buka puasa, panitia sigap bantu pasang listrik.', 'waktu': '10 Mar 2026', 'lama': '3 hari lalu', 'booth': 'Booth B2', 'jenis': 'Usaha Minuman', 'foto': '', 'jumlah': 5, 'baru': true},
  {'eventId': '', 'nama': 'Es Dawet Ayu Mas Budi', 'nilai': 4, 'isi': 'Area gerbang masuk strategis, hanya saja loading barang sore agak padat.', 'waktu': '06 Mar 2026', 'lama': 'seminggu lalu', 'booth': 'Booth A5', 'jenis': 'Usaha Minuman', 'foto': '', 'jumlah': 3},
];

final _pengumuman = [
  {'eventId': 'ev1', 'event': 'Pasar Ramadan', 'judul': 'Technical Meeting', 'isi': 'TM wajib diikuti perwakilan usaha pada 10 Mar 2026 pukul 15.00 WIB di aula masjid.', 'sasaran': 'Semua Tenant', 'tgl': '09 Mar 2026', 'baca': '11 / 13 membaca'},
  {'eventId': 'ev1', 'event': 'Pasar Ramadan', 'judul': 'Aturan Kabel Terminal Standar', 'isi': 'Harap membawa terminal kuningan minimal 4 lubang ber-SNI agar aman saat beban puncak.', 'sasaran': 'Zona A', 'tgl': '08 Mar 2026', 'baca': '7 / 7 membaca'},
];

final _refund = [
  {'eventId': '', 'event': 'Bazar Sore Laweyan', 'usaha': 'Es Cendol Dawet Ayu', 'booth': 'A3', 'paket': 'Paket Hemat', 'nominal': 140000, 'rekening': 'BCA 015-662-1180 (Ayu D.)', 'selesai': true, 'tgl': '10 Mar 2026', 'bukti': ''},
];

final _fee = [
  {'id': '041', 'orgId': 'o5', 'event': 'Bazar Syawal Komunitas', 'eo': 'Paguyuban UMKM Solo Raya', 'booth': 18, 'gross': 3420000, 'fee': 1368000, 'status': 'Perlu Dicek', 'terbit': '15 Des 2026', 'tempo': '18 Des 2026', 'email': 'bendahara@umkmsoloraya.id', 'bukti': 'Bukti_Transfer_Syawal.jpg', 'buktiMeta': 'BCA • Rp1.368.000 • 16 Des 2026', 'sub': '18 booth'},
  {'id': '038', 'orgId': 'o7', 'event': 'Pekan Kreatif Nusantara', 'eo': 'Bazar Kreatif Nusantara', 'booth': 12, 'gross': 2400000, 'fee': 960000, 'status': 'Terlambat', 'terbit': '11 Des 2026', 'tempo': '14 Des 2026', 'email': 'keuangan@bazarkreatif.id', 'bukti': '', 'sub': '14 Des'},
  {'id': '042', 'orgId': 'o1', 'event': 'Pekan UMKM Solo Raya', 'eo': 'Karya Fest Indonesia', 'booth': 18, 'gross': 3240000, 'fee': 1296000, 'status': 'Belum Dibayar', 'terbit': '17 Des 2026', 'tempo': '20 Des 2026', 'email': 'keuangan@karyafest.id', 'bukti': '', 'sub': '20 Des'},
  {'id': '034', 'orgId': 'o5', 'event': 'Bazar Batik Komunitas', 'eo': 'Paguyuban UMKM Solo Raya', 'booth': 24, 'gross': 4800000, 'fee': 1920000, 'status': 'Lunas', 'terbit': '8 Des 2026', 'tempo': '11 Des 2026', 'email': 'bendahara@umkmsoloraya.id', 'bukti': 'Bukti_Transfer_Batik.jpg', 'buktiMeta': 'BCA • Rp1.920.000 • 10 Des 2026', 'sub': '11 Des'},
  {'id': '029', 'orgId': 'o1', 'event': 'Bazar Akhir Tahun 2025', 'eo': 'Karya Fest Indonesia', 'booth': 24, 'gross': 4800000, 'fee': 1920000, 'status': 'Lunas', 'terbit': '28 Des 2025', 'tempo': '31 Des 2025', 'email': 'keuangan@karyafest.id', 'bukti': 'Bukti_Transfer_2025.jpg', 'buktiMeta': 'BCA • Rp1.920.000 • 30 Des 2025', 'sub': '31 Des'},
];

Json _l(String no, String tgl, String usaha, String event, String status, String jenis, String isi, String foto, String eo, String orgId, String pj, String hp, String riwayat, {String hasil = '', String selesai = ''}) => {
      'id': 'LP-2612-$no', 'tgl': '$tgl Des 2026', 'usaha': usaha, 'event': event, 'status': status, 'jenis': jenis, 'isi': isi, 'foto': foto, 'eo': eo, 'orgId': orgId, 'pj': pj, 'hp': hp, //
      'riwayat': [riwayat], 'hasil': hasil, 'selesai': selesai,
    };

final _laporan = [
  _l('05', '18', 'Kopi Senja Nusantara', 'Bazar Kreatif Nusantara', 'Baru', 'Laporan tentang panitia', 'Refund sebesar Rp450.000 belum diterima lewat 10 hari kerja setelah event dibatalkan sepihak oleh panitia.', 'Bukti pembayaran QRIS & chat refund', 'Bazar Kreatif Nusantara', 'o7', 'Dimas Saputra', '0819-7788-2211', '18 Des, 09.15 — Laporan masuk dari UMKM Kopi Senja Nusantara.'),
  _l('04', '17', 'Batik Laris Solo', 'Pasar Seni Akhir Tahun', 'Baru', 'Kendala > 2 jam belum ditangani', 'Daya listrik booth paket 900W tidak menyala saat pembukaan dan sudah lebih dari 3 jam tidak ada teknisi piket di lokasi.', 'Foto panel listrik booth B-04 mati', 'Komunitas Kuliner Taman', 'o3', 'Rina Kusuma', '0813-9901-4422', '17 Des, 11.20 — Kendala dilaporkan ke panitia (belum direspons > 2 jam).'),
  _l('03', '16', 'Bakso Malang Cak Budi', 'Pekan Jajanan Malam', 'Diproses', 'Laporan tentang panitia', 'Ukuran tenda yang diberikan 2x2m padahal paket yang dibayar adalah 3x3m di zona kuliner utama.', 'Pengukuran tenda booth zona kuliner', 'Paguyuban UMKM Solo Raya', 'o5', 'Hendro Wijaya', '0811-2233-4455', '16 Des, 14.10 — Pemilik menghubungi EO. EO sepakat mengembalikan selisih sewa Rp250.000.', hasil: 'EO setuju mengembalikan selisih sewa Rp250.000 paling lambat 19 Des 2026.'),
  _l('02', '15', 'Dimsum Mentai Kita', 'Bazar Kreatif Nusantara', 'Diproses', 'Laporan tentang panitia', 'Jadwal loading barang diubah mendadak H-1 malam tanpa pemberitahuan di grup tenant.', '', 'Bazar Kreatif Nusantara', 'o7', 'Dimas Saputra', '0819-7788-2211', '15 Des, 19.30 — Peringatan pertama dikirim ke EO agar memberi kompensasi jam buka.', hasil: 'Menunggu konfirmasi kompensasi perpanjangan jam operasional 2 jam dari panitia.'),
  _l('01', '12', 'Es Teh Solo Asli', 'Gebyar UMKM Kota', 'Selesai', 'Laporan tentang panitia', 'Deposit kebersihan Rp100.000 belum dikembalikan setelah pembongkaran booth selesai.', 'Kondisi area booth bersih pasca event', 'Karya Fest Indonesia', 'o1', 'Budi Santoso', '0812-3456-7890', '12 Des, 16.00 — Laporan diteruskan ke EO.', hasil: 'EO Karya Fest Indonesia telah mentransfer kembali deposit Rp100.000 dan pelapor mengonfirmasi dana sudah diterima.', selesai: '14 Des 2026'),
];

Json _r(String booth, String umkm, String jenis, String paket, int harga, String status, String jam, int kendala, int menit, int nilai) =>
    {'booth': booth, 'umkm': umkm, 'jenis': jenis, 'paket': paket, 'harga': harga, 'status': status, 'jam': jam, 'kendala': kendala, 'menit': menit, 'nilai': nilai};
Json _k(String jenis, String booth, String lama, String hasil) => {'jenis': jenis, 'booth': booth, 'lama': lama, 'hasil': hasil};

/// Laporan event lama (rekapnya sudah dibekukan saat event selesai).
final _arsip = [
  {
    'id': 'takjil', 'nama': 'Bazar Takjil Kampung Baru (Feb 2026)', 'terisi': 20, 'total': 20, 'hadir': 18, 'terlambat': 1, 'absen': 1, 'rating': 4.8, 'ulasan': 18, 'gross': 3800000, //
    'baris': [
      _r('A1', 'Dimsum Ceria', 'Kuliner', 'Paket Kuliner', 195000, 'Hadir', '14.30', 0, 0, 5),
      _r('A3', 'Kolak Pisang Bu Ani', 'Minuman', 'Paket Hemat', 165000, 'Hadir', '14.42', 1, 12, 5),
      _r('B2', 'Es Teler Sultan', 'Minuman', 'Paket Hemat', 165000, 'Terlambat', '15.20', 1, 20, 4),
      _r('C1', 'Martabak Mini Mas Rio', 'Jajanan', 'Paket Hemat', 165000, 'Tidak Hadir', '', 0, 0, 0),
    ],
    'kendala': [_k('Tempat sampah penuh', 'A3', '12 menit', 'Selesai, petugas ganti kantong sampah'), _k('Parkir pengunjung padat', 'B2', '20 menit', 'Selesai, diarahkan ke kantong parkir selatan')],
    'reviews': [{'author': 'Dimsum Ceria (Booth A1)', 'score': '5 / 5', 'quote': 'Pembeli membludak dari jam 4 sore, alur masuk tenant tertib.'}],
    'catatan': 'Kebersihan area takjil terjaga baik, perlu tambahan 2 tempat sampah di dekat pintu keluar.',
    'saran': ['Buka kloter sore tambahan 6 booth di jalur pedestrian timur.', 'Tambah 2 titik tempat sampah besar di area minuman.'],
  },
  {
    'id': 'expo', 'nama': 'Expo Produk Akhir Tahun (Des 2025)', 'terisi': 23, 'total': 24, 'hadir': 21, 'terlambat': 1, 'absen': 1, 'rating': 4.8, 'ulasan': 22, 'gross': 4600000, //
    'baris': [
      _r('A1', 'Batik Tulis Sekar', 'Fesyen', 'Paket Kriya', 150000, 'Hadir', '08.45', 0, 0, 5),
      _r('C4', 'Kriya Rotan Solo', 'Kriya', 'Paket Kriya', 150000, 'Terlambat', '09.35', 1, 20, 5),
      _r('B6', 'Tas Rajut Jogja', 'Kriya', 'Paket Kriya', 150000, 'Tidak Hadir', '', 0, 0, 0),
    ],
    'kendala': [_k('Tampias hujan sisi barat', 'C4', '20 menit', 'Selesai, pasang terpal pelindung'), _k('Suara panggung terlalu keras', 'B2', '10 menit', 'Selesai, volume speaker diturunkan')],
    'reviews': [{'author': 'Batik Tulis Sekar (Booth A1)', 'score': '5 / 5', 'quote': 'Lokasi strategis dan panitia sangat membantu saat loading barang.'}],
    'catatan': 'Komposisi 40% kriya & fesyen membuat pengunjung betah berkeliling lebih lama.',
    'saran': ['Pertahankan kuota 40% untuk UMKM kriya dan fesyen.', 'Pasang tirai pelindung hujan sejak awal di sisi barat.'],
  },
];

final _saran = [
  {'judul': 'Buka daftar 14 hari sebelum acara', 'label': 'Tercapai', 'ket': 'Target sederhana: minimal 7 hari • Tercapai: 9 hari'},
  {'judul': 'Filter & cek sumber air bersih', 'label': 'Saran UMKM', 'ket': 'Dari 4 laporan peserta (air keruh) • Wajib cek 1 hari sebelum acara'},
];
