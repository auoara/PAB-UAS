import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/komunitas_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';

/// Admin memeriksa dokumen warga. Jika [wargaId] diisi, hanya dokumen warga itu.
class DokumenAdminScreen extends StatefulWidget {
  final String? wargaId;
  final String? judul;
  const DokumenAdminScreen({super.key, this.wargaId, this.judul});

  @override
  State<DokumenAdminScreen> createState() => _DokumenAdminScreenState();
}

class _DokumenAdminScreenState extends State<DokumenAdminScreen> {
  late Future<List<JsonMap>> _future = DokumenRepo.semua(wargaId: widget.wargaId);
  void _reload() => setState(() => _future = DokumenRepo.semua(wargaId: widget.wargaId));

  Future<void> _verif(JsonMap d, bool valid) async {
    String? catatan;
    if (!valid) {
      final c = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Tolak dokumen'),
          content: TextField(controller: c, decoration: const InputDecoration(hintText: 'Alasan penolakan (mis. foto buram)')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Tolak')),
          ],
        ),
      );
      catatan = c.text.trim();
      c.dispose();
      if (ok != true) return;
    }
    try {
      await DokumenRepo.verifikasi((d['id'] as num).toInt(), valid: valid, catatan: catatan);
      if (!mounted) return;
      showMsg(context, valid ? 'Dokumen dinyatakan valid' : 'Dokumen ditolak');
      _reload();
    } catch (e) {
      if (mounted) showMsg(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, widget.judul == null ? 'Verifikasi Dokumen' : 'Dokumen ${widget.judul}', subtitle: 'Periksa kelengkapan dokumen warga'),
      body: AsyncBody<List<JsonMap>>(
        future: _future,
        onRetry: _reload,
        builder: (list) {
          if (list.isEmpty) return const EmptyState(icon: Icons.folder_off_outlined, title: 'Belum ada dokumen');
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final d = list[i];
                final menunggu = d['status'] == 'Menunggu';
                return AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      GestureDetector(
                        onTap: () => showImageDialog(context, d['file_url'] as String?),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            '${d['file_url']}',
                            width: 64,
                            height: 64,
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, s) => Container(width: 64, height: 64, color: AppColors.greyBg, child: const Icon(Icons.description_outlined)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${d['jenis']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${d['warga']?['nama_lengkap'] ?? ''}', style: const TextStyle(fontSize: 13, color: AppColors.text)),
                          Text(tanggalPendek(d['created_at']), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ]),
                      ),
                      StatusPill('${d['status']}'),
                    ]),
                    if ((d['catatan'] ?? '').toString().isNotEmpty)
                      Padding(padding: const EdgeInsets.only(top: 8), child: Text('Catatan: ${d['catatan']}', style: const TextStyle(fontSize: 12, color: AppColors.red))),
                    if (menunggu) ...[
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _verif(d, false),
                            style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, side: const BorderSide(color: AppColors.red)),
                            child: const Text('Tolak'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _verif(d, true),
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, foregroundColor: Colors.white, elevation: 0),
                            child: const Text('Valid'),
                          ),
                        ),
                      ]),
                    ],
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
