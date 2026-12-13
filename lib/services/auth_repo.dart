import 'package:supabase_flutter/supabase_flutter.dart';
import 'supa.dart';

class AuthRepo {
  static Future<JsonMap?> profile() async {
    final id = uid;
    if (id == null) return null;
    final r = await supa.from('warga').select().eq('id', id).maybeSingle();
    return r == null ? null : Map<String, dynamic>.from(r);
  }

  static Future<void> signIn(String email, String password) async {
    await supa.auth.signInWithPassword(email: email.trim(), password: password);
  }

  /// Return true jika langsung login (konfirmasi email dimatikan),
  /// false jika user harus konfirmasi email dulu.
  static Future<bool> signUp({
    required String email,
    required String password,
    required String nama,
    required String nik,
    required String noHp,
    required String alamat,
  }) async {
    final res = await supa.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'nama_lengkap': nama.trim(), 'nik': nik.trim(), 'no_hp': noHp.trim(), 'alamat': alamat.trim()},
    );
    return res.session != null;
  }

  static Future<void> signOut() async {
    await supa.auth.signOut();
  }

  static Future<void> resetPassword(String email) async {
    await supa.auth.resetPasswordForEmail(email.trim());
  }

  static Future<void> updateProfile({required String nama, required String noHp, required String alamat}) async {
    await supa.from('warga').update({
      'nama_lengkap': nama.trim(),
      'no_hp': noHp.trim(),
      'alamat': alamat.trim(),
    }).eq('id', uid!);
  }

  static Future<void> changePassword(String oldPw, String newPw) async {
    final email = supa.auth.currentUser?.email;
    if (email == null) throw Exception('Sesi berakhir, silakan login ulang.');
    // verifikasi sandi lama
    await supa.auth.signInWithPassword(email: email, password: oldPw);
    await supa.auth.updateUser(UserAttributes(password: newPw));
  }
}
