-- ============================================================
-- DATA DEMO PORTAL WARGA
-- Password semua akun demo: Warga12345
-- Akun demo (ganti domain jika mau):
--   budi.santoso@portalwarga.test   (warga)
--   siti.rahayu@portalwarga.test    (warga)
--   agus.wijaya@portalwarga.test    (warga)
--   dewi.lestari@portalwarga.test   (warga)
--   rudi.hartono@portalwarga.test   (admin / Ketua RT)
-- ============================================================

create extension if not exists pgcrypto;

-- ---------- 1. Akun ----------
do $$
declare
  r record;
  v_id uuid;
begin
  for r in select * from (values
    ('budi.santoso@portalwarga.test','Budi Santoso','3374010101850001','081234567801','Jl. Melati No. 12'),
    ('siti.rahayu@portalwarga.test','Siti Rahayu','3374014502880002','081234567802','Jl. Melati No. 15'),
    ('agus.wijaya@portalwarga.test','Agus Wijaya','3374011206800003','081234567803','Jl. Kenanga No. 3'),
    ('dewi.lestari@portalwarga.test','Dewi Lestari','3374015509920004','081234567804','Jl. Kenanga No. 8'),
    ('rudi.hartono@portalwarga.test','Rudi Hartono','3374010803750005','081234567805','Jl. Mawar No. 1')
  ) as t(email,nama,nik,hp,alamat)
  loop
    if exists (select 1 from auth.users where email = r.email) then continue; end if;
    v_id := gen_random_uuid();
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
      confirmation_token, recovery_token, email_change, email_change_token_new)
    values (
      '00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated',
      r.email, crypt('Warga12345', gen_salt('bf')), now(),
      '{"provider":"email","providers":["email"]}'::jsonb,
      jsonb_build_object('nama_lengkap', r.nama, 'nik', r.nik, 'no_hp', r.hp, 'alamat', r.alamat),
      now(), now(), '', '', '', '');
    insert into auth.identities (id, user_id, identity_data, provider, provider_id,
                                 last_sign_in_at, created_at, updated_at)
    values (gen_random_uuid(), v_id,
            jsonb_build_object('sub', v_id::text, 'email', r.email, 'email_verified', true),
            'email', v_id::text, now(), now(), now());
  end loop;
end $$;

-- Jadikan Rudi Hartono admin
update public.warga set role = 'admin' where email = 'rudi.hartono@portalwarga.test';

-- ---------- 2. Anggota keluarga ----------
-- (Kepala keluarga sudah dibuat otomatis oleh trigger)
insert into public.anggota_keluarga (warga_id, nama_lengkap, nik, status_hubungan, jenis_kelamin)
select w.id, x.nama, x.nik, x.hub, x.jk
from (values
  ('budi.santoso@portalwarga.test','Ani Marlina','3374015004870006','Istri','Perempuan'),
  ('budi.santoso@portalwarga.test','Dimas Santoso','3374010202150007','Anak','Laki-laki'),
  ('siti.rahayu@portalwarga.test','Hendra Pratama','3374011010850008','Suami','Laki-laki'),
  ('siti.rahayu@portalwarga.test','Putri Ayu Rahayu','3374014307180009','Anak','Perempuan'),
  ('agus.wijaya@portalwarga.test','Lestari Wijaya','3374014811820010','Istri','Perempuan'),
  ('dewi.lestari@portalwarga.test','Bagas Nugroho','3374010505900011','Suami','Laki-laki')
) as x(email,nama,nik,hub,jk)
join public.warga w on w.email = x.email
where not exists (select 1 from public.anggota_keluarga a where a.warga_id = w.id and a.nama_lengkap = x.nama);

-- Pastikan jenis kelamin kepala keluarga perempuan sesuai nama
update public.anggota_keluarga set jenis_kelamin = 'Perempuan'
 where status_hubungan = 'Kepala Keluarga'
   and warga_id in (select id from public.warga
                    where email in ('siti.rahayu@portalwarga.test','dewi.lestari@portalwarga.test'));

-- ---------- 3. Tagihan iuran ----------
insert into public.tagihan_iuran (periode, nominal, jatuh_tempo)
select 'November 2026', 15000, date '2026-11-10'
where not exists (select 1 from public.tagihan_iuran where periode = 'November 2026');

insert into public.tagihan_iuran (periode, nominal, jatuh_tempo)
select 'Desember 2026', 15000, date '2026-12-10'
where not exists (select 1 from public.tagihan_iuran where periode = 'Desember 2026');

-- ---------- 4. Pembayaran iuran ----------
-- Dimasukkan sebagai 'Menunggu', lalu diverifikasi -> trigger otomatis menambah kas
insert into public.pembayaran_iuran (warga_id, tagihan_id, nominal, status, catatan)
select w.id, t.id, 15000, 'Menunggu', null
from (values
  ('budi.santoso@portalwarga.test','November 2026'),
  ('siti.rahayu@portalwarga.test','November 2026'),
  ('agus.wijaya@portalwarga.test','November 2026'),
  ('dewi.lestari@portalwarga.test','November 2026'),
  ('budi.santoso@portalwarga.test','Desember 2026'),
  ('siti.rahayu@portalwarga.test','Desember 2026'),
  ('agus.wijaya@portalwarga.test','Desember 2026')
) as x(email,periode)
join public.warga w on w.email = x.email
join public.tagihan_iuran t on t.periode = x.periode
where not exists (select 1 from public.pembayaran_iuran p where p.warga_id = w.id and p.tagihan_id = t.id);

-- Verifikasi semua November + Budi & Siti Desember (Agus Desember dibiarkan 'Menunggu')
update public.pembayaran_iuran p set status = 'Terverifikasi'
from public.warga w, public.tagihan_iuran t
where p.warga_id = w.id and p.tagihan_id = t.id and p.status = 'Menunggu'
  and ( t.periode = 'November 2026'
        or (t.periode = 'Desember 2026' and w.email in
            ('budi.santoso@portalwarga.test','siti.rahayu@portalwarga.test')) );

-- ---------- 5. Kas: pengeluaran manual ----------
insert into public.kas (tipe, kategori, deskripsi, nominal, tanggal)
select * from (values
  ('keluar','Kebersihan','Gaji petugas kebersihan November', 150000::numeric, date '2026-11-28'),
  ('keluar','Keamanan','Iuran satpam / ronda November',       100000::numeric, date '2026-11-30'),
  ('keluar','Perawatan','Ganti lampu jalan gang Melati',       45000::numeric, date '2026-12-03'),
  ('masuk','Donasi','Sumbangan warga untuk kegiatan 17-an',   200000::numeric, date '2026-12-05')
) as v(tipe,kategori,deskripsi,nominal,tanggal)
where not exists (select 1 from public.kas k where k.deskripsi = v.deskripsi);

-- ---------- 6. Peminjaman ----------
insert into public.peminjaman (warga_id, inventaris_id, jumlah_pinjam, tanggal_pinjam, tanggal_kembali, keperluan, status)
select w.id, i.id, x.jml, x.tgl1, x.tgl2, x.kep, 'Menunggu'
from (values
  ('budi.santoso@portalwarga.test','Kursi Lipat',20, date '2026-12-18', date '2026-12-19','Acara syukuran keluarga'),
  ('siti.rahayu@portalwarga.test','Tenda',1, date '2026-12-20', date '2026-12-21','Arisan RT'),
  ('agus.wijaya@portalwarga.test','Meja Panjang',4, date '2026-12-12', date '2026-12-13','Hajatan pernikahan saudara'),
  ('dewi.lestari@portalwarga.test','Pengeras Suara',1, date '2026-12-05', date '2026-12-06','Pengajian ibu-ibu'),
  ('dewi.lestari@portalwarga.test','Kursi Lipat',50, date '2026-12-24', date '2026-12-25','Acara Natal lingkungan')
) as x(email,barang,jml,tgl1,tgl2,kep)
join public.warga w on w.email = x.email
join public.inventaris i on i.nama_barang ilike x.barang || '%'
where not exists (select 1 from public.peminjaman p
                  where p.warga_id = w.id and p.inventaris_id = i.id and p.tanggal_pinjam = x.tgl1);

-- Agus: Diterima (stok berkurang lewat trigger); Dewi pengeras suara: Diterima lalu Selesai
update public.peminjaman set status = 'Diterima'
 where keperluan in ('Hajatan pernikahan saudara','Pengajian ibu-ibu') and status = 'Menunggu';
update public.peminjaman set status = 'Selesai'
 where keperluan = 'Pengajian ibu-ibu' and status = 'Diterima';
-- Dewi kursi 50 > stok 40: ditolak (contoh status Ditolak)
update public.peminjaman set status = 'Ditolak'
 where keperluan = 'Acara Natal lingkungan' and status = 'Menunggu';

-- ---------- 7. Pengaduan ----------
insert into public.pengaduan (warga_id, judul, kategori, deskripsi, status, tanggapan)
select w.id, x.judul, x.kat, x.des, x.st, x.tg
from (values
  ('budi.santoso@portalwarga.test','Lampu jalan mati','Fasilitas Umum','Lampu jalan di depan Jl. Melati No. 10 mati sejak 3 hari lalu, gang jadi gelap.','Selesai','Sudah diganti oleh petugas pada 3 Desember.'),
  ('siti.rahayu@portalwarga.test','Sampah menumpuk','Kebersihan','Sampah di ujung gang belum diangkut hampir seminggu dan mulai berbau.','Diproses','Sedang dikoordinasikan dengan petugas kebersihan.'),
  ('agus.wijaya@portalwarga.test','Selokan tersumbat','Lingkungan','Selokan depan rumah No. 3 Jl. Kenanga tersumbat, air meluap saat hujan.','Menunggu',null),
  ('dewi.lestari@portalwarga.test','Suara bising malam hari','Keamanan','Ada kumpul-kumpul dengan musik keras sampai lewat tengah malam.','Ditolak','Mohon sertakan waktu dan lokasi pasti untuk ditindaklanjuti.'),
  ('budi.santoso@portalwarga.test','Pos ronda perlu diperbaiki','Fasilitas Umum','Atap pos ronda bocor, perlu ditambal sebelum musim hujan puncak.','Menunggu',null)
) as x(email,judul,kat,des,st,tg)
join public.warga w on w.email = x.email
where not exists (select 1 from public.pengaduan p where p.warga_id = w.id and p.judul = x.judul);

-- ---------- 8. Dokumen warga ----------
insert into public.dokumen_warga (warga_id, jenis, file_url, status, catatan)
select w.id, x.jenis, 'https://placehold.co/600x400?text=' || x.jenis, x.st, x.cat
from (values
  ('budi.santoso@portalwarga.test','KK','Valid',null),
  ('budi.santoso@portalwarga.test','KTP','Menunggu',null),
  ('siti.rahayu@portalwarga.test','KK','Valid',null),
  ('agus.wijaya@portalwarga.test','KTP','Ditolak','Foto buram, mohon unggah ulang.'),
  ('dewi.lestari@portalwarga.test','Surat Pengantar','Menunggu',null)
) as x(email,jenis,st,cat)
join public.warga w on w.email = x.email
where not exists (select 1 from public.dokumen_warga d where d.warga_id = w.id and d.jenis = x.jenis);

-- ---------- 9. Agenda ----------
insert into public.agenda_kegiatan (nama_kegiatan, tanggal, jam, lokasi, deskripsi)
select * from (values
  ('Kerja Bakti Lingkungan', date '2026-12-20', '07.00', 'Jl. Melati', 'Membersihkan selokan dan pos ronda.'),
  ('Arisan RT', date '2026-12-21', '19.30', 'Rumah Ibu Siti Rahayu', 'Arisan bulanan ibu-ibu dan bapak-bapak.'),
  ('Rapat Pengurus RT', date '2026-12-27', '20.00', 'Balai Warga', 'Evaluasi iuran dan rencana tahun baru.')
) as v(n,t,j,l,d)
where not exists (select 1 from public.agenda_kegiatan a where a.nama_kegiatan = v.n);
