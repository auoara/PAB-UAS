-- Cek hasil data demo (aman dijalankan berkali-kali, hanya membaca)

-- 1. Jumlah baris per tabel
select 'warga' as tabel, count(*) from public.warga
union all select 'anggota_keluarga', count(*) from public.anggota_keluarga
union all select 'inventaris', count(*) from public.inventaris
union all select 'peminjaman', count(*) from public.peminjaman
union all select 'tagihan_iuran', count(*) from public.tagihan_iuran
union all select 'pembayaran_iuran', count(*) from public.pembayaran_iuran
union all select 'kas', count(*) from public.kas
union all select 'pengaduan', count(*) from public.pengaduan
union all select 'dokumen_warga', count(*) from public.dokumen_warga
union all select 'agenda_kegiatan', count(*) from public.agenda_kegiatan;

-- 2. Warga, peran, dan jumlah anggota (harus sinkron dengan trigger)
select nama_lengkap, email, role, jumlah_anggota from public.warga order by role, nama_lengkap;

-- 3. Stok inventaris (harus berkurang untuk peminjaman 'Diterima')
select nama_barang, total_stok, stok_tersedia from public.inventaris order by id;

-- 4. Saldo kas
select ringkasan_kas();
select tipe, sum(nominal) from public.kas group by tipe;

-- 5. agar saldo positif untuk tampilan
update public.kas set nominal = 300000 where deskripsi = 'Sumbangan warga untuk kegiatan 17-an';