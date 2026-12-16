# Portal Warga

Aplikasi layanan RT/RW berbasis **Flutter** dengan backend **Supabase** (Auth, PostgreSQL, Storage).
Dibuat sebagai tugas akhir: *Perancangan dan Implementasi Aplikasi Portal Warga untuk Layanan RT/RW*.

Warga dapat mengajukan pengaduan, membayar iuran, mengunggah dokumen, mengelola data keluarga, dan meminjam
inventaris bersama. Pengurus RT/RW (admin) memverifikasi pengaduan, iuran, dan dokumen, mengelola data warga,
serta merekap kas dan peminjaman.

## Fitur

**Warga**
- Daftar dan masuk (email + kata sandi)
- Beranda: ringkasan kas dan agenda kegiatan
- Pengaduan dengan foto, beserta status dan tanggapan admin
- Bayar iuran (unggah bukti transfer) dan riwayat kas
- Dokumen warga (KK, KTP, dan lain-lain) dan data anggota keluarga
- Katalog inventaris, formulir peminjaman, dan riwayat peminjaman
- Profil dan jadwal kegiatan

**Admin RT/RW**
- Dasbor dan aktivitas terbaru
- Verifikasi pengaduan, iuran, dan dokumen
- Persetujuan peminjaman dan kelola inventaris
- Manajemen keuangan (kas masuk/keluar, tagihan)
- Data warga dan keluarga, serta menjadikan warga sebagai admin

## Teknologi

| Bagian | Teknologi |
|---|---|
| Front end | Flutter / Dart (`supabase_flutter`, `intl`, `image_picker`) |
| Backend | Supabase (Auth, REST otomatis/PostgREST, Storage) |
| Database | PostgreSQL dengan Row Level Security (RLS) |

## Arsitektur singkat

```
Flutter App  ->  Supabase API (Auth / REST / Storage)  ->  PostgreSQL (RLS + trigger)
```

- Hak akses ditegakkan di database lewat **RLS**. Warga hanya bisa membaca dan mengubah datanya sendiri.
- **Trigger** menangani aturan bisnis: profil otomatis saat daftar, stok berkurang saat peminjaman diterima,
  pembayaran terverifikasi otomatis masuk kas, dan perubahan peran oleh non-admin ditolak.

```
lib/
  core/       tema, format, konfigurasi
  services/   repositori akses data (per domain)
  widgets/    komponen bersama
  screens/    auth/, warga/, admin/
supabase/
  schema.sql        tabel, RLS, trigger, bucket, data awal
  demo_data.sql     data demo (nama fiktif)
  cek_hasil_data.sql  query pengecekan
assets/images/      gambar katalog inventaris
```

## Cara menjalankan

Prasyarat: Flutter SDK, akun Supabase (gratis).

1. **Clone repo**
   ```bash
   git clone https://github.com/auoara/PAB-UAS.git
   cd PAB-UAS
   flutter pub get
   ```
2. **Siapkan Supabase**
   - Buat project di https://supabase.com
   - Buka *SQL Editor*, jalankan `supabase/schema.sql` (cukup sekali)
   - Ambil *Project URL* dan *anon public key* di *Project Settings > API*
3. **Isi konfigurasi** di `lib/core/env.dart`, atau jalankan dengan parameter:
   ```bash
   flutter run -d chrome \
     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=<anon-key>
   ```
   Gunakan hanya **anon/publishable key**. Jangan pernah memasukkan `service_role`/secret key ke repo.
4. **Data demo (opsional)**: jalankan `supabase/demo_data.sql`. Skrip ini membuat akun demo
   (kata sandi `Warga12345`) dan contoh data. Gunakan `supabase/cek_hasil_data.sql` untuk memeriksa hasilnya.
5. **Admin pertama**: jalankan di SQL Editor
   ```sql
   update public.warga set role = 'admin' where email = 'emailkamu@example.com';
   ```
   Lalu keluar dan masuk lagi. Admin berikutnya dapat ditunjuk dari menu *Data Warga*.

> Windows: aktifkan **Developer Mode** agar plugin Flutter dapat dibangun.
> Jika email belum terkonfirmasi saat login, nonaktifkan konfirmasi email di
> *Authentication > Providers > Email* atau konfirmasi manual lewat SQL.

## Akun demo

Semua akun memakai kata sandi **`Warga12345`** (khusus demo). Data berikut fiktif dan dibuat oleh `supabase/demo_data.sql`.

**Admin**

| Nama | Email | Jabatan | Alamat |
|---|---|---|---|
| Rudi Hartono | rudi.hartono@portalwarga.test | Admin (Ketua RT) | Jl. Mawar No. 1 |

**Warga**

| Nama | Email | Alamat | Anggota keluarga |
|---|---|---|---|
| Budi Santoso | budi.santoso@portalwarga.test | Jl. Melati No. 12 | Ani Marlina (istri), Dimas Santoso (anak) |
| Siti Rahayu | siti.rahayu@portalwarga.test | Jl. Melati No. 15 | Hendra Pratama (suami), Putri Ayu Rahayu (anak) |
| Agus Wijaya | agus.wijaya@portalwarga.test | Jl. Kenanga No. 3 | Lestari Wijaya (istri) |
| Dewi Lestari | dewi.lestari@portalwarga.test | Jl. Kenanga No. 8 | Bagas Nugroho (suami) |

Contoh data lain yang ikut dibuat: tagihan iuran November dan Desember 2026 (Rp 15.000), kas masuk/keluar,
peminjaman dengan berbagai status, pengaduan, dokumen warga, dan agenda kegiatan.

Hapus akun demo jika database dipakai untuk data sungguhan.

## Keamanan

- RLS aktif di semua tabel; fungsi `is_admin()` memakai `security definer`.
- Unggahan hanya boleh ke folder `{user_id}/...` pada bucket `berkas`.
- Catatan: bucket `berkas` bersifat publik. Untuk dokumen sensitif sebaiknya dibuat privat dengan tautan bertanda tangan.

## Pengembang

- Nama: Aurora Pricilia Radianto Putri
- NIM: 24051214186
- Mata kuliah: Pemrograman Aplikasi Bergerak