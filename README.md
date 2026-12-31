# BoothHub

Aplikasi Flutter BoothHub untuk tiga peran: UMKM, Panitia (EO), dan Pemilik Sistem. Tampilannya mengikuti desain terbaru di ZIP UMKM, PANITIA, dan PEMILIK (30 Des 2026), alurnya mengikuti alur yang sudah disepakati.

## Menjalankan di VS Code

1. Pasang Flutter terbaru (minimal Dart 3.13.4). Kalau versinya kurang, jalankan `flutter upgrade`.
2. Buka folder ini di VS Code: **File > Open Folder**, pilih folder `boothhub` yang berisi `pubspec.yaml`.
3. Buka **Terminal > New Terminal**, lalu ketik `flutter pub get`.
4. Tekan **F5**, pilih **BoothHub di Chrome**. Untuk HP atau emulator, pilih perangkatnya di pojok kanan bawah dulu.

Lewat terminal: `flutter run -d chrome`.

Windows: kalau muncul pesan "Building with plugins requires symlink support", nyalakan **Developer Mode** di Settings, lalu ulangi.

## Akun contoh

| Peran | Email | Kata sandi |
| --- | --- | --- |
| UMKM | mboksri@umkm.id | mboksri123 |
| Panitia | budi@karyafest.id | karyafest123 |
| Pemilik | admin@boothhub.id | boothhub123 |

Akun yang dulu dibuat di aplikasi BoothHub versi Supabase tetap bisa dipakai masuk.

Splash, Masuk, dan Daftar Akun sama untuk semua peran. Setelah masuk, tiap akun dibawa ke berandanya sendiri. Setelah keluar, semua kembali ke halaman Masuk. Pemilik tidak punya halaman daftar akun. UMKM dan panitia mendaftar di halaman yang sama lewat pilihan UMKM atau Panitia. Bila belum login, splash membuka tiga layar perkenalan (hanya sekali), lalu halaman Masuk; katalog tetap bisa dilihat tanpa akun lewat Masuk sebagai Tamu di bawah tombol Masuk. Kalau tamu menekan Daftar di sebuah event, setelah masuk ia langsung lanjut ke formulir event itu.

Aplikasi hanya punya mode terang. Di layar lebar, tampilannya tetap selebar HP di tengah.

## Mode Presentasi

Tekan lama logo BoothHub di kiri atas. Di sana kamu bisa berganti akun (kata sandinya tetap diketik). Pemilik juga bisa mengganti hari contoh (sebelum event, hari-H, sesudah event, atau tanggal sebenarnya) dan mengembalikan data contoh. Keduanya berlaku untuk semua perangkat. Mengembalikan data contoh tidak menghapus akun lain dan event yang mereka buat.

## Database Supabase

Aplikasi butuh internet. Data, akun, dan foto ada di proyek Supabase `boothhub`, dan perubahan di satu perangkat langsung muncul di perangkat lain. Kalau internet putus, data terakhir tetap tampil dan aplikasi mencoba lagi sendiri.

- Tabelnya berawalan `bh_`. Tabel lama tidak dipakai versi ini dan tidak dihapus.
- Tiap peran hanya bisa membaca data miliknya. Semua perubahan lewat fungsi `bh_aksi`, yang memeriksa peran dan aturan alur di server.
- Isi SQL-nya ada di `supabase/migrations`. Sudah terpasang, jadi tidak perlu dijalankan lagi.
- Bukti bayar, surat izin, dokumen, dan foto kendala disimpan tertutup. Foto profil dan produk bisa dilihat umum.

Mencoba tanpa internet dengan data contoh di perangkat saja: `flutter run -d chrome --dart-define=LOKAL=true` (kata sandi pemilik di mode ini `pemilik123`).

## Yang perlu diketahui

- Tanggal data contoh ada di Maret 2026, jadi aplikasi memakai hari contoh sampai pemilik memilih tanggal sebenarnya.
- Payment gateway masih simulasi. UMKM mengunggah bukti (atau memilih Pakai bukti contoh), lalu menekan Kirim Bukti Pembayaran. Tidak ada uang yang ditarik.
- Urutan daftar: UMKM daftar, panitia memeriksa dan mengirim tagihan, UMKM membayar dan mengirim bukti, panitia mengecek pembayaran, lalu tiket QR dan panduan terbuka. Kalau bukti tidak sesuai, panitia meminta unggah ulang dan UMKM mendapat waktu bayar baru. Tagihan harus dibuka dalam 24 jam, lalu dibayar dalam 30 menit.
- Setelah event selesai, panitia menerima tagihan fee 40%, mengunggah bukti, lalu pemilik menandai lunas. Setiap event baru ditinjau pemilik sebelum tayang.
- Reset kata sandi lewat email, ganti email, WhatsApp otomatis, dan masuk lewat Google belum aktif. Ganti kata sandi di Profil sudah berfungsi.
- Sketsa denah disimpan sebagai gambar acuan, tidak dibaca otomatis.

## Uji otomatis

    flutter test

`test/alur_test.dart` menjalankan alur tiap peran. `test/tombol_test.dart` menekan setiap tombol di setiap layar.

## Susunan folder

- `lib/features/umkm`, `eo`, `owner`, `auth`: layar tiap peran
- `lib/data`: sambungan Supabase (`awan.dart`), semua aturan (`store.dart`), dan data contoh (`seed.dart`)
- `lib/widgets`, `lib/theme`: komponen, warna, huruf, animasi
- `lib/app/router.dart`: alamat halaman
