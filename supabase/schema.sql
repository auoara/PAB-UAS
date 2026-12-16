-- =====================================================================
--  PORTAL WARGA - Skema Database (Supabase / PostgreSQL)
-- =====================================================================

-- ---------- 1. TABEL ----------

create table if not exists public.warga (
  id              uuid primary key references auth.users(id) on delete cascade,
  nik             text,
  nama_lengkap    text not null,
  email           text not null,
  no_hp           text,
  alamat          text,
  jumlah_anggota  int  not null default 1,
  role            text not null default 'warga' check (role in ('warga','admin')),
  created_at      timestamptz not null default now()
);

create table if not exists public.anggota_keluarga (
  id               bigint generated always as identity primary key,
  warga_id         uuid not null references public.warga(id) on delete cascade,
  nama_lengkap     text not null,
  nik              text,
  status_hubungan  text not null default 'Anak',
  jenis_kelamin    text not null default 'Laki-laki',
  created_at       timestamptz not null default now()
);

create table if not exists public.inventaris (
  id              bigint generated always as identity primary key,
  nama_barang     text not null,
  deskripsi       text,
  total_stok      int  not null default 1 check (total_stok >= 0),
  stok_tersedia   int  not null default 1 check (stok_tersedia >= 0),
  foto_url        text,
  created_at      timestamptz not null default now()
);

create table if not exists public.peminjaman (
  id              bigint generated always as identity primary key,
  warga_id        uuid   not null references public.warga(id) on delete cascade,
  inventaris_id   bigint not null references public.inventaris(id),
  jumlah_pinjam   int    not null check (jumlah_pinjam > 0),
  tanggal_pinjam  date   not null,
  tanggal_kembali date   not null,
  keperluan       text,
  status          text   not null default 'Menunggu'
                  check (status in ('Menunggu','Diterima','Ditolak','Selesai')),
  created_at      timestamptz not null default now(),
  check (tanggal_kembali >= tanggal_pinjam)
);

create table if not exists public.tagihan_iuran (
  id            bigint generated always as identity primary key,
  periode       text not null,                -- contoh: 'Desember 2026'
  nominal       int  not null check (nominal > 0),
  jatuh_tempo   date not null,
  created_at    timestamptz not null default now()
);

create table if not exists public.pembayaran_iuran (
  id                  bigint generated always as identity primary key,
  warga_id            uuid   not null references public.warga(id) on delete cascade,
  tagihan_id          bigint not null references public.tagihan_iuran(id) on delete cascade,
  nominal             int    not null check (nominal > 0),
  bukti_url           text,
  status              text   not null default 'Menunggu'
                      check (status in ('Menunggu','Terverifikasi','Ditolak')),
  catatan             text,
  diverifikasi_oleh   uuid,                   -- sengaja tanpa FK (hindari ambiguitas relasi)
  created_at          timestamptz not null default now()
);
-- satu warga hanya boleh punya 1 pembayaran aktif per tagihan (yang ditolak boleh kirim ulang)
create unique index if not exists uq_pembayaran_aktif
  on public.pembayaran_iuran (warga_id, tagihan_id) where status <> 'Ditolak';

create table if not exists public.kas (
  id              bigint generated always as identity primary key,
  tipe            text    not null check (tipe in ('masuk','keluar')),
  kategori        text    not null,
  deskripsi       text,
  nominal         numeric not null check (nominal > 0),
  tanggal         date    not null default current_date,
  bukti_url       text,
  pembayaran_id   bigint references public.pembayaran_iuran(id) on delete set null,
  dicatat_oleh    uuid,
  created_at      timestamptz not null default now()
);

create table if not exists public.pengaduan (
  id          bigint generated always as identity primary key,
  warga_id    uuid not null references public.warga(id) on delete cascade,
  judul       text not null,
  kategori    text not null default 'Lainnya',
  deskripsi   text not null,
  foto_url    text,
  status      text not null default 'Menunggu'
              check (status in ('Menunggu','Diproses','Selesai','Ditolak')),
  tanggapan   text,
  created_at  timestamptz not null default now()
);

create table if not exists public.dokumen_warga (
  id          bigint generated always as identity primary key,
  warga_id    uuid not null references public.warga(id) on delete cascade,
  jenis       text not null,                  -- KK, KTP, Akta, Surat Pengantar, Lainnya
  file_url    text not null,
  status      text not null default 'Menunggu' check (status in ('Menunggu','Valid','Ditolak')),
  catatan     text,
  created_at  timestamptz not null default now()
);

create table if not exists public.agenda_kegiatan (
  id              bigint generated always as identity primary key,
  nama_kegiatan   text not null,
  tanggal         date not null,
  jam             text,
  lokasi          text,
  deskripsi       text,
  status          text not null default 'Terjadwal',
  created_at      timestamptz not null default now()
);

-- ---------- 2. FUNGSI & TRIGGER ----------

-- Cek apakah user yang login adalah admin
create or replace function public.is_admin() returns boolean
language sql security definer stable set search_path = public as $$
  select exists (select 1 from public.warga where id = auth.uid() and role = 'admin');
$$;

-- Saat user baru mendaftar (auth.users) -> otomatis dibuatkan profil warga + anggota 'Kepala Keluarga'
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  v_nama text := coalesce(new.raw_user_meta_data->>'nama_lengkap', split_part(new.email, '@', 1));
begin
  insert into public.warga (id, nik, nama_lengkap, email, no_hp, alamat)
  values (new.id, new.raw_user_meta_data->>'nik', v_nama, new.email,
          new.raw_user_meta_data->>'no_hp', new.raw_user_meta_data->>'alamat');

  insert into public.anggota_keluarga (warga_id, nama_lengkap, nik, status_hubungan, jenis_kelamin)
  values (new.id, v_nama, new.raw_user_meta_data->>'nik', 'Kepala Keluarga', 'Laki-laki');
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Warga biasa tidak boleh mengubah role-nya sendiri
create or replace function public.cegah_ubah_role() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.role is distinct from old.role and auth.uid() is not null and not public.is_admin() then
    raise exception 'Tidak berhak mengubah role';
  end if;
  return new;
end $$;

drop trigger if exists trg_cegah_ubah_role on public.warga;
create trigger trg_cegah_ubah_role before update on public.warga
  for each row execute function public.cegah_ubah_role();

-- jumlah_anggota di tabel warga otomatis mengikuti isi anggota_keluarga
create or replace function public.hitung_anggota() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_id uuid := coalesce(new.warga_id, old.warga_id);
begin
  update public.warga
     set jumlah_anggota = greatest(1, (select count(*) from public.anggota_keluarga where warga_id = v_id))
   where id = v_id;
  return null;
end $$;

drop trigger if exists trg_hitung_anggota on public.anggota_keluarga;
create trigger trg_hitung_anggota after insert or delete on public.anggota_keluarga
  for each row execute function public.hitung_anggota();

-- Stok inventaris berkurang saat peminjaman Diterima, kembali saat Selesai
create or replace function public.peminjaman_stok() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if old.status = 'Menunggu' and new.status = 'Diterima' then
    update public.inventaris set stok_tersedia = stok_tersedia - new.jumlah_pinjam
     where id = new.inventaris_id and stok_tersedia >= new.jumlah_pinjam;
    if not found then
      raise exception 'Stok tidak mencukupi untuk menyetujui peminjaman ini';
    end if;
  elsif old.status = 'Diterima' and new.status = 'Selesai' then
    update public.inventaris set stok_tersedia = least(total_stok, stok_tersedia + new.jumlah_pinjam)
     where id = new.inventaris_id;
  end if;
  return new;
end $$;

drop trigger if exists trg_peminjaman_stok on public.peminjaman;
create trigger trg_peminjaman_stok before update on public.peminjaman
  for each row execute function public.peminjaman_stok();

-- Iuran terverifikasi -> otomatis tercatat sebagai pemasukan kas
create or replace function public.pembayaran_ke_kas() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'Terverifikasi' and old.status is distinct from 'Terverifikasi' then
    insert into public.kas (tipe, kategori, deskripsi, nominal, bukti_url, pembayaran_id, dicatat_oleh)
    select 'masuk', 'Iuran', 'Iuran ' || t.periode || ' - ' || w.nama_lengkap,
           new.nominal, new.bukti_url, new.id, auth.uid()
      from public.tagihan_iuran t, public.warga w
     where t.id = new.tagihan_id and w.id = new.warga_id;
  end if;
  return new;
end $$;

drop trigger if exists trg_pembayaran_ke_kas on public.pembayaran_iuran;
create trigger trg_pembayaran_ke_kas after update on public.pembayaran_iuran
  for each row execute function public.pembayaran_ke_kas();

-- Ringkasan saldo kas (bisa dibaca semua warga, tanpa membuka detail transaksi)
create or replace function public.ringkasan_kas() returns json
language sql security definer stable set search_path = public as $$
  select json_build_object(
    'saldo', coalesce(sum(case when tipe = 'masuk' then nominal else -nominal end), 0),
    'masuk_bulan_ini', coalesce(sum(case when tipe = 'masuk'
         and date_trunc('month', tanggal) = date_trunc('month', current_date) then nominal end), 0),
    'keluar_bulan_ini', coalesce(sum(case when tipe = 'keluar'
         and date_trunc('month', tanggal) = date_trunc('month', current_date) then nominal end), 0)
  ) from public.kas;
$$;
revoke execute on function public.ringkasan_kas() from public, anon;
grant  execute on function public.ringkasan_kas() to authenticated;

-- ---------- 3. ROW LEVEL SECURITY ----------

alter table public.warga             enable row level security;
alter table public.anggota_keluarga  enable row level security;
alter table public.inventaris        enable row level security;
alter table public.peminjaman        enable row level security;
alter table public.tagihan_iuran     enable row level security;
alter table public.pembayaran_iuran  enable row level security;
alter table public.kas               enable row level security;
alter table public.pengaduan         enable row level security;
alter table public.dokumen_warga     enable row level security;
alter table public.agenda_kegiatan   enable row level security;

-- warga
create policy warga_select on public.warga for select to authenticated
  using (id = auth.uid() or public.is_admin());
create policy warga_update on public.warga for update to authenticated
  using (id = auth.uid() or public.is_admin()) with check (id = auth.uid() or public.is_admin());

-- anggota_keluarga
create policy anggota_select on public.anggota_keluarga for select to authenticated
  using (warga_id = auth.uid() or public.is_admin());
create policy anggota_insert on public.anggota_keluarga for insert to authenticated
  with check (warga_id = auth.uid() or public.is_admin());
create policy anggota_update on public.anggota_keluarga for update to authenticated
  using (warga_id = auth.uid() or public.is_admin());
create policy anggota_delete on public.anggota_keluarga for delete to authenticated
  using (warga_id = auth.uid() or public.is_admin());

-- inventaris
create policy inventaris_select on public.inventaris for select to authenticated using (true);
create policy inventaris_admin  on public.inventaris for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- peminjaman
create policy pinjam_select on public.peminjaman for select to authenticated
  using (warga_id = auth.uid() or public.is_admin());
create policy pinjam_insert on public.peminjaman for insert to authenticated
  with check (warga_id = auth.uid() and status = 'Menunggu');
create policy pinjam_update on public.peminjaman for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- tagihan_iuran
create policy tagihan_select on public.tagihan_iuran for select to authenticated using (true);
create policy tagihan_admin  on public.tagihan_iuran for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- pembayaran_iuran
create policy bayar_select on public.pembayaran_iuran for select to authenticated
  using (warga_id = auth.uid() or public.is_admin());
create policy bayar_insert on public.pembayaran_iuran for insert to authenticated
  with check (warga_id = auth.uid() and status = 'Menunggu');
create policy bayar_update on public.pembayaran_iuran for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- kas (transparan: semua warga boleh melihat, hanya admin yang menulis)
create policy kas_select on public.kas for select to authenticated using (true);
create policy kas_admin  on public.kas for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- pengaduan
create policy aduan_select on public.pengaduan for select to authenticated
  using (warga_id = auth.uid() or public.is_admin());
create policy aduan_insert on public.pengaduan for insert to authenticated
  with check (warga_id = auth.uid() and status = 'Menunggu');
create policy aduan_update on public.pengaduan for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- dokumen_warga
create policy dok_select on public.dokumen_warga for select to authenticated
  using (warga_id = auth.uid() or public.is_admin());
create policy dok_insert on public.dokumen_warga for insert to authenticated
  with check (warga_id = auth.uid() and status = 'Menunggu');
create policy dok_update on public.dokumen_warga for update to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy dok_delete on public.dokumen_warga for delete to authenticated
  using (public.is_admin() or (warga_id = auth.uid() and status = 'Menunggu'));

-- agenda_kegiatan
create policy agenda_select on public.agenda_kegiatan for select to authenticated using (true);
create policy agenda_admin  on public.agenda_kegiatan for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- ---------- 4. STORAGE (bukti transfer, foto pengaduan, dokumen) ----------

insert into storage.buckets (id, name, public) values ('berkas', 'berkas', true)
on conflict (id) do nothing;

create policy "berkas_read" on storage.objects for select
  using (bucket_id = 'berkas');
create policy "berkas_upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'berkas' and (storage.foldername(name))[1] = auth.uid()::text);

-- ---------- 5. DATA AWAL (contoh) ----------

insert into public.inventaris (nama_barang, deskripsi, total_stok, stok_tersedia) values
  ('Kursi Lipat',     'Kursi lipat untuk acara warga', 40, 40),
  ('Meja Panjang',    'Meja panjang untuk hajatan',    10, 10),
  ('Tenda',           'Tenda 4x6 meter',                2,  2),
  ('Pengeras Suara',  'Speaker + mic wireless',         2,  2);

insert into public.tagihan_iuran (periode, nominal, jatuh_tempo) values
  ('Desember 2026', 15000, '2026-12-10');

insert into public.agenda_kegiatan (nama_kegiatan, tanggal, jam, lokasi, deskripsi) values
  ('Kerja Bakti Lingkungan', '2026-12-06', '07.00', 'Pos RT',  'Bersih-bersih selokan dan jalan lingkungan'),
  ('Rapat Warga Bulanan',    '2026-12-12', '19.30', 'Balai RW', 'Evaluasi iuran dan agenda akhir tahun'),
  ('Ronda Malam Bersama',    '2026-12-20', '21.00', 'Pos Ronda', 'Jadwal ronda gabungan');

