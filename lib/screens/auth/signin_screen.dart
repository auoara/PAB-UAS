import 'package:flutter/material.dart';
import '../../core/env.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/auth_repo.dart';
import '../../widgets/widgets.dart';
import 'auth_gate.dart';
import 'signup_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthRepo.signIn(_email.text, _password.text);
      if (!mounted) return;
      resetKeGate(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = errMsg(e);
      });
    }
  }

  Future<void> _lupaSandi() async {
    final c = TextEditingController(text: _email.text);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset kata sandi'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Kami akan mengirim tautan reset ke email Anda.'),
          const SizedBox(height: 12),
          TextField(controller: c, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(hintText: 'Email terdaftar')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kirim')),
        ],
      ),
    );
    final email = c.text.trim();
    c.dispose();
    if (ok != true || email.isEmpty) return;
    try {
      await AuthRepo.resetPassword(email);
      if (mounted) showMsg(context, 'Tautan reset dikirim ke $email');
    } catch (e) {
      if (mounted) showMsg(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: Column(children: [
                const SizedBox(height: 40),
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                  child: const Icon(Icons.account_balance_rounded, size: 40, color: Colors.white),
                ),
                const SizedBox(height: 14),
                const Text(Env.appName, style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text(Env.rtLabel, style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 32),
                Container(
                  width: double.infinity,
                  constraints: BoxConstraints(minHeight: c.maxHeight - 190),
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  decoration: const BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: Form(
                    key: _form,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Selamat datang kembali',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy)),
                      const SizedBox(height: 6),
                      const Text('Kelola layanan warga, iuran, dan inventaris lingkungan dalam satu ruang yang aman.',
                          style: TextStyle(color: AppColors.muted, height: 1.4)),
                      const SizedBox(height: 22),
                      if (_error != null) MessageBox(_error!),
                      AppTextField(
                        label: 'Email',
                        controller: _email,
                        hint: 'Masukkan email terdaftar',
                        keyboard: TextInputType.emailAddress,
                        icon: Icons.person_outline,
                        validator: (v) => (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
                      ),
                      AppTextField(
                        label: 'Password',
                        controller: _password,
                        hint: 'Masukkan password',
                        obscure: true,
                        icon: Icons.lock_outline,
                        validator: (v) => (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(onPressed: _lupaSandi, child: const Text('Lupa kata sandi?')),
                      ),
                      const SizedBox(height: 4),
                      PrimaryButton(label: 'Masuk', onPressed: _login, loading: _loading),
                      const SizedBox(height: 16),
                      Center(
                        child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                          const Text('Belum punya akun? ', style: TextStyle(color: AppColors.muted)),
                          GestureDetector(
                            onTap: () => pushPage(context, const SignUpScreen()),
                            child: const Text('Daftar di sini',
                                style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w700)),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppColors.blueBg, borderRadius: BorderRadius.circular(12)),
                        child: const Row(children: [
                          Icon(Icons.verified_user_outlined, size: 18, color: AppColors.blue),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text('Akses resmi untuk warga dan pengurus RT 01/RW 02.',
                                style: TextStyle(fontSize: 12, color: AppColors.blue)),
                          ),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
