import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/komunitas_repo.dart';
import '../../services/storage_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';

/// Warga mengunggah dokumen (KK, KTP, dll.) untuk diverifikasi pengurus.
class DokumenScreen extends StatefulWidget {
  const DokumenScreen({super.key});

  @override
  State<DokumenScreen> createState() => _DokumenScreenState();
}

class _DokumenScreenState extends State<DokumenScreen> {
  late Future<List<JsonMap>> _future = DokumenRepo.saya();
  String _jenis = 'Kartu Keluarga (KK)';
  PickedImage? _file;
  bool _loading = false;

  void _reload() => setState(() => _future = DokumenRepo.saya());

  Future<void> _unggah() async {
    if (_file == null) {
      showMsg(context, 'Pilih foto/scan dokumen terlebih dahulu.', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final url = await StorageRepo.upload(_file!, 'dokumen');
      await DokumenRepo.tambah(_jenis, url);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _file = null;
      });
      showMsg(context, 'Dokumen terkirim, menunggu verifikasi pengurus.');
      _reload();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMsg(context, errMsg(e), error: true);
    }
  }

  Future<void> _hapus(JsonMap d) async {
    final ya = await konfirmasi(context, 'Hapus dokumen?', '${d['jenis']} akan dihapus.', ya: 'Hapus', bahaya: true);
    if (!ya) return;
    try {
      await DokumenRepo.hapus((d['id'] as num).toInt());
      if (mounted) _reload();
    } catch (e) {
      if (mounted) showMsg(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Dokumen Saya', subtitle: 'Unggah dokumen kependudukan'),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Unggah dokumen baru', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.navy)),
            const SizedBox(height: 14),
            AppDropdown<String>(
              label: 'Jenis dokumen',
              value: _jenis,
              items: const ['Kartu Keluarga (KK)', 'KTP', 'Akta Kelahiran', 'Surat Pengantar', 'Lainnya'],
              onChanged: (v) => setState(() => _jenis = v),
            ),
            UploadBox(title: 'Pilih foto / scan dokumen', hint: 'JPG atau PNG', picked: _file, onChanged: (v) => setState(() => _file = v)),
            const SizedBox(height: 14),
            PrimaryButton(label: 'Unggah Dokumen', icon: Icons.upload_file_outlined, loading: _loading, onPressed: _unggah),
          ]),
        ),
        const SectionHeader('Dokumen yang sudah diunggah'),
        AsyncBody<List<JsonMap>>(
          future: _future,
          onRetry: _reload,
          builder: (list) {
            if (list.isEmpty) return const EmptyState(icon: Icons.folder_off_outlined, title: 'Belum ada dokumen');
            return Column(children: [
              for (final d in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    onTap: () => showImageDialog(context, d['file_url'] as String?),
                    child: Row(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          '${d['file_url']}',
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                          errorBuilder: (c, e, s) => Container(width: 52, height: 52, color: AppColors.greyBg, child: const Icon(Icons.description_outlined)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${d['jenis']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(tanggalPendek(d['created_at']), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                          if ((d['catatan'] ?? '').toString().isNotEmpty)
                            Text('Catatan: ${d['catatan']}', style: const TextStyle(fontSize: 12, color: AppColors.red)),
                        ]),
                      ),
                      Column(children: [
                        StatusPill('${d['status']}'),
                        if (d['status'] == 'Menunggu')
                          InkWell(
                            onTap: () => _hapus(d),
                            child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.delete_outline, size: 20, color: AppColors.red)),
                          ),
                      ]),
                    ]),
                  ),
                ),
            ]);
          },
        ),
      ]),
    );
  }
}
