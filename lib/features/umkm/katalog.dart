import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/kit.dart';
import '../../widgets/nav.dart';
import '../auth/presentasi.dart';

/// Penyaring event yang dipakai Beranda dan Jelajahi.
class SaringEvent {
  String cari = '', kategori = '', daya = '';
  int bulan = 0, kota = 0, urut = 0;
  static const daftarUrut = ['Paling Cocok', 'Tanggal Terdekat', 'Harga Termurah', 'Rating Tertinggi', 'Slot Terbanyak'];
  static List<String> get bulanAda => ['Semua Tanggal', ...{for (final e in store.katalog) '${bulanPanjang[e.mulai.month - 1]} ${e.mulai.year}'}.toList()..sort((a, b) => bulanPanjang.indexOf(a.split(' ').first) - bulanPanjang.indexOf(b.split(' ').first))];
  static List<String> get kotaAda => ['Semua Lokasi', ...{for (final e in store.katalog) _kota(e)}];
  static String _kota(EventB e) => ['Yogyakarta', 'Semarang', 'Surakarta', 'Solo'].firstWhere(e.m.s('daerah').contains, orElse: () => e.kota);

  /// Total daya alat di Profil Usaha, 0 bila belum diisi.
  static int get wattku => totalWatt(store.akun?.usaha.ls('alat') ?? const []);

  /// (kunci, tulisan) pilihan paket. "Alatku" muncul bila alat sudah diisi.
  static List<(String, String)> get dayaAda => [('', 'Semua Paket'), if (wattku > 0) ('alatku', 'Cocok untuk alatku ($wattku W)'), ('kecil', 'Daya kecil (sampai 100 W)'), ('sedang', 'Daya sedang (101–400 W)'), ('besar', 'Daya besar (di atas 400 W)')];

  bool _cocokDaya(EventB e) => switch (daya) {
        'alatku' => saranPaket(wattku, e.paket) != null,
        'kecil' => e.paket.any((p) => p.watt <= 100),
        'sedang' => e.paket.any((p) => p.watt > 100 && p.watt <= 400),
        'besar' => e.paket.any((p) => p.watt > 400),
        _ => true,
      };

  int get jumlah => (daya.isNotEmpty ? 1 : 0) + (bulan > 0 ? 1 : 0) + (kota > 0 ? 1 : 0) + (urut > 0 ? 1 : 0) + (kategori.isNotEmpty ? 1 : 0);

  List<EventB> hasil() {
    final q = cari.trim().toLowerCase(), b = bulanAda, k = kotaAda;
    final l = [
      for (final e in store.katalog)
        if ((q.isEmpty || '${e.nama} ${e.daerah} ${e.venue} ${e.kategori}'.toLowerCase().contains(q)) &&
            (kategori.isEmpty || e.kategori == kategori) &&
            (bulan == 0 || '${bulanPanjang[e.mulai.month - 1]} ${e.mulai.year}' == b[bulan]) &&
            (kota == 0 || _kota(e) == k[kota]) &&
            _cocokDaya(e))
          e,
    ];
    switch (urut) {
      case 1:
        l.sort((a, b) => a.mulai.compareTo(b.mulai));
      case 2:
        l.sort((a, b) => a.hargaMulai - b.hargaMulai);
      case 3:
        l.sort((a, b) => b.rating.compareTo(a.rating));
      case 4:
        l.sort((a, b) => store.sisa(b) - store.sisa(a));
    }
    return l;
  }

  void kosongkan() {
    cari = kategori = daya = '';
    bulan = kota = urut = 0;
  }
}

Future<void> bukaSaring(BuildContext context, SaringEvent s, VoidCallback ubah) {
  var b = s.bulan, k = s.kota, u = s.urut;
  final kat = ['', ...ikonKategori.keys];
  var g = kat.indexOf(s.kategori);
  final daya = SaringEvent.dayaAda;
  var w = daya.indexWhere((x) => x.$1 == s.daya).clamp(0, daya.length - 1);
  return bukaLembar<void>(context, judul: 'Filter & Urutkan Event', ikon: Symbols.tune, isi: (c, set) => [
        kolom('Tanggal Event', DesignSelect(options: SaringEvent.bulanAda, value: b, fill: AppColors.surfaceContainerLow, onChanged: (v) => set(() => b = v))),
        kolom('Lokasi', DesignSelect(options: SaringEvent.kotaAda, value: k, fill: AppColors.surfaceContainerLow, onChanged: (v) => set(() => k = v))),
        kolom('Kategori Event', DesignSelect(options: ['Semua Kategori', ...kat.skip(1)], value: g, fill: AppColors.surfaceContainerLow, onChanged: (v) => set(() => g = v))),
        kolom('Rekomendasi Paket', DesignSelect(options: [for (final x in daya) x.$2], value: w, fill: AppColors.surfaceContainerLow, onChanged: (v) => set(() => w = v))),
        kolom('Urutkan', DesignSelect(options: SaringEvent.daftarUrut, value: u, fill: AppColors.surfaceContainerLow, onChanged: (v) => set(() => u = v))),
        const Hairline(),
        row([
          Expanded(child: PillButton(label: 'Reset', expand: true, minHeight: 44, variant: PillVariant.tonal, onTap: () {
            s.kosongkan();
            ubah();
            Navigator.pop(c);
          })),
          Expanded(child: PillButton(label: 'Terapkan', expand: true, minHeight: 44, onTap: () {
            s
              ..bulan = b
              ..kota = k
              ..urut = u
              ..daya = daya[w].$1
              ..kategori = kat[g];
            ubah();
            Navigator.pop(c);
          })),
        ], g: 12),
      ], gap: 12);
}

Widget _tombolSaring(BuildContext context, SaringEvent s, VoidCallback ubah) => Stack(clipBehavior: Clip.none, children: [
      IkonBulat(Symbols.tune, bg: AppColors.primaryContainer, fg: AppColors.primary, label: 'Filter', onTap: () => bukaSaring(context, s, ubah)),
      if (s.jumlah > 0) Positioned(top: -2, right: -2, child: IgnorePointer(child: Box(width: 20, height: 20, radius: 99, color: AppColors.primary, alignment: Alignment.center, child: teks('${s.jumlah}', AppText.px(11, weight: FontWeight.w600), c: AppColors.onPrimary)))),
    ]);

/// Event paling cocok: sesuai kategori usaha, masih ada booth, rating tinggi.
List<(EventB, int)> rekomendasi() {
  final u = store.peran == Peran.umkm ? store.akun!.usaha.s('kategori').toLowerCase() : 'kuliner';
  final cocok = u.contains('minuman') ? ['Minuman', 'Kuliner'] : (u.contains('fesyen') ? ['Fesyen', 'Kriya'] : ['Kuliner', 'Minuman']);
  int nilai(EventB e) => (e.kategori == cocok[0] ? 60 : (e.kategori == cocok[1] ? 48 : 34)) + (e.rating * 6).round() + (e.daerah.contains('Solo') || e.daerah.contains('Surakarta') ? 7 : 0);
  final l = [for (final e in store.katalog) if (store.bisaDaftar(e)) (e, nilai(e).clamp(0, 99))]..sort((a, b) => b.$2 - a.$2);
  return l.take(3).toList();
}

class Katalog extends StatefulWidget {
  const Katalog({super.key});
  @override
  State<Katalog> createState() => _KatalogState();
}

class _KatalogState extends State<Katalog> {
  final _s = SaringEvent();
  final _c = TextEditingController();
  int _rek = 0;
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _analisis() {
    final r = rekomendasi();
    final usaha = store.peran == Peran.umkm && store.akun!.usaha.s('kategori').isNotEmpty ? store.akun!.usaha.s('kategori') : 'Kuliner & Minuman';
    bukaLembar<void>(context, judul: 'Analisis & Rekomendasi Anda', ikon: Symbols.analytics, isi: (c, _) => [
          Box(
            radius: Rad.xl,
            color: AppColors.primaryContainer.withValues(alpha: .5),
            border: AppColors.primary.withValues(alpha: .2),
            padding: const EdgeInsets.all(12),
            child: col([
              row([const Chipi('Musim Ramai April', icon: Symbols.star, bg: AppColors.accentYellowContainer, fg: AppColors.onAccentYellowContainer), if (r.isNotEmpty) teks('Skor Cocok ${r.first.$2}%', AppText.labelSm, c: AppColors.primary)], jb: true),
              teksTebal('Berdasarkan profil usaha *$usaha* Anda, akhir pekan awal April diprediksi lebih ramai di area Solo & Surakarta.', AppText.bodyMd),
              row([
                for (final (a, b, w) in [('Estimasi Pengunjung', '4.800+ / hari', AppColors.onSurface), ('Kategori Tertinggi', 'Kuliner & Kriya', AppColors.primary)])
                  Expanded(child: Box(radius: Rad.lg, color: AppColors.surfaceContainerLowest, border: AppColors.outlineVariant, padding: const EdgeInsets.all(10), child: col([teks(a, AppText.labelSm, c: redup), teks(b, AppText.titleMd, c: w)], g: 0, min: true))),
              ]),
            ], min: true),
          ),
          teks('Event Paling Cocok untuk Anda (${r.length})', AppText.titleMd),
          for (var i = 0; i < r.length; i++)
            Box(
              radius: Rad.xl,
              border: AppColors.outlineVariant,
              color: AppColors.surfaceContainerLow,
              padding: const EdgeInsets.all(12),
              child: row([
                Expanded(child: col([teks('${tglTeks(r[i].$1.mulai).substring(0, 6)} • Cocok ${r[i].$2}%', AppText.labelSm, c: AppColors.primary), teks(r[i].$1.nama, AppText.titleMd, max: 1), teks('${r[i].$1.kota} • ${store.sisa(r[i].$1)} booth • ${rp(r[i].$1.hargaMulai)}', AppText.bodyMd, c: redup, max: 1)], g: 2, min: true)),
                PillButton(label: 'Detail', minHeight: 44, variant: i == 0 ? PillVariant.primary : PillVariant.tonal, onTap: () {
                  Navigator.pop(c);
                  context.push('/event/${r[i].$1.id}');
                }),
              ], g: 12),
            ),
        ], gap: 14);
  }

  @override
  Widget build(BuildContext context) {
    final rek = rekomendasi();
    if (_rek >= rek.length) _rek = 0;
    final semua = _s.hasil();
    final polos = _s.jumlah == 0 && _s.cari.isEmpty;
    final daftar = polos && rek.isNotEmpty ? [for (final e in semua) if (e.id != rek.first.$1.id) e] : semua;
    void u() => setState(() {});
    return MobilePage(
      safeTop: false,
      fillHeight: false,
      floating: const NavUmkm(0),
      child: col([
        // Foto hanya setinggi kepala, dan lembar putih menutupnya sampai 1 px di
        // luar tepi, jadi tidak ada garis foto yang bocor di kiri-kanan.
        Stack(children: [
          const Positioned.fill(child: AppImage(Img.ramadan)),
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.brandMist.withValues(alpha: .95), AppColors.brandMist.withValues(alpha: .8), Colors.black.withValues(alpha: .4)])))),
          const Positioned(left: -1, right: -1, bottom: -1, height: 25, child: Box(color: AppColors.surface, borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
          col([
                SizedBox(height: MediaQuery.paddingOf(context).top),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: row([
                    Expanded(child: GestureDetector(onLongPress: () => bukaPresentasi(context), child: row([const RoundedImage(Img.logo, width: 40, height: 40, radius: 20), teks('BoothHub', AppText.headlineMd)]))),
                    lonceng(context),
                    if (store.akun == null)
                PillButton(label: 'Masuk', minHeight: 40, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8), textStyle: AppText.labelLg, onTap: () => context.push('/masuk'))
              else
                Tap(onTap: () => context.go('/profil'), child: Box(radius: 99, border: AppColors.surfaceContainerLowest, borderWidth: 2, shadow: AppShadows.sm, child: avatar(store.akun, size: 36))),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: col([
                    col([teks('Temukan bazar yang pas.', AppText.display), teks('Pilih event, cek paket booth, dan daftar lebih cepat.', AppText.bodyMd)], g: 4, min: true),
                    Box(
                      radius: 99,
                      color: AppColors.surfaceContainerLowest,
                      border: AppColors.outlineVariant,
                      shadow: AppShadows.md,
                      padding: const EdgeInsets.fromLTRB(14, 5, 6, 5),
                      child: row([
                        const Ic(Symbols.search, size: 20, color: redup),
                        Expanded(child: TextField(controller: _c, onChanged: (v) => setState(() => _s.cari = v), style: AppText.bodyMd, decoration: InputDecoration(isDense: true, border: InputBorder.none, hintText: 'Cari bazar, lokasi...', hintStyle: AppText.bodyMd.c(redup)))),
                        _tombolSaring(context, _s, u),
                      ]),
                    ),
                  ], g: 16, min: true),
                ),
                const SizedBox(height: 24),
          ], g: 0, min: true),
        ]),
          Box(
            color: AppColors.surface,
            padding: const EdgeInsets.only(top: 0, bottom: 112),
            child: col([
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: col([
                  _judul('Kategori Event', () => context.go('/jelajahi')),
                  row([
                    for (final (n, i, k) in const [('Semua', Symbols.apps, ''), ('Kuliner', Symbols.restaurant, 'Kuliner'), ('Fesyen', Symbols.checkroom, 'Fesyen'), ('Kriya', Symbols.storefront, 'Kriya'), ('Acara', Symbols.groups, 'Acara')])
                      Expanded(
                        child: Tap(
                          onTap: () => setState(() => _s.kategori = k),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: col([
                              AnimatedContainer(duration: const Duration(milliseconds: 240), width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: _s.kategori == k ? AppColors.primary : AppColors.primaryContainer), child: Ic(i, size: 20, color: _s.kategori == k ? AppColors.onPrimary : AppColors.primary)),
                              teks(n, AppText.labelSm, c: _s.kategori == k ? AppColors.primary : AppColors.onSurface),
                            ], g: 6, center: true, min: true),
                          ),
                        ),
                      ),
                  ], g: 4),
                ], min: true),
              ),
              Buka(
                polos && rek.isNotEmpty,
                rek.isEmpty
                    ? const SizedBox()
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: col([
                          GestureDetector(
                            onHorizontalDragEnd: (d) => setState(() => _rek = (_rek + ((d.primaryVelocity ?? 0) < 0 ? 1 : -1)) % rek.length),
                            child: Box(
                              radius: 16,
                              color: AppColors.surfaceContainerLowest,
                              border: AppColors.outlineVariant,
                              shadow: AppShadows.sm,
                              clip: true,
                              child: col([
                                Tap(
                                  onTap: _analisis,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    child: row([Expanded(child: row([Flexible(child: teks('Rekomendasi untuk Anda', AppText.titleSm, max: 1)), const Chipi('Populer', icon: Symbols.star, iconSize: 13, px: 8, bg: AppColors.accentYellowContainer, fg: AppColors.onAccentYellowContainer)], g: 6)), const IkonBulat(Symbols.chevron_right, bg: AppColors.primaryContainer, fg: AppColors.primary)], g: 6),
                                  ),
                                ),
                                ganti(_rek, _isiKartu(context, rek[_rek].$1, besar: true)),
                              ], g: 0, min: true),
                            ),
                          ),
                          row([
                            for (var i = 0; i < rek.length; i++)
                              Tap(onTap: () => setState(() => _rek = i), child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: AnimatedContainer(duration: const Duration(milliseconds: 260), width: i == _rek ? 20 : 8, height: 8, decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), color: i == _rek ? AppColors.primary : AppColors.outlineVariant)))),
                          ], tengah: true),
                        ], min: true),
                      ),
              ),
              col([
                Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _judul(polos ? 'Semua Event' : 'Hasil Pencarian', () => context.go('/jelajahi'), jumlah: '${daftar.length} event')),
                if (daftar.isEmpty)
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Kosong(Symbols.location_off, 'Belum ada event yang cocok', 'Coba ubah kata kunci atau lihat semua lokasi.', tombol: 'Lihat Semua Lokasi', onTap: () => setState(() {
                    _s.kosongkan();
                    _c.clear();
                  })))
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
                      for (final e in daftar) SizedBox(width: 320, child: Box(radius: 24, color: AppColors.surfaceContainerLowest, border: AppColors.outlineVariant, shadow: AppShadows.sm, clip: true, child: _isiKartu(context, e))),
                    ]),
                  ),
              ], min: true),
            ], g: 24, min: true),
          ),
      ], g: 0, min: true),
    );
  }

  Widget _judul(String t, VoidCallback f, {String? jumlah}) => row([
        teks(t, AppText.titleMd),
        if (jumlah != null) teks(jumlah, AppText.labelSm, c: redup),
        const Spacer(),
        Tap(onTap: f, child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: teks('Lihat Semua →', AppText.labelSm, c: AppColors.primary))),
      ]);
}

Widget _isiKartu(BuildContext context, EventB e, {bool besar = false}) {
  final buka = store.bisaDaftar(e);
  final px = besar ? 16.0 : 8.0, py = besar ? 9.0 : 2.0;
  return Tap(
    onTap: () => context.push('/event/${e.id}'),
    child: col([
      SizedBox(
        height: 176,
        child: Stack(fit: StackFit.expand, children: [
          AppImage(e.gambar),
          Positioned(top: 12, left: 12, child: Box(radius: 99, color: AppColors.surfaceContainerLowest.withValues(alpha: .95), shadow: AppShadows.sm, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12), child: row([const Ic(Symbols.calendar_today, size: 16, color: AppColors.primary), teks(besar ? tglTeks(e.mulai).substring(0, 6) : e.tanggalPendek, AppText.labelSm)], g: 6, min: true))),
          if (!buka) Positioned(top: 12, right: 12, child: Box(radius: 99, color: AppColors.errorContainer, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12), child: row([const Box(width: 8, height: 8, radius: 9, color: AppColors.error), teks('Ditutup', AppText.labelSm, c: AppColors.onErrorContainer)], g: 6, min: true))),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: col([
          teks(e.nama, AppText.titleMd.leadingSnug, max: 2),
          row([const Ic(Symbols.location_on, size: 16, color: AppColors.primary), Expanded(child: teks(e.daerah, AppText.bodyMd, c: redup, max: 1))], g: 4),
          Wrap(spacing: besar ? 6 : 4, runSpacing: 4, children: [
            Chipi(e.kategori, icon: ikonKategori[e.kategori] ?? Symbols.storefront, fg: AppColors.primary, px: px, py: py),
            Chipi(e.rating == 0 ? 'Baru' : e.rating.toStringAsFixed(1), icon: Symbols.star, bg: AppColors.surfaceContainerLow, fg: AppColors.onSurface, border: AppColors.outlineVariant, px: px, py: py),
            Chipi(!buka ? 'Penuh' : (besar ? '${store.terisi(e)}/${store.jumlahBooth(e)} booth' : 'Sisa ${store.sisa(e)} dari ${store.jumlahBooth(e)} booth'), icon: Symbols.groups, bg: AppColors.surfaceContainerLow, fg: redup, border: AppColors.outlineVariant, px: px, py: py),
          ]),
          Box(
            customBorder: const Border(top: BorderSide(color: AppColors.outlineVariant)),
            padding: const EdgeInsets.only(top: 8),
            child: row([
              Expanded(child: col([teks('Harga sewa', AppText.labelSm, c: redup), teks('Mulai ${rp(e.hargaMulai)}', AppText.titleMd, max: 1)], g: 0, min: true)),
              PillButton(label: buka ? 'Lihat Detail' : 'Info Event', trailing: Symbols.arrow_forward, iconSize: 18, gap: 6, minHeight: 44, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10), variant: buka ? PillVariant.primary : PillVariant.tonal, onTap: () => context.push('/event/${e.id}')),
            ]),
          ),
        ], min: true),
      ),
    ], g: 0, min: true),
  );
}

class Jelajahi extends StatefulWidget {
  const Jelajahi({super.key});
  @override
  State<Jelajahi> createState() => _JelajahiState();
}

class _JelajahiState extends State<Jelajahi> {
  final _s = SaringEvent();
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = _s.hasil();
    final kat = ['Semua', ...ikonKategori.keys];
    return MobilePage(
      fillHeight: false,
      floating: const NavUmkm(1),
      outerBackground: AppColors.surface,
      topBar: Box(
        color: AppColors.surfaceContainerLowest,
        customBorder: const Border(bottom: BorderSide(color: AppColors.outlineVariant)),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: col([
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: row([
              IkonBulat(Symbols.arrow_back, bg: AppColors.primaryContainer, fg: AppColors.primary, label: 'Kembali', onTap: () => context.go('/beranda')),
              Expanded(child: teks('Jelajahi Event', AppText.headlineMd)),
              _tombolSaring(context, _s, () => setState(() {})),
            ], g: 12),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Box(
              radius: 99,
              color: AppColors.surfaceContainerLow,
              border: AppColors.outlineVariant,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 1),
              child: row([const Ic(Symbols.search, size: 20, color: redup), Expanded(child: TextField(controller: _c, onChanged: (v) => setState(() => _s.cari = v), style: AppText.bodyMd, decoration: InputDecoration(isDense: true, border: InputBorder.none, hintText: 'Cari event...', hintStyle: AppText.bodyMd.c(redup), contentPadding: const EdgeInsets.symmetric(vertical: 9))))]),
            ),
          ),
          barisSaring(kat, _s.kategori.isEmpty ? 0 : kat.indexOf(_s.kategori), (i) => setState(() => _s.kategori = i == 0 ? '' : kat[i])),
        ], min: true),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        child: l.isEmpty
            ? Kosong(Symbols.search_off, 'Event tidak ditemukan', 'Coba kata kunci atau kategori lain.', tombol: 'Lihat Semua Event', onTap: () => setState(() {
                  _s.kosongkan();
                  _c.clear();
                }))
            : col([for (var i = 0; i < l.length; i++) Reveal.stagger(i, key: ValueKey('${_s.kategori}${l[i].id}'), child: _baris(context, l[i]))], g: 10, min: true),
      ),
    );
  }

  Widget _baris(BuildContext context, EventB e) {
    final buka = store.bisaDaftar(e);
    final lencana = buka ? (e.lencana == 'Penuh' ? 'Booth Tersedia' : e.lencana) : 'Penuh';
    final (bg, fg) = switch (lencana) {
      'Populer' => (AppColors.successContainer, AppColors.onSuccessContainer),
      'Event Musiman' => (AppColors.warningContainer, AppColors.onWarningContainer),
      'Penuh' => (AppColors.errorContainer, AppColors.onErrorContainer),
      _ => (AppColors.primaryContainer, AppColors.primary),
    };
    return Tap(
      onTap: () => context.push('/event/${e.id}'),
      child: Box(
        radius: 16,
        color: AppColors.surfaceContainerLowest,
        border: AppColors.outlineVariant,
        shadow: AppShadows.sm,
        padding: const EdgeInsets.all(10),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
            SizedBox(width: 80, child: RoundedImage(e.gambar, radius: 24, width: 80)),
            Expanded(
              child: col([
                row([
                  Expanded(
                    child: row([
                      Ic(ikonKategori[e.kategori] ?? Symbols.storefront, size: 13, color: AppColors.primary),
                      Flexible(child: teks(e.kategori, AppText.labelSm, c: AppColors.primary, max: 1)),
                      teks('•', AppText.labelSm, c: AppColors.outline),
                      const Ic(Symbols.star, size: 13, color: AppColors.accentYellow, fill: true),
                      teks(e.rating.toStringAsFixed(1), AppText.labelSm),
                    ], g: 3),
                  ),
                  Box(radius: 99, color: bg, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), child: teks(lencana, AppText.px(11, lineHeight: 15, weight: FontWeight.w500), c: fg)),
                ], g: 3),
                teks(e.nama, AppText.titleMd.medium.leadingSnug, max: 2),
                row([const Ic(Symbols.location_on, size: 13, color: AppColors.primary), Expanded(child: teks('${e.daerah.replaceAll(', Jawa Tengah', '')} • ${e.tanggal}', AppText.labelSm, c: redup, max: 1))], g: 4),
                row([
                  Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: teks('Mulai ${rp(e.hargaMulai)}', AppText.labelLg.bold))),
                  PillButton(label: buka ? 'Lihat Detail' : 'Info Event', trailing: Symbols.arrow_forward, iconSize: 14, gap: 4, minHeight: 36, textStyle: AppText.labelSm, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), variant: buka ? PillVariant.primary : PillVariant.tonal, onTap: () => context.push('/event/${e.id}')),
                ]),
              ], g: 4, min: true),
            ),
          ]),
        ),
      ),
    );
  }
}
