-- Pembayaran dicek panitia dulu: UMKM mengirim bukti (tahap tetap 'tagihan', cekBayar = true),
-- panitia mengonfirmasi (bayar_ok, tiket terbit) atau meminta unggah ulang (bayar_ulang).

create or replace function bh.aksi_umkm(a public.bh_akun, p_aksi text, p jsonb) returns jsonb language plpgsql security definer set search_path = '' as $$
declare d public.bh_daftar; e jsonb; v_id text; v jsonb; v_hari date := bh.kini()::date; k public.bh_kendala; v_ganti jsonb;
begin
  if p_aksi = 'kirim_daftar' then
    perform bh.periksa();
    select data into e from public.bh_event where id = p ->> 'eventId' for update;
    if e is null or e ->> 'status' <> 'tayang' or coalesce((e ->> 'selesai')::boolean, false) or coalesce((e ->> 'tutup')::boolean, false) or bh.fase(e) = 'selesai'
      or v_hari < nullif(e ->> 'buka', '')::date or v_hari > nullif(e ->> 'tutupTgl', '')::date then perform bh.gagal('Pendaftaran event ini sudah ditutup.'); end if;
    select x into v from jsonb_array_elements(e -> 'booth') x where x ->> 'k' = p ->> 'booth';
    if v is null or v ->> 's' <> 'kosong' or exists (select 1 from public.bh_daftar where event_id = e ->> 'id' and booth = p ->> 'booth' and tahap in ('menunggu', 'tagihan', 'lunas', 'selesai')) then
      perform bh.gagal('Booth ' || coalesce(p ->> 'booth', '') || ' baru saja diambil. Pilih booth lain.');
    end if;
    v_ganti := jsonb_build_object('booth', v ->> 'k', 'zona', v ->> 'z');
    select x into v from jsonb_array_elements(e -> 'paket') x where x ->> 'nama' = p ->> 'paket';
    if v is null then perform bh.gagal('Paket ini sudah tidak tersedia. Pilih paket lain.'); end if;
    v_id := 'BTH-2026-0' || nextval('bh.nomor');
    insert into public.bh_daftar (id, data) values (v_id, v_ganti || jsonb_build_object('id', v_id, 'eventId', e ->> 'id', 'orgId', e ->> 'orgId', 'akunId', a.id, 'usaha', bh.wajib(p, 'usaha', 120), 'pemilik', a.data ->> 'nama', 'hp', bh.wajib(p, 'hp', 20),
      'jenis', bh.wajib(p, 'jenis', 200), 'produk', bh.wajib(p, 'produk'), 'alat', coalesce(p -> 'alat', '[]'), 'fotoProduk', coalesce(p -> 'foto', '[]'), 'paket', v ->> 'nama', 'watt', v -> 'watt', 'harga', v -> 'harga',
      'foto', coalesce(p -> 'foto' ->> 0, e ->> 'gambar'), 'tahap', 'menunggu', 'waktu', bh.kini_teks(), 'bukti', '', 'waktuBayar', '', 'alasan', '', 'rekening', '', 'hadir', '{}'::jsonb, 'sudahUlas', false, 'perbaikan', false, 'batasBayar', 0, 'batasMulai', 0));
    perform bh.kabari(a.id, 'Pendaftaran', 'Pendaftaran ' || (e ->> 'nama') || ' terkirim', 'Panitia sedang mengecek datamu.', '/status/' || v_id);
    perform bh.kabari(e ->> 'orgId', 'Pendaftaran', (p ->> 'usaha') || ' mendaftar', 'Menunggu seleksi • ' || (p ->> 'jenis'), '/eo/pendaftar/' || v_id, 'Pendaftaran Baru');
    return jsonb_build_object('id', v_id);
  end if;

  if p_aksi = 'beres' then
    update public.bh_kendala set data = data || '{"dikonfirmasi": true}' where id = p ->> 'id' and akun_id = a.id and data ->> 'status' = 'Selesai';
    return '{}';
  end if;

  select * into d from public.bh_daftar where id = p ->> 'id' and akun_id = a.id for update;
  if not found then perform bh.gagal('Pendaftaran tidak ditemukan.'); end if;
  select data into e from public.bh_event where id = d.event_id;
  case p_aksi
    when 'mulai_bayar' then
      if d.tahap <> 'tagihan' or coalesce((d.data ->> 'cekBayar')::boolean, false) or coalesce((d.data ->> 'batasBayar')::bigint, 0) > 0 then return '{}'; end if;
      v_ganti := jsonb_build_object('batasBayar', bh.ms() + 30 * 60000);
    when 'bayar' then
      if d.tahap = 'tagihan' and coalesce((d.data ->> 'cekBayar')::boolean, false) then perform bh.gagal('Bukti bayar sudah dikirim dan sedang dicek panitia.'); end if;
      if d.tahap <> 'tagihan' or (coalesce((d.data ->> 'batasBayar')::bigint, 0) > 0 and bh.ms() >= (d.data ->> 'batasBayar')::bigint) then perform bh.gagal('Tagihan ini sudah tidak bisa dibayar.'); end if;
      if coalesce(p ->> 'bukti', '') = '' then perform bh.gagal('Unggah bukti pembayaran dulu.'); end if;
      v_ganti := jsonb_build_object('cekBayar', true, 'alasanBayar', '', 'bukti', bh.wajib(p, 'bukti', 400), 'waktuBayar', bh.kini_teks(), 'batasBayar', 0, 'batasMulai', 0);
      perform bh.kabari(a.id, 'Pembayaran Dicek', 'Bukti bayar ' || (e ->> 'nama') || ' terkirim', 'Panitia sedang mengecek pembayaranmu. Tiket terbit setelah dikonfirmasi.', '/status/' || d.id);
      perform bh.kabari(d.org_id, 'Pembayaran', (d.data ->> 'usaha') || ' mengirim bukti bayar', 'Booth ' || d.booth || ' • ' || bh.rp((d.data ->> 'harga')::numeric) || ', perlu dicek', '/eo/pendaftar/' || d.id, 'Cek Pembayaran');
    when 'batal' then
      if d.tahap not in ('menunggu', 'tagihan', 'lunas') then perform bh.gagal('Pendaftaran ini sudah tidak bisa dibatalkan.'); end if;
      v_ganti := jsonb_build_object('tahap', 'batal', 'alasan', case when d.tahap = 'lunas' or coalesce((d.data ->> 'cekBayar')::boolean, false) then 'Dibatalkan UMKM. Uang sewa tidak dikembalikan.' else 'Dibatalkan oleh UMKM.' end);
      perform bh.kabari(d.org_id, 'Pendaftaran', (d.data ->> 'usaha') || ' membatalkan', 'Booth ' || d.booth || ' kembali tersedia', '/eo/pendaftar/' || d.id, 'Pembatalan');
    when 'perbaikan' then
      if d.tahap <> 'menunggu' then perform bh.gagal('Pendaftaran ini sudah diputuskan panitia.'); end if;
      v_ganti := jsonb_build_object('perbaikan', false, 'alasan', '', 'produk', bh.wajib(p, 'produk')) || case when jsonb_array_length(coalesce(p -> 'foto', '[]')) > 0 then jsonb_build_object('fotoProduk', p -> 'foto', 'foto', p -> 'foto' ->> 0) else '{}'::jsonb end;
      perform bh.kabari(d.org_id, 'Pendaftaran', (d.data ->> 'usaha') || ' memperbaiki data', 'Siap dicek ulang', '/eo/pendaftar/' || d.id, 'Data Diperbaiki');
    when 'siap' then
      v_ganti := jsonb_build_object('siap', coalesce(p -> 'siap', '[]'));
    when 'rekening_refund' then
      update public.bh_refund set data = data || jsonb_build_object('rekening', bh.wajib(p, 'rekening', 200)) where data ->> 'daftarId' = d.id and not (data ->> 'selesai')::boolean;
      return '{}';
    when 'tanya' then
      perform bh.kabari(d.org_id, 'Pertanyaan', (d.data ->> 'usaha') || ' (Booth ' || d.booth || ') bertanya', bh.wajib(p, 'isi', 1000), '/eo/pendaftar/' || d.id, 'Pertanyaan Tenant');
      return '{}';
    when 'lapor' then
      if d.tahap <> 'lunas' or bh.fase(e) <> 'hariH' then perform bh.gagal('Kendala bisa dilaporkan saat event berjalan.'); end if;
      v_id := 'knd-' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 10);
      insert into public.bh_kendala (id, data) values (v_id, jsonb_build_object('id', v_id, 'ms', bh.ms(), 'eventId', d.event_id, 'orgId', d.org_id, 'akunId', a.id, 'daftarId', d.id, 'booth', d.booth, 'usaha', d.data ->> 'usaha', 'kategori', p -> 'kategori', 'isi', bh.wajib(p, 'isi'),
        'foto', coalesce(p -> 'foto', '[]'), 'waktu', bh.kini_teks(), 'lama', 'Baru saja', 'status', 'Belum Ditangani', 'korlap', '', 'catatan', ''));
      perform bh.kabari(d.org_id, 'Kendala', 'Booth ' || d.booth || ' lapor kendala ' || (select string_agg(x, ', ') from jsonb_array_elements_text(p -> 'kategori') x), p ->> 'isi', '/eo/kendala/' || v_id, 'Kendala Baru');
      return jsonb_build_object('id', v_id);
    when 'ulas' then
      if d.tahap not in ('lunas', 'selesai') or (d.data ->> 'sudahUlas')::boolean then perform bh.gagal('Ulasan untuk event ini sudah dikirim.'); end if;
      if (p ->> 'nilai')::int not between 1 and 5 then perform bh.gagal('Beri 1 sampai 5 bintang.'); end if;
      v_ganti := '{"sudahUlas": true}';
      v_id := 'ul' || replace(gen_random_uuid()::text, '-', '');
      insert into public.bh_ulasan (id, data) values (v_id, jsonb_build_object('id', v_id, 'eventId', d.event_id, 'orgId', d.org_id, 'nama', d.data ->> 'usaha', 'nilai', (p ->> 'nilai')::int, 'isi', bh.wajib(p, 'isi'), 'waktu', bh.tgl(bh.kini()), 'lama', 'baru saja',
        'booth', 'Booth ' || d.booth || ' • ' || regexp_replace(d.data ->> 'zona', '^.* — ', ''), 'jenis', d.data ->> 'jenis', 'foto', coalesce(nullif(p ->> 'foto', ''), d.data ->> 'foto'), 'jumlah', 1, 'baru', true));
      perform bh.kabari(d.org_id, 'Ulasan', (d.data ->> 'usaha') || ' memberi ' || (p ->> 'nilai') || ' bintang', p ->> 'isi', '/eo/event/' || d.event_id || '/ulasan', 'Ulasan Tenant');
    else perform bh.gagal('Aksi tidak dikenal.');
  end case;
  update public.bh_daftar set data = data || v_ganti where id = d.id;
  return '{}';
end $$;

create or replace function bh.aksi_eo(a public.bh_akun, p_aksi text, p jsonb) returns jsonb language plpgsql security definer set search_path = '' as $$
declare d public.bh_daftar; e public.bh_event; o jsonb; v_id text; v jsonb; r record; n int := 0; k text; v_alasan text;
  kunci_event constant text[] := array['nama','kategori','deskripsi','mulai','akhir','buka','tutupTgl','jam','venue','alamat','kota','daerah','gerbang','gambar','izin','sketsa','sk','pic','wa','booth','paket'];
begin
  select data into o from public.bh_org where id = a.org_id for update;
  if o is null then perform bh.gagal('Organisasi tidak ditemukan.'); end if;

  if p_aksi in ('terima', 'tolak', 'minta', 'batal_hadir', 'bayar_ok', 'bayar_ulang') then
    select * into d from public.bh_daftar where id = p ->> 'id' and org_id = a.org_id for update;
    if not found then perform bh.gagal('Pendaftaran tidak ditemukan.'); end if;
    select * into e from public.bh_event where id = d.event_id;
    if p_aksi = 'batal_hadir' then
      update public.bh_daftar set data = jsonb_set(data, '{hadir}', coalesce(data -> 'hadir', '{}') - (p ->> 'hari')) where id = d.id;
      return '{}';
    end if;
    -- Cek pembayaran: tiket dan panduan baru terbuka setelah panitia mengonfirmasi uangnya masuk.
    if p_aksi in ('bayar_ok', 'bayar_ulang') then
      if d.tahap <> 'tagihan' or not coalesce((d.data ->> 'cekBayar')::boolean, false) then perform bh.gagal('Pembayaran ini sudah berubah. Buka lagi datanya.'); end if;
      if p_aksi = 'bayar_ok' then
        update public.bh_daftar set data = data || '{"tahap": "lunas", "cekBayar": false}' where id = d.id;
        -- Dikonfirmasi setelah tagihan fee terbit: booth ini ikut dihitung.
        update public.bh_fee set data = data || jsonb_build_object('booth', (data ->> 'booth')::int + 1, 'gross', (data ->> 'gross')::numeric + (d.data ->> 'harga')::numeric,
          'fee', round((data ->> 'fee')::numeric * ((data ->> 'gross')::numeric + (d.data ->> 'harga')::numeric) / (data ->> 'gross')::numeric))
          where data ->> 'eventId' = d.event_id and data ->> 'status' = 'Belum Dibayar' and (data ->> 'gross')::numeric > 0;
        perform bh.kabari(d.akun_id, 'Verifikasi Selesai', 'Pembayaran ' || (e.data ->> 'nama') || ' dikonfirmasi', 'Booth ' || d.booth || ' resmi milikmu. Tiket QR dan panduan sudah tersedia.', '/tiket/' || d.id);
      else
        v_alasan := bh.wajib(p, 'alasan', 1000);
        update public.bh_daftar set data = data || jsonb_build_object('cekBayar', false, 'alasanBayar', v_alasan, 'bukti', '', 'waktuBayar', '', 'batasBayar', 0, 'batasMulai', bh.ms() + 24 * 3600000) where id = d.id;
        perform bh.kabari(d.akun_id, 'Perlu Perbaikan', 'Unggah ulang bukti bayar ' || (e.data ->> 'nama'), v_alasan, '/status/' || d.id);
      end if;
      return '{}';
    end if;
    if d.tahap <> 'menunggu' then perform bh.gagal('Pendaftaran ini sudah berubah. Buka lagi datanya.'); end if;
    if p_aksi = 'terima' then
      update public.bh_daftar set data = data || jsonb_build_object('tahap', 'tagihan', 'alasan', '', 'perbaikan', false, 'batasBayar', 0, 'batasMulai', bh.ms() + 24 * 3600000) where id = d.id;
      perform bh.kabari(d.akun_id, 'Hasil Kurasi', 'Pendaftaran ' || (e.data ->> 'nama') || ' lolos', 'Tagihan sudah dikirim. Buka dan bayar paling lambat 24 jam dari sekarang.', '/status/' || d.id);
    else
      v_alasan := bh.wajib(p, 'alasan', 1000);
      update public.bh_daftar set data = data || case when p_aksi = 'tolak' then jsonb_build_object('tahap', 'ditolak', 'perbaikan', false, 'alasan', v_alasan) else jsonb_build_object('perbaikan', true, 'alasan', v_alasan) end where id = d.id;
      if p_aksi = 'tolak' then perform bh.kabari(d.akun_id, 'Hasil Kurasi', 'Pendaftaran ' || (e.data ->> 'nama') || ' ditolak', v_alasan, '/status/' || d.id);
      else perform bh.kabari(d.akun_id, 'Perlu Perbaikan', 'Perbaiki data ' || (e.data ->> 'nama'), v_alasan, '/status/' || d.id); end if;
    end if;
    return '{}';
  end if;

  if p_aksi in ('hadir', 'umumkan', 'ubah_event', 'panduan', 'batal_event') then
    select * into e from public.bh_event where id = p ->> 'eventId' and org_id = a.org_id for update;
    if not found then perform bh.gagal('Event tidak ditemukan.'); end if;
  end if;

  case p_aksi
    when 'hadir' then
      k := regexp_replace(upper(trim(coalesce(p ->> 'kode', ''))), '^TKT-', '');
      select * into d from public.bh_daftar where org_id = a.org_id and tahap in ('lunas', 'selesai') and (id = k or (event_id = e.id and booth = k)) limit 1 for update;
      if not found then perform bh.gagal('Tiket "' || (p ->> 'kode') || '" tidak ditemukan atau belum lunas.'); end if;
      if d.event_id <> e.id then perform bh.gagal('Tiket ini untuk event ' || (select data ->> 'nama' from public.bh_event where id = d.event_id) || '.'); end if;
      if bh.fase(e.data) = 'sebelum' then perform bh.gagal('Check-in baru dibuka pada hari event, ' || bh.tgl((e.data ->> 'mulai')::timestamp) || '.'); end if;
      k := (p ->> 'hari')::int::text;
      if d.data -> 'hadir' ? k then perform bh.gagal((d.data ->> 'usaha') || ' sudah check-in pukul ' || (d.data -> 'hadir' ->> k) || '.'); end if;
      update public.bh_daftar set data = jsonb_set(data, array['hadir', k], to_jsonb(replace(bh.jam(), ':', '.'))) where id = d.id;
      perform bh.kabari(d.akun_id, 'Check-in', 'Check-in berhasil', 'Selamat berjualan di Booth ' || d.booth || '.', '/status/' || d.id);
      return jsonb_build_object('id', d.id);
    when 'umumkan' then
      for r in select id, akun_id from public.bh_daftar where event_id = e.id and tahap in ('lunas', 'selesai') and (p ->> 'sasaran' not like 'Zona%' or data ->> 'zona' like (p ->> 'sasaran') || '%') loop
        n := n + 1;
        perform bh.kabari(r.akun_id, 'Pengumuman', bh.wajib(p, 'judul', 200), bh.wajib(p, 'isi'), '/status/' || r.id);
      end loop;
      v_id := 'pg' || replace(gen_random_uuid()::text, '-', '');
      insert into public.bh_pengumuman (id, data) values (v_id, jsonb_build_object('id', v_id, 'eventId', e.id, 'orgId', a.org_id, 'event', e.data ->> 'nama', 'judul', bh.wajib(p, 'judul', 200), 'isi', bh.wajib(p, 'isi'), 'sasaran', p ->> 'sasaran', 'tgl', bh.tgl(bh.kini()), 'baca', '0 / ' || n || ' membaca'));
    when 'ajukan_event' then
      if o ->> 'status' in ('dibekukan', 'ditolak') then perform bh.gagal('Akun panitia sedang ' || (o ->> 'status') || '. Lihat alasannya di menu Organisasi.'); end if;
      if exists (select 1 from public.bh_fee where org_id = a.org_id and data ->> 'status' = 'Terlambat') then perform bh.gagal('Lunasi dulu tagihan fee yang terlambat.'); end if;
      v := bh.ambil(p -> 'data', kunci_event || array['panduan']);
      perform bh.wajib(v, 'nama', 200);
      if (v ->> 'akhir')::date < (v ->> 'mulai')::date or jsonb_array_length(v -> 'paket') = 0 or jsonb_array_length(v -> 'booth') = 0 then perform bh.gagal('Isian event belum lengkap.'); end if;
      v := v || jsonb_build_object('orgId', a.org_id, 'eo', o ->> 'nama', 'selesai', false, 'lencana', 'Booth Tersedia', 'status', 'ditinjau', 'pertama', not exists (select 1 from public.bh_event where org_id = a.org_id and status = 'tayang'), 'sisaTinjau', 24, 'diperbarui', bh.kini_teks());
      if coalesce(p ->> 'ganti', '') <> '' then
        v_id := p ->> 'ganti';
        update public.bh_event set data = (data - 'alasanTolak') || v where id = v_id and org_id = a.org_id and status in ('ditinjau', 'ditolak', 'draf');
        if not found then perform bh.gagal('Event ini tidak bisa diajukan ulang.'); end if;
      else
        v_id := 'ev' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 10);
        insert into public.bh_event (id, data) values (v_id, v || jsonb_build_object('id', v_id, 'rating', 0, 'tutup', false, 'isi', '{}'::jsonb, 'ikut', false, 'kode', 'EVT-2026-0' || nextval('bh.nomor')));
      end if;
      perform bh.kabari('pemilik', 'Tinjau Event', (v ->> 'nama') || ' menunggu tinjauan', o ->> 'nama', '/pemilik/tinjau');
      return jsonb_build_object('id', v_id);
    when 'ubah_event' then
      if e.status = 'batal' then perform bh.gagal('Event yang dibatalkan tidak bisa diubah.'); end if;
      v := bh.ambil(p -> 'data', kunci_event);
      -- Booth yang sedang dipakai UMKM tidak boleh hilang.
      if v ? 'booth' and exists (select 1 from public.bh_daftar x where x.event_id = e.id and x.tahap in ('menunggu', 'tagihan', 'lunas', 'selesai') and not exists (select 1 from jsonb_array_elements(v -> 'booth') b where b ->> 'k' = x.booth)) then
        perform bh.gagal('Ada booth yang sedang dipakai UMKM. Muat ulang denahnya.');
      end if;
      update public.bh_event set data = data || v || jsonb_build_object('diperbarui', bh.kini_teks()) where id = e.id;
    when 'panduan' then
      update public.bh_event set data = jsonb_set(data, '{panduan}', coalesce(data -> 'panduan', '{}') || bh.ambil(p -> 'data', array['brfTanggal','brfJam','brfLokasi','brfCatatan','ldMulai','ldSelesai','ldGerbang','ldCatatan','bkMulai','bkSelesai','bkCatatan','listrik','air','tataTertib','terbit'])) where id = e.id;
    when 'batal_event' then
      if e.status <> 'tayang' or bh.fase(e.data) = 'selesai' then perform bh.gagal('Event ini tidak bisa dibatalkan.'); end if;
      v_alasan := bh.wajib(p, 'alasan', 1000);
      update public.bh_event set data = data || jsonb_build_object('status', 'batal', 'alasanBatal', v_alasan) where id = e.id;
      for d in select * from public.bh_daftar where event_id = e.id and tahap in ('menunggu', 'tagihan', 'lunas') for update loop
        if d.tahap = 'lunas' or coalesce((d.data ->> 'cekBayar')::boolean, false) then
          v_id := 'rf-' || d.id;
          insert into public.bh_refund (id, data) values (v_id, jsonb_build_object('id', v_id, 'eventId', e.id, 'orgId', a.org_id, 'akunId', d.akun_id, 'daftarId', d.id, 'event', e.data ->> 'nama', 'usaha', d.data ->> 'usaha', 'booth', d.booth, 'paket', d.data ->> 'paket', 'nominal', d.data -> 'harga',
            'rekening', coalesce(nullif(d.data ->> 'rekening', ''), 'Transfer ke ' || (d.data ->> 'hp')), 'selesai', false, 'tgl', '', 'bukti', '')) on conflict do nothing;
        end if;
        update public.bh_daftar set data = data || jsonb_build_object('tahap', 'eventBatal', 'alasan', v_alasan) where id = d.id;
        perform bh.kabari(d.akun_id, 'Event Dibatalkan', (e.data ->> 'nama') || ' dibatalkan panitia', case when d.tahap = 'lunas' or coalesce((d.data ->> 'cekBayar')::boolean, false) then 'Uang ' || bh.rp((d.data ->> 'harga')::numeric) || ' dikembalikan 100%.' else v_alasan end, '/status/' || d.id);
      end loop;
      perform bh.kabari('pemilik', 'Pembatalan', (e.data ->> 'nama') || ' dibatalkan', e.data ->> 'eo', '/pemilik/analisis');
    when 'catatan' then
      insert into public.bh_catatan (id, data) values (a.org_id || ':' || bh.wajib(p, 'eventId', 60), jsonb_build_object('id', a.org_id || ':' || (p ->> 'eventId'), 'eventId', p ->> 'eventId', 'orgId', a.org_id, 'isi', left(coalesce(p ->> 'isi', ''), 4000)))
        on conflict (id) do update set data = excluded.data;
    when 'refund' then
      update public.bh_refund set data = data || jsonb_build_object('selesai', true, 'bukti', coalesce(p ->> 'bukti', ''), 'tgl', bh.tgl(bh.kini())) where id = p ->> 'id' and org_id = a.org_id and not (data ->> 'selesai')::boolean returning data into v;
      if v is null then perform bh.gagal('Refund tidak ditemukan.'); end if;
      perform bh.kabari(v ->> 'akunId', 'Refund', 'Refund ' || bh.rp((v ->> 'nominal')::numeric) || ' dikirim', v ->> 'event', '/status/' || (v ->> 'daftarId'));
    when 'ubah_kendala' then
      update public.bh_kendala set data = data || jsonb_strip_nulls(jsonb_build_object('korlap', p ->> 'korlap', 'catatan', left(p ->> 'catatan', 2000), 'status', coalesce(p ->> 'status', case when p ->> 'korlap' is not null and data ->> 'status' = 'Belum Ditangani' then 'Sedang Ditangani' end)))
        where id = p ->> 'id' and org_id = a.org_id and coalesce(p ->> 'status', 'Selesai') in ('Belum Ditangani', 'Sedang Ditangani', 'Selesai') returning data into v;
      if v is null then perform bh.gagal('Kendala tidak ditemukan.'); end if;
      if v ->> 'status' = 'Selesai' then update public.bh_kendala set data = data || '{"lama": "Selesai ditangani"}' where id = p ->> 'id'; end if;
      perform bh.kabari(v ->> 'akunId', 'Kendala', 'Kendala Booth ' || (v ->> 'booth') || ': ' || (v ->> 'status'), case when v ->> 'catatan' <> '' then v ->> 'catatan' when v ->> 'korlap' = '' then 'Panitia memperbarui laporanmu.' else 'Ditangani ' || (v ->> 'korlap') || '.' end, '/kendala');
    when 'bayar_fee' then
      update public.bh_fee set data = data || jsonb_build_object('status', 'Perlu Dicek', 'bukti', bh.wajib(p, 'bukti', 400), 'buktiMeta', left(coalesce(p ->> 'meta', ''), 200)) where id = p ->> 'id' and org_id = a.org_id and data ->> 'status' in ('Belum Dibayar', 'Terlambat') returning data into v;
      if v is null then perform bh.gagal('Tagihan ini sudah dikirim atau lunas.'); end if;
      perform bh.kabari('pemilik', 'Fee', 'Bukti fee ' || (v ->> 'eo'), (v ->> 'event') || ' • ' || bh.rp((v ->> 'fee')::numeric), '/pemilik/fee', 'Bukti Fee');
    when 'org' then
      v := bh.ambil(p, array['nama','pj','hp','rekening','jenisDok','dokumen','berkasDok','qris']);
      if v ? 'nama' then perform bh.wajib(v, 'nama', 200); end if;
      update public.bh_org set data = data || v || case when data ->> 'status' in ('ditolak', 'belum') then '{"status": "menunggu"}'::jsonb else '{}'::jsonb end || case when v ? 'dokumen' then jsonb_build_object('detail', coalesce(data -> 'detail', '{}') || jsonb_build_object('dokumen', v ->> 'dokumen')) else '{}'::jsonb end where id = a.org_id;
      if v ? 'nama' and v ->> 'nama' <> o ->> 'nama' then update public.bh_event set data = data || jsonb_build_object('eo', v ->> 'nama') where org_id = a.org_id; end if;
    when 'anggota' then
      if jsonb_typeof(p -> 'anggota') <> 'array' or jsonb_array_length(p -> 'anggota') not between 1 and 50 then perform bh.gagal('Daftar anggota tidak benar.'); end if;
      update public.bh_org set data = data || jsonb_build_object('anggota', p -> 'anggota') where id = a.org_id;
    when 'saran' then
      v_id := 'sr' || replace(gen_random_uuid()::text, '-', '');
      insert into public.bh_saran (id, data) values (v_id, jsonb_build_object('id', v_id, 'orgId', a.org_id, 'judul', bh.wajib(p, 'judul', 400), 'label', bh.wajib(p, 'label', 40), 'ket', bh.wajib(p, 'ket')));
    else perform bh.gagal('Aksi tidak dikenal.');
  end case;
  return '{}';
end $$;

-- Data contoh: satu pembayaran yang menunggu dicek panitia.
update bh.contoh set data = data || '{"cekBayar": true, "bukti": "assets/images/bukti_qris.jpg", "waktuBayar": "13 Mar 2026, 09:40 WIB"}' where tabel = 'daftar' and id = 'BTH-2026-0183';
insert into bh.contoh (tabel, id, n, data) values ('notif', 'notif-cek', 2, '{"id": "notif-cek", "untuk": "o1", "jenis": "Pembayaran", "judul": "Warung Mbak Yanti mengirim bukti bayar", "isi": "Booth B1 • Rp195.000, perlu dicek", "waktu": "2 mnt lalu", "rute": "/eo/pendaftar/BTH-2026-0183", "hari": "Hari Ini", "baca": false, "label": "Cek Pembayaran"}') on conflict (tabel, id) do update set data = excluded.data;
