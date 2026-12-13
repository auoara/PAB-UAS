import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../services/komunitas_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';
import 'data_keluarga_screen.dart';

class DataWargaScreen extends StatefulWidget {
  const DataWargaScreen({super.key});

  @override
  State<DataWargaScreen> createState() => _DataWargaScreenState();
}

class _DataWargaScreenState extends State<DataWargaScreen> {
  late Future<List<JsonMap>> _future = WargaRepo.semua();
  String _q = '';
  void _reload() => setState(() => _future = WargaRepo.semua());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Data Warga', subtitle: 'Data Warga RT 01/RW 02'),
      body: AsyncBody<List<JsonMap>>(
        future: _future,
        onRetry: _reload,
        builder: (semua) {
          final q = _q.toLowerCase();
          final list = semua.where((w) {
            return '${w['nama_lengkap']}'.toLowerCase().contains(q) ||
                '${w['alamat'] ?? ''}'.toLowerCase().contains(q) ||
                '${w['no_hp'] ?? ''}'.contains(_q);
          }).toList();
          final totalWarga = semua.fold<int>(0, (s, w) => s + ((w['jumlah_anggota'] as num?)?.toInt() ?? 1));

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: InputDecoration(
                  hintText: 'Cari nama, alamat, atau nomor HP...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: AppColors.white,
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
                ),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: _Stat('$totalWarga', 'Total warga')),
                const SizedBox(width: 10),
                Expanded(child: _Stat('${semua.length}', 'Kepala keluarga')),
              ]),
              const SectionHeader('Daftar warga'),
              if (list.isEmpty)
                EmptyState(icon: Icons.search_off_rounded, title: 'Pencarian "$_q" tidak ditemukan')
              else
                for (final w in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      onTap: () async {
                        await pushPage(context, DataKeluargaScreen(wargaId: '${w['id']}'));
                        if (mounted) _reload();
                      },
                      child: Row(children: [
                        InitialsAvatar('${w['nama_lengkap']}', size: 46),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Flexible(child: Text('${w['nama_lengkap']}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800))),
                              if (w['role'] == 'admin') ...[const SizedBox(width: 6), const StatusPill('Admin', tone: Tone.blue)],
                            ]),
                            Text('${w['alamat'] ?? '-'} • ${w['jumlah_anggota'] ?? 1} Anggota', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                            Text('${w['no_hp'] ?? '-'}', style: const TextStyle(fontSize: 12, color: AppColors.navy, fontWeight: FontWeight.w600)),
                          ]),
                        ),
                        const Icon(Icons.chevron_right, color: AppColors.muted),
                      ]),
                    ),
                  ),
            ]),
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String nilai;
  final String label;
  const _Stat(this.nilai, this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(nilai, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ]),
    );
  }
}
