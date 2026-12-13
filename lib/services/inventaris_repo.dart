import 'supa.dart';

class InventarisRepo {
  static Future<List<JsonMap>> semua() async {
    final r = await supa.from('inventaris').select().order('nama_barang');
    return asRows(r);
  }

  static Future<void> tambah(String nama, String deskripsi, int total) async {
    await supa.from('inventaris').insert({
      'nama_barang': nama.trim(),
      'deskripsi': deskripsi.trim(),
      'total_stok': total,
      'stok_tersedia': total,
    });
  }

  /// Ubah nama & total stok; stok tersedia ikut menyesuaikan selisihnya.
  static Future<void> ubah(JsonMap item, String nama, String deskripsi, int totalBaru) async {
    final totalLama = (item['total_stok'] as num).toInt();
    final tersediaLama = (item['stok_tersedia'] as num).toInt();
    var tersediaBaru = tersediaLama + (totalBaru - totalLama);
    if (tersediaBaru < 0) tersediaBaru = 0;
    if (tersediaBaru > totalBaru) tersediaBaru = totalBaru;
    await supa.from('inventaris').update({
      'nama_barang': nama.trim(),
      'deskripsi': deskripsi.trim(),
      'total_stok': totalBaru,
      'stok_tersedia': tersediaBaru,
    }).eq('id', item['id']);
  }

  static Future<void> hapus(int id) async {
    await supa.from('inventaris').delete().eq('id', id);
  }
}

class PeminjamanRepo {
  static Future<void> ajukan({
    required int inventarisId,
    required int jumlah,
    required String tanggalPinjam,
    required String tanggalKembali,
    required String keperluan,
  }) async {
    await supa.from('peminjaman').insert({
      'warga_id': uid,
      'inventaris_id': inventarisId,
      'jumlah_pinjam': jumlah,
      'tanggal_pinjam': tanggalPinjam,
      'tanggal_kembali': tanggalKembali,
      'keperluan': keperluan.trim(),
      'status': 'Menunggu',
    });
  }

  static Future<List<JsonMap>> riwayatSaya() async {
    final r = await supa
        .from('peminjaman')
        .select('*, inventaris(nama_barang)')
        .eq('warga_id', uid!)
        .order('created_at', ascending: false);
    return asRows(r);
  }

  /// Untuk admin
  static Future<List<JsonMap>> semua() async {
    final r = await supa
        .from('peminjaman')
        .select('*, inventaris(nama_barang), warga(nama_lengkap)')
        .order('created_at', ascending: false);
    return asRows(r);
  }

  static Future<void> ubahStatus(int id, String status) async {
    await supa.from('peminjaman').update({'status': status}).eq('id', id);
  }
}
