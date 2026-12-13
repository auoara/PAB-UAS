/// Konfigurasi aplikasi. Isi URL & key dari Supabase:
/// Dashboard > Project Settings > API Keys.
class Env {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://sarbxrhwhgzfenngfikt.supabase.co',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_LexVzDMJ4ZLThaJzOmfMDQ_q8DKw0Ll',
  );

  static const appName = 'Portal Warga';
  static const rtLabel = 'RT 01/RW 02 Kemang';
  static const bucket = 'berkas';

  // Rekening tujuan iuran (tampil di halaman Bayar Iuran)
  static const bankName = 'BCA';
  static const bankAccountName = 'Haryanto Wijaya';
  static const bankAccountNo = '00218834591';
}