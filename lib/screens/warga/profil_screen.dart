import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../services/auth_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';
import '../admin/admin_dashboard.dart';
import '../auth/auth_gate.dart';
import 'detail_profil_screen.dart';
import 'dokumen_screen.dart';
import 'history_peminjaman_screen.dart';
import 'keluarga_saya_screen.dart';
import 'pengaduan_screen.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  late Future<JsonMap?> _future = AuthRepo.profile();
  void _reload() => setState(() => _future = AuthRepo.profile());

  Future<void> _keluar() async {
    final ya = await konfirmasi(context, 'Keluar dari akun?', 'Anda perlu login lagi untuk mengakses Portal Warga.', ya: 'Keluar', bahaya: true);
    if (!ya) return;
    await AuthRepo.signOut();
    if (mounted) resetKeGate(context);
  }

  Widget _menu(IconData icon, String judul, String sub, VoidCallback onTap, {bool bahaya = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: onTap,
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: bahaya ? AppColors.redBg : AppColors.blueBg, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: bahaya ? AppColors.red : AppColors.navy),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(judul, style: TextStyle(fontWeight: FontWeight.w700, color: bahaya ? AppColors.red : AppColors.text)),
              Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ]),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AsyncBody<JsonMap?>(
      future: _future,
      onRetry: _reload,
      builder: (p) {
        final nama = p?['nama_lengkap'] as String?;
        final admin = p?['role'] == 'admin';
        return ListView(padding: EdgeInsets.zero, children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 20, 20, 28),
            color: AppColors.navy,
            child: Column(children: [
              const Align(alignment: Alignment.centerLeft, child: Text('Profil Saya', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800))),
              const SizedBox(height: 18),
              InitialsAvatar(nama, size: 80, bg: Colors.white, fg: AppColors.navy),
              const SizedBox(height: 12),
              Text(nama ?? '-', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              Text(p?['email'] as String? ?? '', style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                child: Text(admin ? 'Pengurus RT/RW' : 'Warga terverifikasi', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Kelola akun', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy)),
              const SizedBox(height: 4),
              const Text('Perbarui data pribadi dan akses layanan warga.', style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 14),
              _menu(Icons.person_outline, 'Detail Profil', 'Periksa dan ubah data diri', () => pushPage(context, const DetailProfilScreen()).then((_) => _reload())),
              _menu(Icons.groups_outlined, 'Anggota Keluarga', 'Kelola data keluarga Anda', () => pushPage(context, const KeluargaSayaScreen())),
              _menu(Icons.folder_open_outlined, 'Dokumen Saya', 'Unggah KK, KTP, dan surat lainnya', () => pushPage(context, const DokumenScreen())),
              _menu(Icons.campaign_outlined, 'Pengaduan', 'Kirim laporan kepada pengurus', () => pushPage(context, const PengaduanScreen())),
              _menu(Icons.history_rounded, 'Riwayat Peminjaman', 'Status pengajuan aset Anda', () => pushPage(context, const HistoryPeminjamanScreen())),
              if (admin) _menu(Icons.admin_panel_settings_outlined, 'Panel Admin', 'Kelola layanan RT/RW', () => pushPage(context, const AdminDashboard())),
              _menu(Icons.logout_rounded, 'Sign Out', 'Keluar dari akun ini', _keluar, bahaya: true),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.blueBg, borderRadius: BorderRadius.circular(12)),
                child: const Text('Pastikan data profil selalu terbaru agar layanan warga tetap tepat sasaran.', style: TextStyle(fontSize: 12, color: AppColors.blue)),
              ),
            ]),
          ),
        ]);
      },
    );
  }
}
