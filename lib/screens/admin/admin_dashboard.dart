import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/auth_repo.dart';
import '../../services/kas_repo.dart';
import '../../services/komunitas_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';
import '../auth/auth_gate.dart';
import '../warga/jadwal_screen.dart';
import '../warga/main_shell.dart';
import 'aktivitas_screen.dart';
import 'approval_peminjaman_screen.dart';
import 'data_warga_screen.dart';
import 'dokumen_admin_screen.dart';
import 'kelola_inventaris_screen.dart';
import 'manajemen_keuangan_screen.dart';
import 'verifikasi_pengaduan_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  late Future<JsonMap> _future = _load();

  Future<JsonMap> _load() async {
    final r = await Future.wait<dynamic>([
      AuthRepo.profile(),
      KasRepo.ringkasan(),
      AktivitasRepo.hitungMenunggu(),
      AktivitasRepo.terbaru(limit: 4),
    ]);
    return {'profil': r[0], 'kas': r[1], 'hitung': r[2], 'aktivitas': r[3]};
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _buka(Widget page) async {
    await pushPage(context, page);
    if (mounted) _reload();
  }

  Future<void> _keluar() async {
    final ya = await konfirmasi(context, 'Keluar dari akun?', 'Anda perlu login lagi untuk mengakses panel admin.', ya: 'Keluar', bahaya: true);
    if (!ya) return;
    await AuthRepo.signOut();
    if (mounted) resetKeGate(context);
  }

  String _sapaan() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(
        context,
        'Dashboard Admin',
        subtitle: 'Ringkasan RT 01/RW 02',
        back: false,
        actions: [
          IconButton(
            tooltip: 'Tampilan warga',
            icon: const Icon(Icons.swap_horiz_rounded),
            onPressed: () => pushPage(context, const MainShell()),
          ),
          IconButton(tooltip: 'Keluar', icon: const Icon(Icons.logout_rounded), onPressed: _keluar),
        ],
      ),
      body: AsyncBody<JsonMap>(
        future: _future,
        onRetry: _reload,
        builder: (d) {
          final profil = d['profil'] as JsonMap?;
          final kas = d['kas'] as JsonMap;
          final h = d['hitung'] as Map<String, int>;
          final akt = d['aktivitas'] as List<JsonMap>;
          final menunggu = h['peminjaman']! + h['iuran']! + h['pengaduan']! + h['dokumen']!;

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              AppCard(
                child: Row(children: [
                  InitialsAvatar(profil?['nama_lengkap'] as String?, size: 48, bg: AppColors.navy, fg: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${_sapaan()}, ${namaDepan(profil?['nama_lengkap'] as String?)}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.navy)),
                      Text('Administrator • ${DateFormat('d MMMM y', 'id_ID').format(DateTime.now())}',
                          style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ]),
                  ),
                ]),
              ),
              const SectionHeader('Ringkasan'),
              SizedBox(
                height: 112,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  _Stat('Saldo Kas', rupiah(kas['saldo'] as num), 'Masuk bulan ini ${rupiah(kas['masuk_bulan_ini'] as num)}', AppColors.green),
                  _Stat('Barang Dipinjam', '${h['dipinjam']}', 'Sedang di tangan warga', AppColors.blue),
                  _Stat('Menunggu Tindakan', '$menunggu', 'Perlu ditinjau', AppColors.amber),
                ]),
              ),
              SectionHeader('Aktivitas Terbaru', actionLabel: 'Lihat semua', onAction: () => _buka(const AktivitasScreen())),
              if (akt.isEmpty)
                const AppCard(child: EmptyState(icon: Icons.timeline_outlined, title: 'Belum ada aktivitas'))
              else
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Column(children: [
                    for (int i = 0; i < akt.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: AppColors.border),
                      AktivitasTile(akt[i]),
                    ],
                  ]),
                ),
              const SectionHeader('Menu Pengurus'),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.55,
                children: [
                  _Menu(Icons.inventory_outlined, 'Approval Peminjaman', h['peminjaman']!, () => _buka(const ApprovalPeminjamanScreen())),
                  _Menu(Icons.account_balance_wallet_outlined, 'Manajemen Keuangan', h['iuran']!, () => _buka(const ManajemenKeuanganScreen())),
                  _Menu(Icons.campaign_outlined, 'Verifikasi Pengaduan', h['pengaduan']!, () => _buka(const VerifikasiPengaduanScreen())),
                  _Menu(Icons.folder_shared_outlined, 'Verifikasi Dokumen', h['dokumen']!, () => _buka(const DokumenAdminScreen())),
                  _Menu(Icons.groups_outlined, 'Data Warga & Keluarga', 0, () => _buka(const DataWargaScreen())),
                  _Menu(Icons.category_outlined, 'Kelola Inventaris', 0, () => _buka(const KelolaInventarisScreen())),
                  _Menu(Icons.event_outlined, 'Jadwal Kegiatan', 0, () => _buka(const JadwalScreen())),
                ],
              ),
              const SizedBox(height: 20),
            ]),
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String nilai;
  final String catatan;
  final Color warna;
  const _Stat(this.label, this.nilai, this.catatan, this.warna);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 190,
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        FittedBox(fit: BoxFit.scaleDown, child: Text(nilai, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.navy))),
        const SizedBox(height: 4),
        Text(catatan, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: warna, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _Menu extends StatelessWidget {
  final IconData icon;
  final String label;
  final int badge;
  final VoidCallback onTap;
  const _Menu(this.icon, this.label, this.badge, this.onTap);

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Stack(children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Icon(icon, color: AppColors.navy, size: 28),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.text)),
        ]),
        if (badge > 0)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(12)),
              child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
            ),
          ),
      ]),
    );
  }
}

/// Baris aktivitas (dipakai di dashboard & halaman aktivitas)
class AktivitasTile extends StatelessWidget {
  final JsonMap a;
  const AktivitasTile(this.a, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InitialsAvatar('${a['nama']}', size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${a['nama']}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
            Text('${a['desc']}', style: const TextStyle(fontSize: 13, color: AppColors.muted)),
            Text(jamMenit(a['at']), style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
          ]),
        ),
        StatusPill('${a['status']}'),
      ]),
    );
  }
}
