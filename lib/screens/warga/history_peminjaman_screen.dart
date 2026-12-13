import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/inventaris_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';

class HistoryPeminjamanScreen extends StatefulWidget {
  const HistoryPeminjamanScreen({super.key});

  @override
  State<HistoryPeminjamanScreen> createState() => _HistoryPeminjamanScreenState();
}

class _HistoryPeminjamanScreenState extends State<HistoryPeminjamanScreen> {
  late Future<List<JsonMap>> _future = PeminjamanRepo.riwayatSaya();
  void _reload() => setState(() => _future = PeminjamanRepo.riwayatSaya());

  String _judul(String s) {
    switch (s) {
      case 'Diterima':
        return 'Disetujui';
      case 'Selesai':
        return 'Selesai (sudah dikembalikan)';
      case 'Ditolak':
        return 'Ditolak';
      default:
        return 'Menunggu Persetujuan';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Riwayat Peminjaman', subtitle: 'Status pengajuan aset Anda'),
      body: AsyncBody<List<JsonMap>>(
        future: _future,
        onRetry: _reload,
        builder: (list) {
          if (list.isEmpty) {
            return const EmptyState(icon: Icons.history_rounded, title: 'Belum ada riwayat peminjaman');
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final p = list[i];
                final status = '${p['status']}';
                final tone = toneFor(status);
                final warna = tone == Tone.green
                    ? AppColors.green
                    : tone == Tone.red
                        ? AppColors.red
                        : AppColors.amber;
                final bg = tone == Tone.green
                    ? AppColors.greenBg
                    : tone == Tone.red
                        ? AppColors.redBg
                        : AppColors.amberBg;
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(tone == Tone.red ? Icons.cancel_outlined : tone == Tone.green ? Icons.check_circle_outline : Icons.schedule_rounded, color: warna),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_judul(status), style: TextStyle(fontWeight: FontWeight.w800, color: warna, fontSize: 16))),
                    ]),
                    const Divider(height: 22),
                    InfoRow('Aset', '${p['inventaris']?['nama_barang'] ?? 'Aset Warga'} (${p['jumlah_pinjam']} unit)'),
                    InfoRow('Periode', '${tanggalPendek(p['tanggal_pinjam'])} s/d ${tanggalPendek(p['tanggal_kembali'])}'),
                    if ((p['keperluan'] ?? '').toString().isNotEmpty) InfoRow('Keperluan', '${p['keperluan']}'),
                  ]),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
