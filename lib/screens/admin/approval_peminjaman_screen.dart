import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/inventaris_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';

class ApprovalPeminjamanScreen extends StatefulWidget {
  const ApprovalPeminjamanScreen({super.key});

  @override
  State<ApprovalPeminjamanScreen> createState() => _ApprovalPeminjamanScreenState();
}

class _ApprovalPeminjamanScreenState extends State<ApprovalPeminjamanScreen> {
  late Future<List<JsonMap>> _future = PeminjamanRepo.semua();
  String _tab = 'Menunggu';
  static const _tabs = ['Menunggu', 'Diterima', 'Selesai', 'Ditolak'];

  void _reload() => setState(() => _future = PeminjamanRepo.semua());

  Future<void> _ubah(JsonMap p, String status, String pesan) async {
    if (status == 'Ditolak') {
      final ya = await konfirmasi(context, 'Tolak permintaan?', 'Peminjaman ${p['inventaris']?['nama_barang']} oleh ${p['warga']?['nama_lengkap']} akan ditolak.', ya: 'Tolak', bahaya: true);
      if (!ya) return;
    }
    try {
      await PeminjamanRepo.ubahStatus((p['id'] as num).toInt(), status);
      if (!mounted) return;
      showMsg(context, pesan);
      _reload();
    } catch (e) {
      if (mounted) showMsg(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Approval Peminjaman', subtitle: 'Tinjau permintaan warga'),
      body: AsyncBody<List<JsonMap>>(
        future: _future,
        onRetry: _reload,
        builder: (semua) {
          final counts = {for (final t in _tabs) t: semua.where((e) => e['status'] == t).length};
          final list = semua.where((e) => e['status'] == _tab).toList();
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: FilterChips(options: _tabs, selected: _tab, counts: counts, onSelected: (v) => setState(() => _tab = v)),
            ),
            Expanded(
              child: list.isEmpty
                  ? const EmptyState(icon: Icons.inbox_outlined, title: 'Tidak ada pengajuan', text: 'Belum ada pengajuan peminjaman di kategori ini.')
                  : RefreshIndicator(
                      onRefresh: () async => _reload(),
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          final p = list[i];
                          final status = '${p['status']}';
                          return AppCard(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                InitialsAvatar('${p['warga']?['nama_lengkap']}'),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('${p['warga']?['nama_lengkap'] ?? 'Warga'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                                    Text('Diajukan ${tanggalPendek(p['created_at'])}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                                  ]),
                                ),
                                StatusPill(status),
                              ]),
                              const Divider(height: 22),
                              Text('${p['inventaris']?['nama_barang'] ?? 'Barang'} • ${p['jumlah_pinjam']} unit', style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text('${tanggalPendek(p['tanggal_pinjam'])} s/d ${tanggalPendek(p['tanggal_kembali'])}', style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                              const SizedBox(height: 6),
                              Text.rich(TextSpan(children: [
                                const TextSpan(text: 'Keperluan: ', style: TextStyle(fontWeight: FontWeight.w700)),
                                TextSpan(text: (p['keperluan'] ?? '').toString().isEmpty ? 'Tidak ada keterangan' : '${p['keperluan']}'),
                              ]), style: const TextStyle(fontSize: 13, color: AppColors.text)),
                              if (status == 'Menunggu') ...[
                                const SizedBox(height: 12),
                                Row(children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _ubah(p, 'Ditolak', 'Permintaan ditolak.'),
                                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, side: const BorderSide(color: AppColors.red)),
                                      child: const Text('Tolak'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _ubah(p, 'Diterima', 'Permintaan disetujui!'),
                                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, foregroundColor: Colors.white, elevation: 0),
                                      child: const Text('Terima'),
                                    ),
                                  ),
                                ]),
                              ],
                              if (status == 'Diterima') ...[
                                const SizedBox(height: 12),
                                PrimaryButton(
                                  label: 'Tandai sudah dikembalikan',
                                  icon: Icons.assignment_turned_in_outlined,
                                  onPressed: () => _ubah(p, 'Selesai', 'Barang dikembalikan, stok diperbarui.'),
                                ),
                              ],
                            ]),
                          );
                        },
                      ),
                    ),
            ),
          ]);
        },
      ),
    );
  }
}
