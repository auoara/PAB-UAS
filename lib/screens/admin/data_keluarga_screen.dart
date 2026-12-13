import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/komunitas_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';
import 'dokumen_admin_screen.dart';

class DataKeluargaScreen extends StatefulWidget {
  final String wargaId;
  const DataKeluargaScreen({super.key, required this.wargaId});

  @override
  State<DataKeluargaScreen> createState() => _DataKeluargaScreenState();
}

class _DataKeluargaScreenState extends State<DataKeluargaScreen> {
  late Future<JsonMap> _future = _load();

  Future<JsonMap> _load() async {
    final r = await Future.wait<dynamic>([WargaRepo.byId(widget.wargaId), KeluargaRepo.anggota(widget.wargaId)]);
    return {'warga': r[0], 'anggota': r[1]};
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _ubahRole(JsonMap w) async {
    final admin = w['role'] == 'admin';
    final ya = await konfirmasi(
      context,
      admin ? 'Cabut hak admin?' : 'Jadikan admin?',
      admin ? '${w['nama_lengkap']} tidak akan bisa lagi mengakses panel admin.' : '${w['nama_lengkap']} akan mendapat akses penuh ke panel admin.',
      ya: admin ? 'Cabut' : 'Jadikan Admin',
      bahaya: admin,
    );
    if (!ya) return;
    try {
      await WargaRepo.setRole(widget.wargaId, admin ? 'warga' : 'admin');
      if (!mounted) return;
      showMsg(context, 'Berhasil memperbarui status admin!');
      _reload();
    } catch (e) {
      if (mounted) showMsg(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Data Keluarga', subtitle: 'Data Warga RT 01/RW 02'),
      body: AsyncBody<JsonMap>(
        future: _future,
        onRetry: _reload,
        builder: (d) {
          final w = d['warga'] as JsonMap?;
          final anggota = d['anggota'] as List<JsonMap>;
          if (w == null) {
            return const EmptyState(icon: Icons.person_off_outlined, title: 'Data tidak ditemukan', text: 'Keluarga ini belum terdaftar atau telah dihapus.');
          }
          final admin = w['role'] == 'admin';
          return ListView(padding: const EdgeInsets.all(16), children: [
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                InitialsAvatar('${w['nama_lengkap']}', size: 60, bg: AppColors.navy, fg: Colors.white),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${w['nama_lengkap']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
                    Text('${w['alamat'] ?? '-'} • ${w['jumlah_anggota'] ?? 1} Anggota', style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                    Text('${w['no_hp'] ?? '-'}', style: const TextStyle(fontSize: 13, color: AppColors.navy, fontWeight: FontWeight.w600)),
                    Text('${w['email']}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ]),
                ),
              ]),
            ),
            const SectionHeader('Anggota Keluarga'),
            if (anggota.isEmpty)
              const EmptyState(icon: Icons.groups_outlined, title: 'Belum ada data anggota keluarga yang ditambahkan.')
            else
              for (final a in anggota)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    child: Column(children: [
                      InfoRow('Nama Lengkap', '${a['nama_lengkap']}'),
                      InfoRow('NIK', '${a['nik'] ?? '-'}'),
                      InfoRow('Status Hubungan', '${a['status_hubungan']}'),
                      InfoRow('Jenis Kelamin', '${a['jenis_kelamin']}'),
                    ]),
                  ),
                ),
            const SizedBox(height: 10),
            PrimaryButton(
              label: admin ? 'Cabut Hak Admin' : 'Jadikan Admin',
              icon: Icons.admin_panel_settings_outlined,
              color: admin ? AppColors.red : AppColors.navy,
              onPressed: () => _ubahRole(w),
            ),
            const SizedBox(height: 10),
            PrimaryButton(
              label: 'Lihat Dokumen Warga',
              icon: Icons.folder_open_outlined,
              color: AppColors.greyBg,
              textColor: AppColors.navy,
              onPressed: () => pushPage(context, DokumenAdminScreen(wargaId: widget.wargaId, judul: '${w['nama_lengkap']}')),
            ),
            const SizedBox(height: 20),
          ]);
        },
      ),
    );
  }
}
