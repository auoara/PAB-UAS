import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/komunitas_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';

class VerifikasiPengaduanScreen extends StatefulWidget {
  const VerifikasiPengaduanScreen({super.key});

  @override
  State<VerifikasiPengaduanScreen> createState() => _VerifikasiPengaduanScreenState();
}

class _VerifikasiPengaduanScreenState extends State<VerifikasiPengaduanScreen> {
  String _tab = 'Menunggu';
  late Future<List<JsonMap>> _future = PengaduanRepo.semua(_tab);
  void _reload() => setState(() => _future = PengaduanRepo.semua(_tab));

  Future<void> _tanggapi(JsonMap p) async {
    final tanggapan = TextEditingController(text: '${p['tanggapan'] ?? ''}');
    String status = p['status'] == 'Menunggu' ? 'Diproses' : '${p['status']}';
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Tanggapi Laporan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
              const SizedBox(height: 4),
              Text('${p['judul']}', style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 14),
              AppDropdown<String>(
                label: 'Status laporan',
                value: status,
                items: const ['Diproses', 'Selesai', 'Ditolak'],
                onChanged: (v) => setSt(() => status = v),
              ),
              AppTextField(label: 'Tanggapan untuk warga', controller: tanggapan, hint: 'Contoh: Sudah kami teruskan ke petugas', maxLines: 3),
              PrimaryButton(label: 'Simpan', onPressed: () => Navigator.pop(ctx, true)),
            ]),
          ),
        ),
      ),
    );
    final t = tanggapan.text;
    tanggapan.dispose();
    if (ok != true) return;
    try {
      await PengaduanRepo.tanggapi((p['id'] as num).toInt(), status, t);
      if (!mounted) return;
      showMsg(context, 'Laporan diperbarui: $status');
      _reload();
    } catch (e) {
      if (mounted) showMsg(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Verifikasi Pengaduan', subtitle: 'Tindak lanjuti laporan warga'),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: FilterChips(
            options: const ['Menunggu', 'Diproses', 'Selesai', 'Ditolak'],
            selected: _tab,
            onSelected: (v) {
              _tab = v;
              _reload();
            },
          ),
        ),
        Expanded(
          child: AsyncBody<List<JsonMap>>(
            future: _future,
            onRetry: _reload,
            builder: (list) {
              if (list.isEmpty) return EmptyState(icon: Icons.campaign_outlined, title: 'Tidak ada laporan "$_tab"');
              return RefreshIndicator(
                onRefresh: () async => _reload(),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final p = list[i];
                    final foto = p['foto_url'] as String?;
                    return AppCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          InitialsAvatar('${p['warga']?['nama_lengkap']}', size: 38),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${p['warga']?['nama_lengkap'] ?? 'Warga'}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text('${p['kategori']} • ${tanggalPendek(p['created_at'])}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                            ]),
                          ),
                          StatusPill('${p['status']}'),
                        ]),
                        const SizedBox(height: 10),
                        Text('${p['judul']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        const SizedBox(height: 4),
                        Text('${p['deskripsi']}', style: const TextStyle(color: AppColors.text, height: 1.35)),
                        if (foto != null && foto.isNotEmpty)
                          TextButton.icon(onPressed: () => showImageDialog(context, foto), icon: const Icon(Icons.image_outlined, size: 18), label: const Text('Lihat foto')),
                        if ((p['tanggapan'] ?? '').toString().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text('Tanggapan: ${p['tanggapan']}', style: const TextStyle(fontSize: 13, color: AppColors.blue)),
                        ],
                        const SizedBox(height: 10),
                        PrimaryButton(label: p['status'] == 'Menunggu' ? 'Verifikasi & Tanggapi' : 'Ubah Tanggapan', icon: Icons.rate_review_outlined, onPressed: () => _tanggapi(p)),
                      ]),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
