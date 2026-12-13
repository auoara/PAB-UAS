import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/auth_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';

class DetailProfilScreen extends StatefulWidget {
  const DetailProfilScreen({super.key});

  @override
  State<DetailProfilScreen> createState() => _DetailProfilScreenState();
}

class _DetailProfilScreenState extends State<DetailProfilScreen> {
  late Future<JsonMap?> _future = AuthRepo.profile();
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _hp = TextEditingController();
  final _alamat = TextEditingController();
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  bool _terisi = false;
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_nama, _email, _hp, _alamat, _lama, _baru]) {
      c.dispose();
    }
    super.dispose();
  }

  void _isi(JsonMap? p) {
    if (_terisi || p == null) return;
    _nama.text = '${p['nama_lengkap'] ?? ''}';
    _email.text = '${p['email'] ?? ''}';
    _hp.text = '${p['no_hp'] ?? ''}';
    _alamat.text = '${p['alamat'] ?? ''}';
    _terisi = true;
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    final gantiSandi = _baru.text.isNotEmpty;
    if (gantiSandi && _lama.text.isEmpty) {
      showMsg(context, 'Isi sandi lama untuk mengganti sandi.', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await AuthRepo.updateProfile(nama: _nama.text, noHp: _hp.text, alamat: _alamat.text);
      if (gantiSandi) await AuthRepo.changePassword(_lama.text, _baru.text);
      if (!mounted) return;
      setState(() => _loading = false);
      await showSuccessDialog(context, 'Profil berhasil diperbarui!');
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMsg(context, errMsg(e), error: true);
    }
  }

  Widget _kartu(String judul, String sub, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(judul, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.navy)),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 14),
          ...children,
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Detail Profil', subtitle: 'Perbarui identitas dan keamanan akun'),
      body: AsyncBody<JsonMap?>(
        future: _future,
        onRetry: () => setState(() => _future = AuthRepo.profile()),
        builder: (p) {
          _isi(p);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _form,
              child: Column(children: [
                _kartu('Informasi pribadi', 'Data ini digunakan untuk keperluan layanan lingkungan.', [
                  AppTextField(
                    label: 'Nama Lengkap',
                    controller: _nama,
                    validator: (v) => (v == null || v.trim().length < 3) ? 'Nama wajib diisi' : null,
                  ),
                  AppTextField(label: 'Email', controller: _email, readOnly: true),
                  AppTextField(label: 'No. HP', controller: _hp, keyboard: TextInputType.phone),
                  AppTextField(label: 'Alamat', controller: _alamat, maxLines: 2),
                ]),
                _kartu('Ubah Sandi', 'Kosongkan jika tidak ingin mengganti sandi.', [
                  AppTextField(label: 'Sandi Lama', controller: _lama, obscure: true, hint: 'Masukkan sandi lama'),
                  AppTextField(
                    label: 'Sandi Baru',
                    controller: _baru,
                    obscure: true,
                    hint: 'Minimal 8 karakter',
                    validator: (v) => (v != null && v.isNotEmpty && v.length < 8) ? 'Minimal 8 karakter' : null,
                  ),
                ]),
                PrimaryButton(label: 'Simpan Perubahan', onPressed: _simpan, loading: _loading),
              ]),
            ),
          );
        },
      ),
    );
  }
}
