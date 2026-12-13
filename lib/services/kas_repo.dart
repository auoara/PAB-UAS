import 'supa.dart';

class KasRepo {
  /// {saldo, masuk_bulan_ini, keluar_bulan_ini}
  static Future<JsonMap> ringkasan() async {
    final r = await supa.rpc('ringkasan_kas');
    final m = Map<String, dynamic>.from(r as Map);
    return {
      'saldo': num.tryParse('${m['saldo']}') ?? 0,
      'masuk_bulan_ini': num.tryParse('${m['masuk_bulan_ini']}') ?? 0,
      'keluar_bulan_ini': num.tryParse('${m['keluar_bulan_ini']}') ?? 0,
    };
  }

  static Future<List<JsonMap>> daftar({int limit = 300}) async {
    final r = await supa.from('kas').select().order('tanggal', ascending: false).order('id', ascending: false).limit(limit);
    return asRows(r);
  }

  static Future<void> tambah({
    required String tipe, // 'masuk' | 'keluar'
    required String kategori,
    required String deskripsi,
    required int nominal,
    String? buktiUrl,
  }) async {
    await supa.from('kas').insert({
      'tipe': tipe,
      'kategori': kategori,
      'deskripsi': deskripsi,
      'nominal': nominal,
      'bukti_url': buktiUrl,
      'dicatat_oleh': uid,
    });
  }
}

class IuranRepo {
  /// Tagihan terbaru
  static Future<JsonMap?> tagihanAktif() async {
    final r = await supa.from('tagihan_iuran').select().order('id', ascending: false).limit(1);
    final l = asRows(r);
    return l.isEmpty ? null : l.first;
  }

  static Future<List<JsonMap>> tagihanSemua() async {
    final r = await supa.from('tagihan_iuran').select().order('id', ascending: false);
    return asRows(r);
  }

  static Future<void> buatTagihan(String periode, int nominal, DateTime jatuhTempo) async {
    await supa.from('tagihan_iuran').insert({
      'periode': periode,
      'nominal': nominal,
      'jatuh_tempo': '${jatuhTempo.year}-${jatuhTempo.month.toString().padLeft(2, '0')}-${jatuhTempo.day.toString().padLeft(2, '0')}',
    });
  }

  /// Pembayaran milik warga yang login (join tagihan)
  static Future<List<JsonMap>> pembayaranSaya() async {
    final r = await supa
        .from('pembayaran_iuran')
        .select('*, tagihan_iuran(periode)')
        .eq('warga_id', uid!)
        .order('created_at', ascending: false);
    return asRows(r);
  }

  static Future<void> kirimBukti({required int tagihanId, required int nominal, required String buktiUrl}) async {
    await supa.from('pembayaran_iuran').insert({
      'warga_id': uid,
      'tagihan_id': tagihanId,
      'nominal': nominal,
      'bukti_url': buktiUrl,
      'status': 'Menunggu',
    });
  }

  /// Untuk admin: semua pembayaran + nama warga
  static Future<List<JsonMap>> semuaPembayaran(String status) async {
    final r = await supa
        .from('pembayaran_iuran')
        .select('*, warga(nama_lengkap, nik), tagihan_iuran(periode)')
        .eq('status', status)
        .order('created_at', ascending: false);
    return asRows(r);
  }

  static Future<void> verifikasi(int id, {required bool sah, String? catatan}) async {
    await supa.from('pembayaran_iuran').update({
      'status': sah ? 'Terverifikasi' : 'Ditolak',
      'catatan': catatan,
      'diverifikasi_oleh': uid,
    }).eq('id', id);
  }
}
