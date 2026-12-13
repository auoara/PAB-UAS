import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/auth_repo.dart';
import '../../widgets/widgets.dart';
import 'auth_gate.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _nik = TextEditingController();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _hp = TextEditingController();
  final _alamat = TextEditingController();
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_nik, _nama, _email, _hp, _alamat, _pw, _pw2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _daftar() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final langsungLogin = await AuthRepo.signUp(
        email: _email.text,
        password: _pw.text,
        nama: _nama.text,
        nik: _nik.text,
        noHp: _hp.text,
        alamat: _alamat.text,
      );
      if (!mounted) return;
      if (langsungLogin) {
        await showSuccessDialog(context, 'Pendaftaran berhasil!', pesan: 'Selamat datang di Portal Warga.');
        if (mounted) resetKeGate(context);
      } else {
        await showSuccessDialog(context, 'Pendaftaran berhasil!',
            pesan: 'Kami mengirim email konfirmasi. Buka email Anda, lalu masuk.');
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = errMsg(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Buat Akun Warga', subtitle: 'Daftarkan identitas Anda dengan aman'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Daftar sebagai warga',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.navy)),
            const SizedBox(height: 6),
            const Text('Gunakan data yang sesuai dengan administrasi lingkungan agar proses verifikasi lebih cepat.',
                style: TextStyle(color: AppColors.muted, height: 1.4)),
            const SizedBox(height: 20),
            if (_error != null) MessageBox(_error!),
            AppTextField(
              label: 'NIK',
              controller: _nik,
              hint: 'Masukkan 16 digit NIK',
              keyboard: TextInputType.number,
              icon: Icons.badge_outlined,
              formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(16)],
              validator: (v) => (v == null || v.length != 16) ? 'NIK harus 16 digit' : null,
            ),
            AppTextField(
              label: 'Nama Lengkap',
              controller: _nama,
              hint: 'Sesuai KTP',
              icon: Icons.person_outline,
              validator: (v) => (v == null || v.trim().length < 3) ? 'Nama wajib diisi' : null,
            ),
            AppTextField(
              label: 'Email',
              controller: _email,
              hint: 'contoh@email.com',
              keyboard: TextInputType.emailAddress,
              icon: Icons.mail_outline,
              validator: (v) => (v == null || !v.contains('@') || !v.contains('.')) ? 'Email tidak valid' : null,
            ),
            AppTextField(
              label: 'No. HP',
              controller: _hp,
              hint: '08xxxxxxxxxx',
              keyboard: TextInputType.phone,
              icon: Icons.phone_outlined,
              validator: (v) => (v == null || v.trim().length < 9) ? 'No. HP tidak valid' : null,
            ),
            AppTextField(
              label: 'Alamat',
              controller: _alamat,
              hint: 'Contoh: Jl. Melati No. 12',
              icon: Icons.home_outlined,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Alamat wajib diisi' : null,
            ),
            AppTextField(
              label: 'Password',
              controller: _pw,
              hint: 'Minimal 8 karakter',
              obscure: true,
              icon: Icons.lock_outline,
              validator: (v) => (v == null || v.length < 8) ? 'Minimal 8 karakter' : null,
            ),
            AppTextField(
              label: 'Konfirmasi Password',
              controller: _pw2,
              hint: 'Ulangi password',
              obscure: true,
              icon: Icons.lock_outline,
              validator: (v) => v != _pw.text ? 'Password tidak cocok' : null,
            ),
            const SizedBox(height: 6),
            PrimaryButton(label: 'Daftar', onPressed: _daftar, loading: _loading),
          ]),
        ),
      ),
    );
  }
}
