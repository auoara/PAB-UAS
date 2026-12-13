import 'package:flutter/material.dart';
import '../../services/auth_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';
import '../admin/admin_dashboard.dart';
import '../warga/main_shell.dart';
import 'signin_screen.dart';

/// Menentukan layar awal: belum login -> Sign In, warga -> beranda, admin -> panel admin.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<JsonMap?> _future = _load();

  Future<JsonMap?> _load() async {
    if (supa.auth.currentSession == null) return null;
    return AuthRepo.profile();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<JsonMap?>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: LoadingState());
        }
        if (snap.hasError) {
          return Scaffold(
            body: ErrorState(
              error: snap.error!,
              onRetry: () => setState(() => _future = _load()),
            ),
          );
        }
        final profil = snap.data;
        if (profil == null) return const SignInScreen();
        return profil['role'] == 'admin' ? const AdminDashboard() : const MainShell();
      },
    );
  }
}

/// Ganti seluruh stack halaman dengan AuthGate (dipakai setelah login/logout).
void resetKeGate(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const AuthGate()),
    (route) => false,
  );
}
