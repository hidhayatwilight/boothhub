-- BoothHub v5: aturan alur di server.

create function bh.gagal(p text) returns void language plpgsql set search_path = '' as $$ begin raise exception '%', p using errcode = 'P0001', hint = 'boothhub'; end $$;
create function bh.ms() returns bigint language sql volatile set search_path = '' as $$ select (extract(epoch from clock_timestamp()) * 1000)::bigint $$;
create function bh.rp(n numeric) returns text language sql immutable set search_path = '' as $$ select 'Rp' || replace(to_char(n, 'FM999,999,999,999'), ',', '.') $$;
create function bh.tgl(d timestamp) returns text language sql immutable set search_path = '' as $$
  select to_char(d, 'DD ') || (array['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'])[extract(month from d)::int] || to_char(d, ' YYYY') $$;

/* "Hari ini" mengikuti Mode Presentasi: sebelum | hariH | selesai | asli. */
create function bh.kini() returns timestamp language plpgsql stable security definer set search_path = '' as $$
declare n timestamp := now() at time zone 'Asia/Jakarta'; f text := (select data ->> 'fase' from public.bh_param where id = 'param');
begin
  return case f when 'asli' then n
    when 'sebelum' then timestamp '2026-03-10' + n::time
    when 'selesai' then timestamp '2026-03-29' + n::time
    else timestamp '2026-03-13' + n::time end;
end $$;
create function bh.jam() returns text language sql stable set search_path = '' as $$ select to_char(bh.kini(), 'HH24:MI') $$;
create function bh.kini_teks() returns text language sql stable set search_path = '' as $$ select bh.tgl(bh.kini()) || ', ' || bh.jam() || ' WIB' $$;

create function bh.fase(e jsonb) returns text language plpgsql stable security definer set search_path = '' as $$
declare f text := (select data ->> 'fase' from public.bh_param where id = 'param'); h date := bh.kini()::date;
begin
  if (e ->> 'selesai')::boolean or h > (e ->> 'akhir')::date then return 'selesai'; end if;
  if f in ('hariH', 'selesai') and (e ->> 'ikut')::boolean then return f; end if;
  return case when h < (e ->> 'mulai')::date then 'sebelum' else 'hariH' end;
end $$;

create function bh.fee_persen() returns numeric language sql stable security definer set search_path = '' as $$
  select case when coalesce((data ->> 'feeBaru')::numeric, 0) > 0 and bh.kini()::date >= (data ->> 'feeBerlaku')::date then (data ->> 'feeBaru')::numeric else (data ->> 'fee')::numeric end
  from public.bh_param where id = 'param' $$;

create function bh.kabari(p_untuk text, p_jenis text, p_judul text, p_isi text, p_rute text, p_label text default '') returns void language plpgsql security definer set search_path = '' as $$
declare k text := case p_jenis when 'Pendaftaran' then 'daftar' when 'Pembayaran' then 'bayar' end; v_id text := 'n' || replace(gen_random_uuid()::text, '-', '');
begin
  if coalesce(p_untuk, '') = '' then return; end if;
  -- Panitia bisa mematikan kabar pendaftar dan pembayaran di Profil.
  if k is not null and exists (select 1 from public.bh_akun where org_id = p_untuk and peran = 'eo')
     and not exists (select 1 from public.bh_akun where org_id = p_untuk and peran = 'eo' and coalesce((data -> 'setelan' ->> k)::boolean, true)) then return; end if;
  insert into public.bh_notif (id, data) values (v_id, jsonb_build_object('id', v_id, 'untuk', p_untuk, 'jenis', p_jenis, 'judul', p_judul, 'isi', p_isi, 'waktu', 'Baru saja', 'hari', 'Hari Ini', 'ms', bh.ms(), 'rute', p_rute, 'baca', false, 'label', p_label));
end $$;

/* Pekerjaan berkala: tagihan lewat waktu, kendala naik, fee terbit dan terlambat. */
create function bh.periksa() returns void language plpgsql security definer set search_path = '' as $$
declare r record; v_ms bigint := bh.ms(); v_jam numeric; v_masuk numeric; v_booth int; v_fee bigint; v_akhir timestamp; v_tempo timestamp; v_id text; v_bayar boolean; o jsonb;
begin
  if not pg_try_advisory_xact_lock(4210) then return; end if;
  for r in select d.id, d.data, e.data ev from public.bh_daftar d join public.bh_event e on e.id = d.event_id
    where d.tahap = 'tagihan' and case when coalesce((d.data ->> 'batasBayar')::bigint, 0) > 0 then v_ms >= (d.data ->> 'batasBayar')::bigint
      else coalesce((d.data ->> 'batasMulai')::bigint, 0) > 0 and v_ms >= (d.data ->> 'batasMulai')::bigint end
    for update of d
  loop
    v_bayar := (r.data ->> 'batasBayar')::bigint > 0;
    update public.bh_daftar set data = data || jsonb_build_object('tahap', 'kedaluwarsa', 'alasan', case when v_bayar then 'Batas waktu pembayaran 30 menit terlewat.' else 'Tagihan tidak dibuka dalam 24 jam.' end) where id = r.id;
    perform bh.kabari(r.data ->> 'akunId', 'Kedaluwarsa', 'Waktu bayar habis', 'Booth ' || (r.data ->> 'booth') || ' di ' || (r.ev ->> 'nama') || ' dilepas.', '/status/' || r.id);
  end loop;

  select (data ->> 'jam')::numeric into v_jam from public.bh_param where id = 'param';
  for r in select k.id, k.data, e.data ev from public.bh_kendala k join public.bh_event e on e.id = k.event_id
    where coalesce((k.data ->> 'ms')::bigint, 0) > 0 and not coalesce((k.data ->> 'naik')::boolean, false) and k.data ->> 'status' <> 'Selesai' and v_ms - (k.data ->> 'ms')::bigint >= v_jam * 3600000
    for update of k
  loop
    select data into o from public.bh_org where id = r.ev ->> 'orgId';
    update public.bh_kendala set data = data || '{"naik": true}' where id = r.id;
    v_id := 'LP-' || upper(substr(r.id, 5));
    insert into public.bh_laporan (id, data) values (v_id, jsonb_build_object('id', v_id, 'tgl', bh.tgl(bh.kini()), 'usaha', r.data ->> 'usaha', 'akunId', coalesce(r.data ->> 'akunId', ''), 'event', r.ev ->> 'nama', 'status', 'Baru',
      'jenis', 'Kendala > ' || v_jam || ' jam belum ditangani', 'isi', r.data ->> 'isi', 'foto', case when jsonb_array_length(r.data -> 'foto') = 0 then '' else 'Foto dari Booth ' || (r.data ->> 'booth') end,
      'gambar', coalesce(r.data -> 'foto' ->> 0, ''), 'eo', o ->> 'nama', 'orgId', o ->> 'id', 'pj', o ->> 'pj', 'hp', o ->> 'hp', 'riwayat', jsonb_build_array((r.data ->> 'waktu') || ' — Kendala dilaporkan ke panitia.'), 'hasil', '', 'selesai', '')) on conflict do nothing;
    perform bh.kabari('pemilik', 'Laporan UMKM', 'Kendala Booth ' || (r.data ->> 'booth') || ' belum ditangani', (r.data ->> 'usaha') || ' • ' || (r.ev ->> 'nama'), '/pemilik/laporan');
  end loop;

  -- Tahap mengikuti hari event.
  update public.bh_daftar d set data = d.data || jsonb_build_object('tahap', case when bh.fase(e.data) = 'selesai' then 'selesai' else 'lunas' end)
    from public.bh_event e where e.id = d.event_id and d.tahap in ('lunas', 'selesai') and d.tahap <> case when bh.fase(e.data) = 'selesai' then 'selesai' else 'lunas' end;

  -- Event selesai: tagihan fee terbit, jatuh tempo 3 hari kemudian.
  for r in select e.id, e.data from public.bh_event e where e.status = 'tayang' and bh.fase(e.data) = 'selesai'
    and not exists (select 1 from public.bh_fee f where f.data ->> 'eventId' = e.id or (f.org_id = e.org_id and f.data ->> 'event' = e.data ->> 'nama'))
  loop
    select sum((data ->> 'harga')::numeric), count(*) into v_masuk, v_booth from public.bh_daftar where event_id = r.id and tahap in ('lunas', 'selesai');
    select data into o from public.bh_org where id = r.data ->> 'orgId';
    if coalesce(v_masuk, 0) = 0 or o is null then continue; end if;
    v_akhir := least((r.data ->> 'akhir')::timestamp, bh.kini()); v_tempo := v_akhir + interval '3 days'; v_fee := round(v_masuk * bh.fee_persen() / 100);
    insert into public.bh_fee (id, data) values (upper(r.id), jsonb_build_object('id', upper(r.id), 'eventId', r.id, 'orgId', o ->> 'id', 'event', r.data ->> 'nama', 'eo', o ->> 'nama', 'booth', v_booth, 'gross', v_masuk, 'fee', v_fee,
      'status', 'Belum Dibayar', 'terbit', bh.tgl(v_akhir), 'tempo', bh.tgl(v_tempo), 'tempoTgl', to_char(v_tempo, 'YYYY-MM-DD'), 'email', coalesce(o ->> 'email', ''), 'bukti', '', 'sub', bh.tgl(v_tempo))) on conflict do nothing;
    perform bh.kabari(o ->> 'id', 'Fee', 'Tagihan fee ' || (r.data ->> 'nama'), bh.rp(v_fee) || ', jatuh tempo ' || bh.tgl(v_tempo), '/eo/fee');
  end loop;
  for r in select id, data from public.bh_fee where data ->> 'status' = 'Belum Dibayar' and coalesce(data ->> 'tempoTgl', '') <> '' and bh.kini()::date > (data ->> 'tempoTgl')::date for update
  loop
    update public.bh_fee set data = data || '{"status": "Terlambat"}' where id = r.id;
    perform bh.kabari(r.data ->> 'orgId', 'Fee', 'Fee ' || (r.data ->> 'event') || ' terlambat', 'Lunasi dulu agar bisa mengajukan event baru.', '/eo/fee');
    perform bh.kabari('pemilik', 'Fee', 'Fee ' || (r.data ->> 'eo') || ' terlambat', (r.data ->> 'event') || ' • ' || bh.rp((r.data ->> 'fee')::numeric), '/pemilik/fee?f=2', 'Fee Terlambat');
  end loop;
end $$;

/* Akun yang sedang masuk. Akun baru dan akun dari aplikasi lama dibuatkan profil di sini. */
create function bh.saya() returns public.bh_akun language plpgsql security definer set search_path = '' as $$
declare a public.bh_akun; u public.users; b public.businesses; g public.organizers; v_id text; v_org text;
begin
  if auth.uid() is null then perform bh.gagal('Masuk dulu untuk melanjutkan.'); end if;
  select * into a from public.bh_akun where uid = auth.uid();
  if found then return a; end if;
  select * into u from public.users where auth_id = auth.uid();
  if not found then perform bh.gagal('Akun ini belum punya profil BoothHub.'); end if;
  if u.role = 'umkm' then
    select * into b from public.businesses where user_id = u.id order by id limit 1;
    v_id := 'um' || u.id;
    insert into public.bh_akun (id, uid, data) values (v_id, auth.uid(), jsonb_build_object('id', v_id, 'peran', 'umkm', 'nama', u.name, 'email', u.email, 'hp', coalesce(u.phone, ''), 'foto', '', 'nik', '', 'alamat', '',
      'usaha', jsonb_build_object('nama', case when b.name = u.name then '' else coalesce(b.name, '') end, 'kategori', 'Kuliner Berat (Nasi / Lauk)', 'alamat', '', 'kontak', coalesce(u.phone, ''), 'medsos', '', 'produk', '[]'::jsonb, 'alat', '[]'::jsonb),
      'setelan', '{"bahasa": 0, "wa": true, "pengingat": true}'::jsonb)) on conflict do nothing;
    perform bh.kabari(v_id, 'Selamat datang', 'Akun kamu sudah jadi', 'Pilih event, lalu daftar booth dalam 3 langkah.', '/beranda');
  elsif u.role = 'eo' then
    select * into g from public.organizers where user_id = u.id order by id limit 1;
    v_id := 'eo' || u.id; v_org := 'og' || u.id;
    insert into public.bh_org (id, data) values (v_org, jsonb_build_object('id', v_org, 'nama', coalesce(g.name, u.name), 'pj', coalesce(g.pic_name, u.name), 'hp', coalesce(u.phone, ''), 'email', u.email, 'status', case when g.status = 'verified' then 'terverifikasi' else 'menunggu' end,
      'rekening', coalesce(g.bank_name || ' ' || g.bank_account || ' a.n. ' || g.bank_holder, ''), 'dokumen', '', 'jenisDok', 'NIB', 'telepon', '', 'alasan', '', 'qris', '',
      'detail', jsonb_build_object('dokumen', 'Belum diunggah', 'riwayat', '0 event selesai (Pengajuan pertama di platform)', 'rating', 'Belum ada rating', 'kendala', '0 laporan kendala', 'tunggakan', 'Rp0 (Tidak ada tunggakan fee)'),
      'anggota', jsonb_build_array(jsonb_build_object('nama', u.name, 'hp', coalesce(u.phone, ''), 'peran', 'Admin')))) on conflict do nothing;
    insert into public.bh_akun (id, uid, data) values (v_id, auth.uid(), jsonb_build_object('id', v_id, 'peran', 'eo', 'nama', u.name, 'email', u.email, 'hp', coalesce(u.phone, ''), 'foto', '', 'jabatan', 'Ketua Panitia', 'kota', 'Surakarta', 'orgId', v_org, 'setelan', '{"daftar": true, "bayar": true, "kendala": true}'::jsonb)) on conflict do nothing;
    if coalesce(g.status, '') <> 'verified' then perform bh.kabari('pemilik', 'Verifikasi EO', coalesce(g.name, u.name) || ' menunggu verifikasi', 'Penanggung jawab: ' || coalesce(g.pic_name, u.name), '/pemilik'); end if;
  else
    v_id := 'pm' || u.id;
    insert into public.bh_akun (id, uid, data) values (v_id, auth.uid(), jsonb_build_object('id', v_id, 'peran', 'pemilik', 'nama', u.name, 'email', u.email, 'hp', coalesce(u.phone, ''), 'foto', '', 'jabatan', 'Pemilik Sistem')) on conflict do nothing;
  end if;
  select * into a from public.bh_akun where uid = auth.uid();
  return a;
end $$;

create function bh.ambil(j jsonb, k text[]) returns jsonb language sql immutable set search_path = '' as $$ select coalesce(jsonb_object_agg(key, value), '{}'::jsonb) from jsonb_each(j) where key = any(k) $$;
create function bh.wajib(p jsonb, k text, maks int default 2000) returns text language plpgsql set search_path = '' as $$
declare v text := trim(coalesce(p ->> k, ''));
begin
  if v = '' then perform bh.gagal('Isian belum lengkap.'); end if;
  if length(v) > maks then perform bh.gagal('Isian terlalu panjang.'); end if;
  return v;
end $$;

create function bh.aksi_umkm(a public.bh_akun, p_aksi text, p jsonb) returns jsonb language plpgsql security definer set search_path = '' as $$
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
      if d.tahap <> 'tagihan' or coalesce((d.data ->> 'batasBayar')::bigint, 0) > 0 then return '{}'; end if;
      v_ganti := jsonb_build_object('batasBayar', bh.ms() + 30 * 60000);
    when 'bayar' then
      if d.tahap <> 'tagihan' or (coalesce((d.data ->> 'batasBayar')::bigint, 0) > 0 and bh.ms() >= (d.data ->> 'batasBayar')::bigint) then perform bh.gagal('Tagihan ini sudah tidak bisa dibayar.'); end if;
      if coalesce(p ->> 'bukti', '') = '' then perform bh.gagal('Unggah bukti pembayaran dulu.'); end if;
      v_ganti := jsonb_build_object('tahap', 'lunas', 'bukti', bh.wajib(p, 'bukti', 400), 'waktuBayar', bh.kini_teks(), 'batasBayar', 0);
      perform bh.kabari(a.id, 'Verifikasi Selesai', 'Pembayaran ' || (e ->> 'nama') || ' terverifikasi', 'Booth ' || d.booth || ' resmi milikmu. Tiket dan panduan sudah tersedia.', '/status/' || d.id);
      perform bh.kabari(d.org_id, 'Pembayaran', (d.data ->> 'usaha') || ' sudah membayar', 'Booth ' || d.booth || ' • ' || bh.rp((d.data ->> 'harga')::numeric) || ' lunas, tiket sudah terbit', '/eo/pendaftar/' || d.id, 'Pembayaran Masuk');
    when 'batal' then
      if d.tahap not in ('menunggu', 'tagihan', 'lunas') then perform bh.gagal('Pendaftaran ini sudah tidak bisa dibatalkan.'); end if;
      v_ganti := jsonb_build_object('tahap', 'batal', 'alasan', case when d.tahap = 'lunas' then 'Dibatalkan UMKM. Uang sewa tidak dikembalikan.' else 'Dibatalkan oleh UMKM.' end);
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

create function bh.aksi_eo(a public.bh_akun, p_aksi text, p jsonb) returns jsonb language plpgsql security definer set search_path = '' as $$
declare d public.bh_daftar; e public.bh_event; o jsonb; v_id text; v jsonb; r record; n int := 0; k text; v_alasan text;
  kunci_event constant text[] := array['nama','kategori','deskripsi','mulai','akhir','buka','tutupTgl','jam','venue','alamat','kota','daerah','gerbang','gambar','izin','sketsa','sk','pic','wa','booth','paket'];
begin
  select data into o from public.bh_org where id = a.org_id for update;
  if o is null then perform bh.gagal('Organisasi tidak ditemukan.'); end if;

  if p_aksi in ('terima', 'tolak', 'minta', 'batal_hadir') then
    select * into d from public.bh_daftar where id = p ->> 'id' and org_id = a.org_id for update;
    if not found then perform bh.gagal('Pendaftaran tidak ditemukan.'); end if;
    select * into e from public.bh_event where id = d.event_id;
    if p_aksi = 'batal_hadir' then
      update public.bh_daftar set data = jsonb_set(data, '{hadir}', coalesce(data -> 'hadir', '{}') - (p ->> 'hari')) where id = d.id;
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
        if d.tahap = 'lunas' then
          v_id := 'rf-' || d.id;
          insert into public.bh_refund (id, data) values (v_id, jsonb_build_object('id', v_id, 'eventId', e.id, 'orgId', a.org_id, 'akunId', d.akun_id, 'daftarId', d.id, 'event', e.data ->> 'nama', 'usaha', d.data ->> 'usaha', 'booth', d.booth, 'paket', d.data ->> 'paket', 'nominal', d.data -> 'harga',
            'rekening', coalesce(nullif(d.data ->> 'rekening', ''), 'Transfer ke ' || (d.data ->> 'hp')), 'selesai', false, 'tgl', '', 'bukti', '')) on conflict do nothing;
        end if;
        update public.bh_daftar set data = data || jsonb_build_object('tahap', 'eventBatal', 'alasan', v_alasan) where id = d.id;
        perform bh.kabari(d.akun_id, 'Event Dibatalkan', (e.data ->> 'nama') || ' dibatalkan panitia', case when d.tahap = 'lunas' then 'Uang ' || bh.rp((d.data ->> 'harga')::numeric) || ' dikembalikan 100%.' else v_alasan end, '/status/' || d.id);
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

create function bh.isi_contoh() returns void language plpgsql security definer set search_path = '' as $$
declare t text; ev text[]; og text[]; ak text[]; v_awal timestamptz := clock_timestamp();
begin
  select array_agg(id) into ev from bh.contoh where tabel = 'event';
  select array_agg(id) into og from bh.contoh where tabel = 'org';
  select array_agg(id) into ak from bh.contoh where tabel = 'akun';
  delete from public.bh_daftar where event_id = any(ev);
  delete from public.bh_kendala where event_id = any(ev);
  delete from public.bh_ulasan where event_id = any(ev) or event_id = '';
  delete from public.bh_pengumuman where event_id = any(ev);
  delete from public.bh_refund where event_id = any(ev) or org_id = any(og);
  delete from public.bh_fee where org_id = any(og);
  delete from public.bh_laporan where org_id = any(og);
  delete from public.bh_saran where org_id = any(og);
  delete from public.bh_catatan where org_id = any(og);
  delete from public.bh_notif where untuk = any(og) or untuk = any(ak) or untuk = 'pemilik';
  foreach t in array array['akun','org','event','daftar','kendala','ulasan','pengumuman','refund','fee','laporan','arsip','saran','notif','param'] loop
    execute format('insert into public.bh_%s (id, data, dibuat) select id, data, $1 - n * interval ''1 second'' from bh.contoh where tabel = %L on conflict (id) do update set data = excluded.data', t, t) using v_awal;
  end loop;
end $$;

create function bh.aksi_pemilik(a public.bh_akun, p_aksi text, p jsonb) returns jsonb language plpgsql security definer set search_path = '' as $$
declare v jsonb; s text := p ->> 'status'; c text := coalesce(left(p ->> 'alasan', 1000), '');
begin
  case p_aksi
    when 'putus_org' then
      if s not in ('terverifikasi', 'ditolak', 'dibekukan', 'menunggu') then perform bh.gagal('Status tidak dikenal.'); end if;
      update public.bh_org set data = data || jsonb_build_object('status', s, 'alasan', c) where id = p ->> 'id' returning data into v;
      if v is null then perform bh.gagal('Organisasi tidak ditemukan.'); end if;
      perform bh.kabari(v ->> 'id', 'Verifikasi', case s when 'terverifikasi' then 'Organisasi kamu terverifikasi' when 'ditolak' then 'Verifikasi ditolak' when 'dibekukan' then 'Akun panitia dibekukan' else 'Lengkapi data organisasi' end, case when c = '' then 'Kamu bisa mengajukan event.' else c end, '/eo/organisasi');
    when 'telepon' then
      update public.bh_org set data = data || jsonb_build_object('telepon', left(coalesce(p ->> 'isi', ''), 1000)) where id = p ->> 'id';
    when 'putus_event' then
      update public.bh_event set data = data || case when (p ->> 'setuju')::boolean then '{"status": "tayang", "alasanTolak": ""}'::jsonb else jsonb_build_object('status', 'ditolak', 'alasanTolak', c) end where id = p ->> 'id' and status = 'ditinjau' returning data into v;
      if v is null then perform bh.gagal('Event ini sudah diputuskan.'); end if;
      perform bh.kabari(v ->> 'orgId', 'Tinjau Event', (v ->> 'nama') || case when (p ->> 'setuju')::boolean then ' sudah tayang' else ' perlu diperbaiki' end, case when (p ->> 'setuju')::boolean then 'UMKM sudah bisa mendaftar.' else c end, '/eo/event/' || (v ->> 'id') || '/status');
    when 'putus_fee' then
      if s not in ('Lunas', 'Belum Dibayar') then perform bh.gagal('Status tidak dikenal.'); end if;
      update public.bh_fee set data = data || jsonb_build_object('status', s) where id = p ->> 'id' and data ->> 'status' <> 'Lunas' returning data into v;
      if v is null then perform bh.gagal('Tagihan ini sudah lunas.'); end if;
      perform bh.kabari(v ->> 'orgId', 'Fee', case s when 'Lunas' then 'Fee ' || (v ->> 'event') || ' lunas' else 'Bukti fee ditolak' end, case s when 'Lunas' then bh.rp((v ->> 'fee')::numeric) else 'Unggah ulang bukti transfer ' || (v ->> 'event') || '.' end, '/eo/fee');
    when 'laporan' then
      if s not in ('Baru', 'Diproses', 'Selesai') then perform bh.gagal('Status tidak dikenal.'); end if;
      c := left(coalesce(p ->> 'catatan', ''), 2000);
      update public.bh_laporan set data = data || jsonb_build_object('status', s, 'riwayat', jsonb_build_array(left(bh.tgl(bh.kini()), 6) || ', ' || replace(bh.jam(), ':', '.') || ' — ' || case when c = '' then 'Status menjadi ' || s || '.' else c end) || coalesce(data -> 'riwayat', '[]'))
        || case when c = '' then '{}'::jsonb else jsonb_build_object('hasil', c) end || case when s = 'Selesai' then jsonb_build_object('selesai', bh.tgl(bh.kini())) else '{}'::jsonb end where id = p ->> 'id' returning data into v;
      if v is null then perform bh.gagal('Laporan tidak ditemukan.'); end if;
      if s = 'Selesai' then perform bh.kabari(v ->> 'akunId', 'Kendala', 'Laporanmu sudah ditangani BoothHub', c, '/notifikasi'); end if;
    when 'kabari' then
      perform bh.kabari(p ->> 'orgId', 'BoothHub', bh.wajib(p, 'judul', 200), bh.wajib(p, 'isi'), '/eo/notifikasi', 'Pesan BoothHub');
    when 'param' then
      v := bh.ambil(p, array['fee','feeBaru','feeBerlaku','minEvent','jam','q1','q2','q3','q4','saranMati','riwayat']);
      if (v ->> 'fee')::numeric not between 5 and 60 or (coalesce((v ->> 'feeBaru')::numeric, 0) <> 0 and (v ->> 'feeBaru')::numeric not between 5 and 60) then perform bh.gagal('Fee antara 5% dan 60%.'); end if;
      update public.bh_param set data = data || v where id = 'param';
    when 'fase' then
      if p ->> 'fase' not in ('sebelum', 'hariH', 'selesai', 'asli') then perform bh.gagal('Hari contoh tidak dikenal.'); end if;
      update public.bh_param set data = data || jsonb_build_object('fase', p ->> 'fase') where id = 'param';
      perform bh.periksa();
    when 'contoh' then perform bh.isi_contoh();
    else perform bh.gagal('Aksi tidak dikenal.');
  end case;
  return '{}';
end $$;

/* Satu-satunya pintu untuk mengubah data dari aplikasi. */
create function public.bh_aksi(p_aksi text, p jsonb default '{}') returns jsonb language plpgsql security definer set search_path = '' as $$
declare a public.bh_akun := bh.saya(); v jsonb; v_hp text;
begin
  if length(p::text) > 200000 or p::text like '%"data:%' then perform bh.gagal('Data terlalu besar.'); end if;
  case p_aksi
    when 'saya' then return jsonb_build_object('id', a.id);
    when 'periksa' then perform bh.periksa(); return '{}';
    when 'baca' then
      update public.bh_notif set data = data || '{"baca": true}' where (p ->> 'id' is null or id = p ->> 'id') and not (data ->> 'baca')::boolean and untuk = case a.peran when 'umkm' then a.id when 'eo' then a.org_id else 'pemilik' end;
      return '{}';
    when 'ubah_akun' then
      v := bh.ambil(p, array['nama','hp','foto','nik','alamat','jabatan','kota','setelan','usaha','tersimpan']);
      if v ? 'nama' then perform bh.wajib(v, 'nama', 100); end if;
      if v ? 'hp' then
        v_hp := regexp_replace(regexp_replace(v ->> 'hp', '[^0-9]', '', 'g'), '^62', '0');
        if v_hp !~ '^08[0-9]{8,12}$' then perform bh.gagal('Nomor WhatsApp harus diawali 08 dan berisi 10–14 angka.'); end if;
        if v_hp <> coalesce(a.data ->> 'hp', '') then
          if exists (select 1 from public.users where phone = v_hp and auth_id <> auth.uid()) then perform bh.gagal('Nomor WhatsApp ini dipakai akun lain.'); end if;
          update public.users set phone = v_hp where auth_id = auth.uid();
        end if;
        v := v || jsonb_build_object('hp', v_hp);
      end if;
      update public.bh_akun set data = data || v where id = a.id;
      return '{}';
    else
      return case a.peran when 'umkm' then bh.aksi_umkm(a, p_aksi, p) when 'eo' then bh.aksi_eo(a, p_aksi, p) else bh.aksi_pemilik(a, p_aksi, p) end;
  end case;
exception when unique_violation then
  perform bh.gagal('Booth ini baru saja diambil. Pilih booth lain.');
end $$;

-- ───────── Foto ─────────
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('bh-foto', 'bh-foto', true, 5242880, array['image/jpeg','image/png','image/webp']),
  ('bh-berkas', 'bh-berkas', false, 5242880, array['image/jpeg','image/png','image/webp']);

/* Berkas pribadi (bukti bayar, izin, kendala) hanya terlihat oleh pihak yang terkait. */
create function bh.boleh_lihat(p_nama text) returns boolean language plpgsql stable security definer set search_path = '' as $$
declare s text := 'berkas:' || p_nama; v_id text := bh.id(); v_org text := bh.org();
begin
  if split_part(p_nama, '/', 1) = auth.uid()::text or bh.peran() = 'pemilik' then return true; end if;
  if v_id is null then return false; end if;
  return exists (select 1 from public.bh_daftar where (akun_id = v_id or org_id = v_org) and data ->> 'bukti' = s)
    or exists (select 1 from public.bh_refund where (akun_id = v_id or org_id = v_org) and data ->> 'bukti' = s)
    or exists (select 1 from public.bh_kendala where (akun_id = v_id or org_id = v_org) and data -> 'foto' ? s)
    or exists (select 1 from public.bh_event where org_id = v_org and data ->> 'izin' = s);
end $$;
create policy "bh unggah ke folder sendiri" on storage.objects for insert to authenticated with check (bucket_id in ('bh-foto', 'bh-berkas') and split_part(name, '/', 1) = (select auth.uid())::text);
create policy "bh lihat berkas yang berhak" on storage.objects for select to authenticated using (bucket_id = 'bh-berkas' and bh.boleh_lihat(name));

-- ───────── Hak pakai fungsi ─────────
revoke all on all functions in schema bh from public, anon, authenticated;
grant execute on function bh.id(), bh.peran(), bh.org() to anon, authenticated;
grant execute on function bh.boleh_lihat(text) to authenticated;
revoke all on function public.bh_aksi(text, jsonb) from public, anon;
grant execute on function public.bh_aksi(text, jsonb) to authenticated;
