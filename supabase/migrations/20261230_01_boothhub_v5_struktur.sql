-- BoothHub v5: tabel baru (awalan bh_) untuk alur terbaru.
-- Tabel lama tidak diubah dan tidak dihapus.
-- Aplikasi hanya boleh MEMBACA tabel sesuai aturan (RLS). Semua perubahan
-- lewat satu fungsi, public.bh_aksi, yang memeriksa peran dan aturan alur.

create schema if not exists bh;
revoke all on schema bh from public;
grant usage on schema bh to anon, authenticated;

create table public.bh_akun (
  id text primary key,
  uid uuid unique references auth.users(id) on delete set null,
  data jsonb not null,
  peran text generated always as (data ->> 'peran') stored,
  org_id text generated always as (data ->> 'orgId') stored,
  dibuat timestamptz not null default clock_timestamp(),
  diubah timestamptz not null default clock_timestamp()
);
create table public.bh_org (id text primary key, data jsonb not null, dibuat timestamptz not null default clock_timestamp(), diubah timestamptz not null default clock_timestamp());
create table public.bh_event (
  id text primary key, data jsonb not null,
  org_id text generated always as (data ->> 'orgId') stored,
  status text generated always as (data ->> 'status') stored,
  dibuat timestamptz not null default clock_timestamp(), diubah timestamptz not null default clock_timestamp()
);
create table public.bh_daftar (
  id text primary key, data jsonb not null,
  event_id text generated always as (data ->> 'eventId') stored,
  org_id text generated always as (data ->> 'orgId') stored,
  akun_id text generated always as (data ->> 'akunId') stored,
  booth text generated always as (data ->> 'booth') stored,
  tahap text generated always as (data ->> 'tahap') stored,
  dibuat timestamptz not null default clock_timestamp(), diubah timestamptz not null default clock_timestamp()
);
-- Satu booth hanya bisa dipegang satu pendaftaran aktif, walau dua UMKM menekan bersamaan.
create unique index bh_daftar_booth_aktif on public.bh_daftar (event_id, booth) where tahap in ('menunggu', 'tagihan', 'lunas', 'selesai');
create index bh_daftar_org on public.bh_daftar (org_id);
create index bh_daftar_akun on public.bh_daftar (akun_id);

do $$
declare t text;
begin
  foreach t in array array['kendala', 'refund', 'ulasan', 'pengumuman'] loop
    execute format('create table public.bh_%s (id text primary key, data jsonb not null,
      event_id text generated always as (data ->> ''eventId'') stored, org_id text generated always as (data ->> ''orgId'') stored,
      akun_id text generated always as (data ->> ''akunId'') stored,
      dibuat timestamptz not null default clock_timestamp(), diubah timestamptz not null default clock_timestamp())', t);
    execute format('create index on public.bh_%s (org_id)', t);
    execute format('create index on public.bh_%s (event_id)', t);
  end loop;
  foreach t in array array['fee', 'laporan', 'arsip', 'saran', 'catatan'] loop
    execute format('create table public.bh_%s (id text primary key, data jsonb not null, org_id text generated always as (data ->> ''orgId'') stored,
      dibuat timestamptz not null default clock_timestamp(), diubah timestamptz not null default clock_timestamp())', t);
    execute format('create index on public.bh_%s (org_id)', t);
  end loop;
end $$;
create table public.bh_notif (
  id text primary key, data jsonb not null, untuk text generated always as (data ->> 'untuk') stored,
  dibuat timestamptz not null default clock_timestamp(), diubah timestamptz not null default clock_timestamp()
);
create index bh_notif_untuk on public.bh_notif (untuk, dibuat desc);
create table public.bh_param (id text primary key, data jsonb not null, dibuat timestamptz not null default clock_timestamp(), diubah timestamptz not null default clock_timestamp());

-- Data contoh, dipakai saat pengisian awal dan "Kembalikan data contoh".
create table bh.contoh (tabel text not null, id text not null, n int not null, data jsonb not null, primary key (tabel, id));
alter table bh.contoh enable row level security;
create sequence bh.nomor start 211;

-- ───────── Siapa yang sedang masuk ─────────
create function bh.id() returns text language sql stable security definer set search_path = '' as $$ select id from public.bh_akun where uid = (select auth.uid()) $$;
create function bh.peran() returns text language sql stable security definer set search_path = '' as $$ select peran from public.bh_akun where uid = (select auth.uid()) $$;
create function bh.org() returns text language sql stable security definer set search_path = '' as $$ select org_id from public.bh_akun where uid = (select auth.uid()) $$;

-- ───────── Aturan baca ─────────
do $$
declare t text; p text;
  milik constant text := '(select bh.peran()) = ''pemilik''';
  org constant text := 'org_id = (select bh.org())';
  akun constant text := 'akun_id = (select bh.id())';
begin
  for t, p in values
    ('akun', 'uid = (select auth.uid()) or ' || milik),
    ('org', 'id = (select bh.org()) or ' || milik),
    ('event', 'status in (''tayang'', ''batal'') or ' || org || ' or ' || milik),
    ('daftar', akun || ' or ' || org || ' or ' || milik),
    ('kendala', akun || ' or ' || org || ' or ' || milik),
    ('refund', akun || ' or ' || org || ' or ' || milik),
    ('ulasan', 'true'),
    ('pengumuman', org || ' or ' || milik),
    ('fee', org || ' or ' || milik),
    ('laporan', milik),
    ('arsip', org || ' or ' || milik),
    ('saran', org || ' or ' || milik),
    ('catatan', org || ' or ' || milik),
    ('notif', 'untuk = (select bh.id()) or untuk = (select bh.org()) or (untuk = ''pemilik'' and ' || milik || ')'),
    ('param', 'true')
  loop
    execute format('alter table public.bh_%s enable row level security', t);
    execute format('revoke all on public.bh_%s from anon, authenticated', t);
    execute format('grant select on public.bh_%s to anon, authenticated', t);
    execute format('create policy "baca sesuai peran" on public.bh_%s for select to anon, authenticated using (%s)', t, p);
    execute format('alter publication supabase_realtime add table public.bh_%s', t);
  end loop;
end $$;

-- ───────── Waktu berubah ─────────
create function bh.sentuh() returns trigger language plpgsql set search_path = '' as $$ begin new.diubah := clock_timestamp(); return new; end $$;
do $$
declare t text;
begin
  foreach t in array array['akun','org','event','daftar','kendala','refund','ulasan','pengumuman','fee','laporan','arsip','saran','catatan','notif','param'] loop
    execute format('create trigger sentuh before update on public.bh_%s for each row execute function bh.sentuh()', t);
    execute format('create index on public.bh_%s (diubah)', t);
  end loop;
end $$;

-- Denah untuk semua orang: hanya kode booth dan statusnya, tanpa data pendaftar.
create function bh.hitung_isi() returns trigger language plpgsql security definer set search_path = '' as $$
declare v_ev text := coalesce(new.event_id, old.event_id); v jsonb;
begin
  select jsonb_build_object(
    'isi', coalesce(jsonb_object_agg(booth, case when tahap in ('lunas', 'selesai') then 'terisi' else 'ditahan' end) filter (where tahap in ('menunggu', 'tagihan', 'lunas', 'selesai')), '{}'::jsonb),
    'ikut', coalesce(bool_or(tahap in ('lunas', 'selesai') and coalesce(akun_id, '') <> ''), false))
  into v from public.bh_daftar where event_id = v_ev;
  update public.bh_event set data = data || v where id = v_ev and (data -> 'isi', data -> 'ikut') is distinct from (v -> 'isi', v -> 'ikut');
  return null;
end $$;
create trigger hitung_isi after insert or update or delete on public.bh_daftar for each row execute function bh.hitung_isi();
