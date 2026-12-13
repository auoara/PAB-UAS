import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _rp = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

String rupiah(num v) => _rp.format(v);

DateTime? toDate(dynamic v) {
  if (v == null) return null;
  if (v is DateTime) return v;
  return DateTime.tryParse(v.toString())?.toLocal();
}

/// 4 Oktober 2026
String tanggalPanjang(dynamic v) {
  final d = toDate(v);
  return d == null ? '-' : DateFormat('d MMMM y', 'id_ID').format(d);
}

/// 4 Okt 2026
String tanggalPendek(dynamic v) {
  final d = toDate(v);
  return d == null ? '-' : DateFormat('d MMM y', 'id_ID').format(d);
}

/// 20.10
String jamMenit(dynamic v) {
  final d = toDate(v);
  return d == null ? '' : DateFormat('HH.mm').format(d);
}

/// Format untuk kolom date di database: 2026-10-04
String dbDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// "Hari ini" / "Kemarin" / "2 Oktober 2026"
String labelHari(dynamic v) {
  final d = toDate(v);
  if (d == null) return '-';
  final now = DateTime.now();
  final a = DateTime(now.year, now.month, now.day);
  final b = DateTime(d.year, d.month, d.day);
  final diff = a.difference(b).inDays;
  if (diff == 0) return 'Hari ini';
  if (diff == 1) return 'Kemarin';
  return tanggalPanjang(d);
}

/// "Siti Rahma" -> "SR"
String inisial(String? nama) {
  final w = (nama ?? '').trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (w.isEmpty) return '?';
  if (w.length == 1) return w[0].substring(0, w[0].length >= 2 ? 2 : 1).toUpperCase();
  return (w[0][0] + w[1][0]).toUpperCase();
}

String namaDepan(String? nama) {
  final w = (nama ?? '').trim().split(RegExp(r'\s+'));
  return w.isEmpty || w.first.isEmpty ? 'Warga' : w.first;
}

int parseRupiah(String s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

/// Input angka dengan pemisah ribuan (150.000)
class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    if (digits.length > 12) digits = digits.substring(0, 12);
    final f = NumberFormat.decimalPattern('id_ID').format(int.parse(digits));
    return TextEditingValue(text: f, selection: TextSelection.collapsed(offset: f.length));
  }
}

/// Ubah error teknis menjadi pesan yang mudah dibaca
String errMsg(Object e) {
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return 'Email atau password salah.';
    if (m.contains('already registered')) return 'Email sudah terdaftar.';
    if (m.contains('rate limit')) return 'Terlalu banyak percobaan, coba lagi beberapa menit lagi.';
    if (m.contains('email not confirmed')) return 'Email belum dikonfirmasi. Cek kotak masuk Anda.';
    return e.message;
  }
  if (e is PostgrestException) return e.message;
  if (e is StorageException) return 'Gagal mengunggah berkas: ${e.message}';
  final s = e.toString();
  if (s.contains('SocketException') || s.contains('ClientException') || s.contains('Failed host lookup')) {
    return 'Tidak ada koneksi internet.';
  }
  return s.replaceFirst('Exception: ', '');
}
