import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../util/contact.dart';
import '../../widgets/kit.dart';
import '../../widgets/nav.dart';
import '../../widgets/sk.dart';

const latarHalaman = BoxDecoration(gradient: AppGradients.page);

class DetailEvent extends StatefulWidget {
  const DetailEvent(this.id, {super.key});
  final String id;
  @override
  State<DetailEvent> createState() => _DetailEventState();
}

class _DetailEventState extends State<DetailEvent> {
  String? _booth;
  bool _setuju = false, _infoUlasan = false;
  String _cari = '';
  int _bintang = 0, _urut = 0;
  final _membantu = <int>{};
  int? _pilihUlasan;

  void _daftar(EventB e) {
    if (store.akun == null) {
      context.push('/masuk?dari=${Uri.encodeComponent('/daftar-event/${e.id}')}');
      return;
    }
    if (store.peran != Peran.umkm) return showInfo(context, 'Masuk dengan akun UMKM untuk mendaftar.');
    final d = store.drafDaftar(e.id);
    if (_booth != null) d['booth'] = _booth;
    final ada = store.daftarSaya.where((x) => x.eventId == e.id && x.aktif).firstOrNull;
    if (ada == null) {
      context.push('/daftar-event/${e.id}');
      return;
    }
    bukaLembar<void>(context, judul: 'Kamu sudah mendaftar di sini', isi: (c, _) => [
          teksTebal('Pendaftaranmu di *Booth ${ada.booth}* masih aktif. Mau lihat statusnya atau menyewa booth lain?', AppText.bodyMd.c(redup)),
          PillButton(label: 'Lihat Status', expand: true, onTap: () {
            Navigator.pop(c);
            context.push('/status/${ada.id}');
          }),
          PillButton(label: 'Daftar Booth Lain', expand: true, variant: PillVariant.tonal, onTap: () {
            Navigator.pop(c);
            context.push('/daftar-event/${e.id}');
          }),
        ]);
  }

  void _ketuk(EventB e, Booth b, StatusBooth s) {
    if (s != StatusBooth.kosong) return showInfo(context, 'Booth ${b.kode} ${s == StatusBooth.ditahan ? 'sedang ditahan UMKM lain' : 'sudah terisi'}.');
    setState(() => _booth = _booth == b.kode ? null : b.kode);
  }

  @override
  Widget build(BuildContext context) {
    final e = store.event(widget.id);
    if (e == null) {
      return MobilePage(decoration: latarHalaman, topBar: Kepala('Detail Event', kembali: () => balik(context, '/beranda')), child: const Padding(padding: EdgeInsets.all(16), child: Align(alignment: Alignment.topCenter, child: Kosong(Symbols.event_busy, 'Event tidak ditemukan', 'Event ini mungkin sudah dihapus panitia.'))));
    }
    final buka = store.bisaDaftar(e), zonaDipilih = e.booth.where((b) => b.kode == _booth).firstOrNull;
    return MobilePage(
      fillHeight: false,
      decoration: latarHalaman,
      topBar: Kepala('Detail Event', kembali: () => balik(context, '/beranda'), aksi: row([
            IkonBulat(store.tersimpan(e.id) ? Symbols.bookmark_added : Symbols.bookmark, bg: store.tersimpan(e.id) ? AppColors.primaryContainer : AppColors.surfaceContainerLowest, fg: store.tersimpan(e.id) ? AppColors.primary : AppColors.onSurface, border: AppColors.outlineVariant, label: 'Simpan event', onTap: () {
              store.simpanEvent(e.id);
              showInfo(context, store.tersimpan(e.id) ? 'Event disimpan.' : 'Event dihapus dari simpanan.');
            }),
            lonceng(context),
          ], min: true)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: col(
          staggered([
            Box(
              radius: 16,
              color: AppColors.surfaceContainerLowest,
              border: AppColors.outlineVariant,
              clip: true,
              child: col([
                SizedBox(
                  height: 176,
                  child: Stack(fit: StackFit.expand, children: [
                    Tap(onTap: () => lihatGambar(context, e.gambar, judul: e.nama), child: AppImage(e.gambar)),
                    Positioned(top: 12, right: 12, child: Box(radius: 99, color: buka ? AppColors.successContainer : AppColors.errorContainer, shadow: AppShadows.sm, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11), child: teks(buka ? 'Pendaftaran Dibuka' : (e.status == 'batal' ? 'Event Dibatalkan' : (store.faseEvent(e) == 'selesai' ? 'Event Selesai' : 'Pendaftaran Ditutup')), AppText.labelLg, c: buka ? AppColors.onSuccessContainer : AppColors.onErrorContainer))),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: col([
                    teks(e.nama, AppText.display),
                    teks(e.deskripsi, AppText.bodyMd, c: redup),
                    const Hairline(),
                    _baris(Symbols.calendar_today, 'Tanggal', e.tanggalPanjang),
                    _baris(Symbols.schedule, 'Jam Buka', '${e.jam} WIB'),
                    Tap(onTap: () => bukaPeta(context, '${e.venue}, ${e.alamat}'), child: _baris(Symbols.location_on, 'Lokasi Bazar', '${e.venue}, ${e.alamat}', kanan: const IkonBulat(Symbols.map, bg: AppColors.primaryContainer, fg: AppColors.primary))),
                    _baris(Symbols.storefront, 'Sisa Tempat', '${store.sisa(e)} dari ${store.jumlahBooth(e)} booth masih tersedia'),
                  ], min: true),
                ),
              ], g: 0, min: true),
            ),
            _ulasan(e),
            Kartu([
              row([
                const IkonBulat(Symbols.shopping_bag, bg: AppColors.primaryContainer, fg: AppColors.primary),
                Expanded(child: col([teks('Paket Booth & Listrik', AppText.titleMd), teks('Disusun oleh panitia (bisa berbeda tiap event)', AppText.labelSm, c: redup)], g: 0, min: true)),
              ]),
              for (final p in e.paket)
                Kartu([
                  row([
                    Expanded(child: col([teks(p.judul, AppText.titleMd), row([const Ic(Symbols.bolt, size: 14, color: AppColors.primary), teks('${p.watt} W', AppText.bodyMd, c: redup)], g: 4)], g: 4, min: true)),
                    Box(radius: 99, color: AppColors.primaryContainer, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), child: teks(rp(p.harga), AppText.titleMd.bold, c: AppColors.primary)),
                  ], g: 10),
                  Lipat(child: isiPaket(p)),
                ], padding: const EdgeInsets.all(14), gap: 10),
            ]),
            Kartu([
              row([teks('Denah Lokasi Booth', AppText.titleMd), const Chipi('Per Zona')], jb: true),
              Denah(e, dipilih: _booth, onTap: (b, s) => _ketuk(e, b, s)),
              Box(
                radius: 16,
                color: AppColors.primaryContainer.withValues(alpha: .6),
                border: AppColors.primary.withValues(alpha: .3),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: row([
                  Expanded(child: col([teks('Booth dipilih', AppText.labelSm, c: redup), teks(zonaDipilih == null ? 'Ketuk booth hijau untuk memilih' : 'Booth ${zonaDipilih.kode} • ${zonaDipilih.zona}', AppText.labelLg, c: AppColors.primary, max: 1)], g: 0, min: true)),
                  const Ic(Symbols.storefront, size: 20, color: AppColors.primary),
                ]),
              ),
            ]),
            Kartu([
              row([const Ic(Symbols.verified_user, size: 22, color: AppColors.primary), Text.rich(TextSpan(style: AppText.titleMd, children: [const TextSpan(text: 'Aturan Penting (S&K)'), TextSpan(text: ' *', style: AppText.titleMd.c(AppColors.error))]))], g: 12),
              Wrap(children: [
                teks('Lihat aturan lengkap peserta di tautan berikut: ', AppText.bodyMd, c: redup),
                Tap(onTap: () => bukaSk(context), child: Text('Ketentuan Kepesertaan', style: AppText.labelLg.c(AppColors.primary).copyWith(decoration: TextDecoration.underline, decorationColor: AppColors.primary, height: 1.7))),
              ]),
              const Hairline(),
              Tap(
                onTap: () => setState(() => _setuju = !_setuju),
                child: row([Padding(padding: const EdgeInsets.only(top: 2), child: DesignCheck(_setuju)), Expanded(child: teks('Dengan ini saya menyetujui semua syarat dan ketentuan kepesertaan yang berlaku untuk seluruh event di BoothHub', AppText.bodyMd))], top: true, g: 10),
              ),
            ]),
            Kartu([
              row([const Ic(Symbols.headset_mic, size: 22, color: AppColors.primary), teks('Kontak Panitia', AppText.titleMd)], g: 12),
              const Hairline(),
              row([
                Expanded(child: col([teks(e.pic, AppText.labelLg), teks(hpRapi(e.wa), AppText.bodyMd, c: redup)], g: 2, min: true)),
                PillButton(label: 'Chat WhatsApp', minHeight: 44, variant: PillVariant.successTonal, onTap: () => openWhatsApp(context, e.wa, text: 'Halo, saya mau tanya tentang ${e.nama}.')),
              ]),
            ]),
            col([
              if (buka) ...[
                PillButton(label: 'Daftar Event Ini', expand: true, variant: _setuju ? PillVariant.primary : PillVariant.neutral, onTap: () => _setuju ? _daftar(e) : showInfo(context, 'Centang dulu persetujuan S&K di atas.')),
                Buka(!_setuju, teks('Baca Ketentuan Kepesertaan dan centang persetujuan di atas untuk mendaftar.', AppText.labelSm, c: redup, a: TextAlign.center)),
              ] else
                PillButton(label: 'Lihat Event Lain', expand: true, variant: PillVariant.tonal, onTap: () => context.go('/jelajahi')),
            ], min: true),
          ]),
          g: 20,
          min: true,
        ),
      ),
    );
  }

  Widget _baris(IconData i, String j, String t, {Widget? kanan}) => row([
        Padding(padding: const EdgeInsets.only(top: 2), child: Ic(i, size: 18, color: AppColors.primary)),
        Expanded(child: col([teks(j, AppText.labelLg), teks(t, AppText.bodyMd, c: redup)], g: 0, min: true)),
        ?kanan,
      ], top: true, g: 10);

  Widget _ulasan(EventB e) {
    final asli = store.ulasanEvent(e.id);
    final contoh = [for (final u in store.tabel('ulasan')) if (u.s('eventId').isEmpty) u];
    final semua = e.rating == 0 ? asli : [...asli.where((u) => u.b('baru')), ...contoh, ...asli.where((u) => !u.b('baru'))];
    if (semua.isEmpty) return const SizedBox();
    final l = [
      for (var i = 0; i < semua.length; i++)
        if ((_bintang == 0 || semua[i].i('nilai') == 6 - _bintang) && '${semua[i].s('nama')} ${semua[i].s('isi')}'.toLowerCase().contains(_cari.toLowerCase())) (i, semua[i]),
    ];
    if (_urut == 2) l.sort((a, b) => b.$2.i('nilai') - a.$2.i('nilai'));
    final hitung = [for (var b = 5; b >= 1; b--) semua.where((u) => u.i('nilai') == b).length];
    final rata = e.rating == 0 ? semua.fold(0, (a, u) => a + u.i('nilai')) / semua.length : e.rating;
    return Kartu([
      row([teks('Ringkasan ulasan', AppText.titleMd), IkonBulat(Symbols.help, bg: Colors.transparent, fg: redup, label: 'Tentang ulasan', onTap: () => setState(() => _infoUlasan = !_infoUlasan))], jb: true),
      Buka(_infoUlasan, Box(radius: 12, color: AppColors.surfaceContainerLow, border: AppColors.outlineVariant, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: teks('Ulasan berasal dari pedagang UMKM yang telah menyelesaikan transaksi dan check-in di event sebelumnya.', AppText.bodyMd, c: redup))),
      row([
        Expanded(flex: 7, child: col([for (var b = 5; b >= 1; b--) row([SizedBox(width: 12, child: teks('$b', AppText.labelSm, c: redup)), Expanded(child: Batang(hitung[5 - b] / semua.length, warna: AppColors.warning, latar: AppColors.surfaceContainerHigh))])], g: 6, min: true)),
        Expanded(flex: 5, child: col([teks(koma(rata), AppText.display), bintang(rata), teks('${semua.length} ulasan', AppText.bodyMd, c: redup)], g: 4, center: true, min: true)),
      ], g: 16),
      const Hairline(),
      Isian(hint: 'Telusuri ulasan', radius: 24, awalan: const Ic(Symbols.search, size: 18, color: redup), onChanged: (v) => setState(() => _cari = v)),
      row([
        Expanded(child: DesignSelect(options: const ['Semua ulasan', 'Bintang 5', 'Bintang 4', 'Bintang 3'], value: _bintang, minHeight: 42, radius: 24, style: AppText.labelSm, onChanged: (v) => setState(() => _bintang = v))),
        Expanded(child: DesignSelect(options: const ['Paling relevan', 'Terbaru', 'Rating tertinggi'], value: _urut, minHeight: 42, radius: 24, style: AppText.labelSm, onChanged: (v) => setState(() => _urut = v))),
      ]),
      if (l.isEmpty) teks('Belum ada ulasan yang cocok.', AppText.bodyMd, c: redup, a: TextAlign.center),
      for (final (i, u) in l.take(_cari.isEmpty && _bintang == 0 ? 3 : 9)) ...[
        if (i != l.first.$1) const Hairline(),
        col([
          row([
            inisial(u.s('nama'), bg: i.isEven ? AppColors.primaryContainer : AppColors.successContainer, fg: i.isEven ? AppColors.onPrimaryContainer : AppColors.onSuccessContainer),
            Expanded(child: col([teks(u.s('nama'), AppText.labelLg, max: 1), teks('${u.i('jumlah')} ulasan', AppText.labelSm, c: redup)], g: 0, min: true)),
            IkonBulat(Symbols.more_vert, icon2: 18, bg: Colors.transparent, fg: redup, label: 'Pilihan ulasan', onTap: () => setState(() => _pilihUlasan = _pilihUlasan == i ? null : i)),
          ], g: 10),
          row([teks('${u.i('nilai')}/5', AppText.labelSm), teks(u.s('lama'), AppText.labelSm, c: redup), if (u.b('baru')) Box(radius: 8, border: AppColors.outlineVariant, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), child: teks('BARU', AppText.labelSm, c: redup))]),
          teks(u.s('isi'), AppText.bodyMd),
          Buka(_pilihUlasan == i, Box(radius: 12, color: AppColors.primaryContainer.withValues(alpha: .6), border: AppColors.outlineVariant, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: row([
                Expanded(child: teks(_membantu.contains(i) ? 'Terima kasih atas masukanmu.' : 'Ulasan ini membantu?', AppText.bodyMd, c: AppColors.onPrimaryContainer)),
                PillButton(label: _membantu.contains(i) ? 'Batal' : 'Membantu', minHeight: 40, textStyle: AppText.labelSm, onTap: () => setState(() => _membantu.contains(i) ? _membantu.remove(i) : _membantu.add(i))),
              ]))),
        ], g: 6, min: true),
      ],
    ]);
  }
}

/// 081329448810 -> +62 813-2944-8810
String hpRapi(String hp) {
  final a = hp.replaceAll(RegExp(r'[^0-9]'), '').replaceFirst(RegExp(r'^(62|0)'), '');
  if (a.length < 8) return hp;
  return '+62 ${a.substring(0, 3)}-${a.substring(3, 7)}-${a.substring(7)}';
}
