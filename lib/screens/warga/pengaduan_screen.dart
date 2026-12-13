import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/komunitas_repo.dart';
import '../../services/storage_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';

/// Daftar pengaduan milik warga + tombol buat laporan baru.
class PengaduanScreen extends StatefulWidget {
  const PengaduanScreen({super.key});

  @override
  State<PengaduanScreen> createState() => _PengaduanScreenState();
}

class _PengaduanScreenState extends State<PengaduanScreen> {
  late Future<List<JsonMap>> _future = PengaduanRepo.saya();
  void _reload() => setState(() => _future = PengaduanRepo.saya());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Pengaduan', subtitle: 'Laporkan kejadian di lingkungan Anda'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await pushPage(context, const PengaduanFormScreen());
          if (mounted) _reload();
        },
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Buat laporan'),
      ),
      body: AsyncBody<List<JsonMap>>(
        future: _future,
        onRetry: _reload,
        builder: (list) {
          if (list.isEmpty) {
            return const EmptyState(icon: Icons.campaign_outlined, title: 'Belum ada laporan', text: 'Ketuk "Buat laporan" untuk melapor ke pengurus.');
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final p = list[i];
                final foto = p['foto_url'] as String?;
                return AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text('${p['judul']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
                      StatusPill('${p['status']}'),
                    ]),
                    const SizedBox(height: 2),
                    Text('${p['kategori']} • ${tanggalPendek(p['created_at'])}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    const SizedBox(height: 8),
                    Text('${p['deskripsi']}', style: const TextStyle(color: AppColors.text, height: 1.35)),
                    if (foto != null && foto.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => showImageDialog(context, foto),
                        icon: const Icon(Icons.image_outlined, size: 18),
                        label: const Text('Lihat foto'),
                      ),
                    if ((p['tanggapan'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: AppColors.blueBg, borderRadius: BorderRadius.circular(10)),
                        child: Text('Tanggapan pengurus: ${p['tanggapan']}', style: const TextStyle(fontSize: 13, color: AppColors.blue)),
                      ),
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

class PengaduanFormScreen extends StatefulWidget {
  const PengaduanFormScreen({super.key});

  @override
  State<PengaduanFormScreen> createState() => _PengaduanFormScreenState();
}

class _PengaduanFormScreenState extends State<PengaduanFormScreen> {
  final _form = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _desk = TextEditingController();
  String _kategori = 'Kebersihan';
  PickedImage? _foto;
  bool _loading = false;

  @override
  void dispose() {
    _judul.dispose();
    _desk.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      String? url;
      if (_foto != null) url = await StorageRepo.upload(_foto!, 'pengaduan');
      await PengaduanRepo.kirim(judul: _judul.text, kategori: _kategori, deskripsi: _desk.text, fotoUrl: url);
      if (!mounted) return;
      setState(() => _loading = false);
      await showSuccessDialog(context, 'Laporan Berhasil Dikirim!');
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMsg(context, 'Gagal mengirim laporan: ${errMsg(e)}', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Buat Laporan', subtitle: 'Laporkan kejadian di lingkungan Anda'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Buat laporan baru', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.navy)),
            const SizedBox(height: 4),
            const Text('Berikan informasi yang jelas agar pengurus dapat menindaklanjuti laporan dengan tepat.',
                style: TextStyle(color: AppColors.muted, height: 1.4)),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Judul Laporan',
              controller: _judul,
              hint: 'Contoh: Lampu jalan mati',
              validator: (v) => (v == null || v.trim().length < 4) ? 'Judul wajib diisi' : null,
            ),
            AppDropdown<String>(
              label: 'Kategori',
              value: _kategori,
              items: const ['Kebersihan', 'Keamanan', 'Infrastruktur', 'Sosial', 'Lainnya'],
              onChanged: (v) => setState(() => _kategori = v),
            ),
            AppTextField(
              label: 'Deskripsi Kejadian',
              controller: _desk,
              hint: 'Jelaskan lokasi, waktu, dan kronologi kejadian...',
              maxLines: 4,
              validator: (v) => (v == null || v.trim().length < 10) ? 'Deskripsi minimal 10 karakter' : null,
            ),
            const Text('Upload Foto (opsional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
            const SizedBox(height: 6),
            UploadBox(title: 'Pilih foto dari perangkat', hint: 'JPG atau PNG', picked: _foto, onChanged: (v) => setState(() => _foto = v)),
            const SizedBox(height: 10),
            const Text('Pastikan foto tidak memuat data pribadi warga lain tanpa izin.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 16),
            PrimaryButton(label: 'Kirim Laporan', onPressed: _kirim, loading: _loading),
          ]),
        ),
      ),
    );
  }
}
