import 'package:flutter/material.dart';

import '../util/dokumen.dart';
import 'kit.dart';

/// Isi Syarat & Ketentuan. Bagian pembayaran mengikuti aturan terbaru
/// (30 menit, tiket terbit setelah pembayaran dicek panitia, refund hanya bila panitia membatalkan).
const isiSk = <(String, List<String>)>[
  ('Definisi', ['BoothHub adalah aplikasi pendaftaran booth UMKM pada suatu acara.', 'Penyelenggara adalah panitia atau Event Organizer (EO) yang mengelola acara.', 'Peserta adalah UMKM yang mendaftar dan menyewa booth melalui BoothHub.']),
  ('Pendaftaran dan Pembayaran', ['Peserta mendaftar melalui BoothHub dengan data yang benar dan lengkap.', 'Penyelenggara memeriksa setiap pendaftaran. Jika sesuai, tagihan dikirim ke Peserta.', 'Pembayaran dilakukan paling lambat 30 menit sejak tagihan dibuka. Lewat dari batas itu, pendaftaran dianggap batal.', 'Peserta membayar lewat QRIS di tagihan, lalu mengunggah bukti pembayaran.', 'Penyelenggara memeriksa bukti pembayaran. Tiket dan panduan acara terbit setelah pembayaran dikonfirmasi.', 'Lokasi booth ditentukan berdasarkan siapa yang lebih dulu mendaftar dan membayar, sesuai ketersediaan.']),
  ('Pembatalan', ['Pembatalan sebelum pembayaran membuat slot booth dilepas kembali.', 'Setelah pembayaran, biaya booth hangus dan tidak dapat dikembalikan jika Peserta membatalkan.', 'Jika Penyelenggara membatalkan acara, biaya booth dikembalikan 100%.', 'Biaya booth tidak dikembalikan jika kegiatan terkendala hujan atau kondisi lain pada hari acara.']),
  ('Produk yang Dijual', ['Peserta makanan diharapkan hanya menjual makanan yang sesuai dengan tema atau ketentuan acara.', 'Barang berhak cipta (misalnya komik dan animasi) hanya boleh dijual dengan izin resmi. Sertakan foto produk saat mendaftar.', 'Dilarang membawa atau menjual minuman beralkohol, rokok, dan alat kontrasepsi. Pelanggaran dapat dikenai sanksi oleh pihak berwajib.']),
  ('Fasilitas dan Listrik', ['Fasilitas booth sesuai isi paket yang dipilih. Kebutuhan lain disiapkan sendiri oleh Peserta.', 'Tambahan meja, kursi, dan listrik hanya dilayani jika dipesan saat mendaftar, dengan biaya tambahan.', 'Peserta dilarang menarik listrik sendiri dari panel utama.']),
  ('Keselamatan dan Kebersihan', ['Booth didirikan di area yang telah ditetapkan demi jalur aman.', 'Booth yang menggunakan api wajib membawa alat pemadam api. Disarankan memakai tabung gas besar agar tidak diganti saat acara.', 'Peserta menyiapkan sendiri air untuk memasak dan membuang air kotor tanpa mengotori lokasi.', 'Peserta bertanggung jawab atas kebersihan bahan makanan.', 'Sampah wajib dibersihkan sesuai aturan Penyelenggara. Pelanggar dapat ditolak pada pendaftaran acara berikutnya.']),
  ('Ketertiban Selama Acara', ['Volume musik di booth tidak boleh mengganggu booth lain.', 'Musik di booth wajib dimatikan saat ada pertunjukan musik di panggung.', 'Loading dan pembongkaran dilarang saat acara berlangsung.', 'Tambahan ID Card diperoleh dengan membeli tiket masuk. Working Pass dipinjamkan untuk loading saat persiapan.']),
  ('Tanggung Jawab', ['Penyelenggara tidak bertanggung jawab atas pencurian atau kerusakan barang milik Peserta, maupun perselisihan dengan peserta lain atau pengunjung.', 'Jika loading dilakukan sebelum hari acara, pengawasan barang menjadi tanggung jawab Peserta.', 'Kerusakan atau kehilangan properti milik Penyelenggara dapat dibebankan kepada Peserta sesuai tingkat kerusakan.']),
  ('Data dan Informasi', ['Data Peserta digunakan untuk memproses pendaftaran, pembayaran, dan penyelenggaraan acara.', 'Informasi rinci acara disampaikan melalui BoothHub. Peserta wajib memeriksanya secara berkala.']),
];

Future<void> bukaSk(BuildContext context) => bukaDialog<void>(context, padding: EdgeInsets.zero, gap: 0, isi: (c, _) => [
      Box(
        color: AppColors.brandMist,
        customBorder: const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: row([
          const Ic(Symbols.description, size: 20, color: AppColors.primary),
          Expanded(child: col([teks('Syarat & Ketentuan Kepesertaan Booth', AppText.titleMd, max: 1), teks('Syarat_dan_Ketentuan_BoothHub.pdf', AppText.labelSm, c: redup, max: 1)], g: 0, min: true)),
          IkonBulat(Symbols.close, bg: AppColors.surfaceContainerLowest, border: AppColors.outlineVariant, icon2: 18, label: 'Tutup', onTap: () => Navigator.pop(c)),
        ]),
      ),
      SizedBox(
        height: (MediaQuery.sizeOf(c).height * .62).clamp(260, 560),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Box(radius: Rad.md, color: AppColors.primaryContainer.withValues(alpha: .5), border: AppColors.outlineVariant, padding: const EdgeInsets.all(12), child: teksTebal('*BoothHub — Syarat dan Ketentuan Kepesertaan Booth.* Ketentuan resmi bagi Penyelenggara (EO) dan Peserta UMKM di platform BoothHub.', AppText.labelSm.c(AppColors.onPrimaryContainer))),
          for (final (j, l) in isiSk) ...[
            const SizedBox(height: 16),
            teks(j, AppText.labelLg, c: AppColors.primary),
            for (var i = 0; i < l.length; i++) Padding(padding: const EdgeInsets.only(top: 6), child: row([SizedBox(width: 20, child: teks('${i + 1}.', AppText.bodyMd)), Expanded(child: teks(l[i], AppText.bodyMd))], top: true, g: 0)),
          ],
        ]),
      ),
      Box(
        color: AppColors.surfaceContainerLow,
        customBorder: const Border(top: BorderSide(color: AppColors.outlineVariant)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: row([
          PillButton(label: 'Unduh PDF', leading: Symbols.download, iconSize: 18, minHeight: 44, variant: PillVariant.outline, onTap: () {
            final p = Pdf('Syarat dan Ketentuan Kepesertaan Booth', sub: 'Ketentuan resmi bagi Penyelenggara (EO) dan Peserta UMKM');
            for (final (j, l) in isiSk) {
              p.judulBagian(j);
              for (var i = 0; i < l.length; i++) {
                p.paragraf('${i + 1}. ${l[i]}', inden: 8);
              }
            }
            unduh(context, 'Syarat_dan_Ketentuan_BoothHub.pdf', p.simpan(), mimePdf);
          }),
          Expanded(child: PillButton(label: 'Tutup Dokumen', expand: true, minHeight: 44, onTap: () => Navigator.pop(c))),
        ]),
      ),
    ]);
