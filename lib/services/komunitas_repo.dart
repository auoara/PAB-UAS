import 'supa.dart';

class WargaRepo {
  static Future<List<JsonMap>> semua() async {
    final r = await supa.from('warga').select().order('nama_lengkap');
    return asRows(r);
  }

  static Future<JsonMap?> byId(String id) async {
    final r = await supa.from('warga').select().eq('id', id).maybeSingle();
    return r == null ? null : Map<String, dynamic>.from(r);
  }

  static Future<void> setRole(String id, String role) async {
    await supa.from('warga').update({'role': role}).eq('id', id);
  }
}

class KeluargaRepo {
  static Future<List<JsonMap>> anggota(String wargaId) async {
    final r = await supa.from('anggota_keluarga').select().eq('warga_id', wargaId).order('id');
    return asRows(r);
  }

  static Future<void> tambah({
    required String nama,
    required String nik,
    required String hubungan,
    required String jenisKelamin,
  }) async {
    await supa.from('anggota_keluarga').insert({
      'warga_id': uid,
      'nama_lengkap': nama.trim(),
      'nik': nik.trim(),
      'status_hubungan': hubungan,
      'jenis_kelamin': jenisKelamin,
    });
  }

  static Future<void> hapus(int id) async {
    await supa.from('anggota_keluarga').delete().eq('id', id);
  }
}

class PengaduanRepo {
  static Future<void> kirim({
    required String judul,
    required String kategori,
    required String deskripsi,
    String? fotoUrl,
  }) async {
    await supa.from('pengaduan').insert({
      'warga_id': uid,
      'judul': judul.trim(),
      'kategori': kategori,
      'deskripsi': deskripsi.trim(),
      'foto_url': fotoUrl,
      'status': 'Menunggu',
    });
  }

  static Future<List<JsonMap>> saya() async {
    final r = await supa.from('pengaduan').select().eq('warga_id', uid!).order('created_at', ascending: false);
    return asRows(r);
  }

  static Future<List<JsonMap>> semua(String status) async {
    final r = await supa
        .from('pengaduan')
        .select('*, warga(nama_lengkap)')
        .eq('status', status)
        .order('created_at', ascending: false);
    return asRows(r);
  }

  static Future<void> tanggapi(int id, String status, String tanggapan) async {
    await supa.from('pengaduan').update({'status': status, 'tanggapan': tanggapan.trim()}).eq('id', id);
  }
}

class DokumenRepo {
  static Future<List<JsonMap>> saya() async {
    final r = await supa.from('dokumen_warga').select().eq('warga_id', uid!).order('created_at', ascending: false);
    return asRows(r);
  }

  /// Admin: semua dokumen (opsional per warga)
  static Future<List<JsonMap>> semua({String? wargaId}) async {
    var q = supa.from('dokumen_warga').select('*, warga(nama_lengkap)');
    if (wargaId != null) q = q.eq('warga_id', wargaId);
    final r = await q.order('created_at', ascending: false);
    return asRows(r);
  }

  static Future<void> tambah(String jenis, String fileUrl) async {
    await supa.from('dokumen_warga').insert({
      'warga_id': uid,
      'jenis': jenis,
      'file_url': fileUrl,
      'status': 'Menunggu',
    });
  }

  static Future<void> hapus(int id) async {
    await supa.from('dokumen_warga').delete().eq('id', id);
  }

  static Future<void> verifikasi(int id, {required bool valid, String? catatan}) async {
    await supa.from('dokumen_warga').update({
      'status': valid ? 'Valid' : 'Ditolak',
      'catatan': catatan,
    }).eq('id', id);
  }
}

class AgendaRepo {
  static Future<List<JsonMap>> semua() async {
    final r = await supa.from('agenda_kegiatan').select().order('tanggal');
    return asRows(r);
  }

  static Future<List<JsonMap>> mendatang({int limit = 2}) async {
    final now = DateTime.now();
    final today = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final r = await supa.from('agenda_kegiatan').select().gte('tanggal', today).order('tanggal').limit(limit);
    return asRows(r);
  }

  static Future<void> tambah({
    required String nama,
    required String tanggal,
    required String jam,
    required String lokasi,
    required String deskripsi,
  }) async {
    await supa.from('agenda_kegiatan').insert({
      'nama_kegiatan': nama.trim(),
      'tanggal': tanggal,
      'jam': jam.trim(),
      'lokasi': lokasi.trim(),
      'deskripsi': deskripsi.trim(),
    });
  }

  static Future<void> hapus(int id) async {
    await supa.from('agenda_kegiatan').delete().eq('id', id);
  }
}

/// Satu baris aktivitas gabungan (iuran, peminjaman, pengaduan) untuk admin.
class AktivitasRepo {
  static Future<List<JsonMap>> terbaru({int limit = 30}) async {
    final res = await Future.wait<dynamic>([
      supa.from('pembayaran_iuran').select('*, warga(nama_lengkap), tagihan_iuran(periode)').order('created_at', ascending: false).limit(limit),
      supa.from('peminjaman').select('*, warga(nama_lengkap), inventaris(nama_barang)').order('created_at', ascending: false).limit(limit),
      supa.from('pengaduan').select('*, warga(nama_lengkap)').order('created_at', ascending: false).limit(limit),
    ]);

    final out = <JsonMap>[];
    for (final r in asRows(res[0])) {
      out.add({
        'nama': r['warga']?['nama_lengkap'] ?? 'Warga',
        'desc': 'Membayar iuran ${r['tagihan_iuran']?['periode'] ?? ''}',
        'at': r['created_at'],
        'status': r['status'],
      });
    }
    for (final r in asRows(res[1])) {
      out.add({
        'nama': r['warga']?['nama_lengkap'] ?? 'Warga',
        'desc': 'Meminjam ${r['inventaris']?['nama_barang'] ?? 'barang'} (${r['jumlah_pinjam']} unit)',
        'at': r['created_at'],
        'status': r['status'],
      });
    }
    for (final r in asRows(res[2])) {
      out.add({
        'nama': r['warga']?['nama_lengkap'] ?? 'Warga',
        'desc': 'Melapor: ${r['judul']}',
        'at': r['created_at'],
        'status': r['status'],
      });
    }
    out.sort((a, b) => '${b['at']}'.compareTo('${a['at']}'));
    return out.take(limit).toList();
  }

  /// Jumlah item yang menunggu tindakan admin.
  static Future<Map<String, int>> hitungMenunggu() async {
    final res = await Future.wait<dynamic>([
      supa.from('peminjaman').select('id').eq('status', 'Menunggu'),
      supa.from('pembayaran_iuran').select('id').eq('status', 'Menunggu'),
      supa.from('pengaduan').select('id').eq('status', 'Menunggu'),
      supa.from('dokumen_warga').select('id').eq('status', 'Menunggu'),
      supa.from('peminjaman').select('id').eq('status', 'Diterima'),
    ]);
    return {
      'peminjaman': (res[0] as List).length,
      'iuran': (res[1] as List).length,
      'pengaduan': (res[2] as List).length,
      'dokumen': (res[3] as List).length,
      'dipinjam': (res[4] as List).length,
    };
  }
}
