import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/kas_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';

class VerifikasiIuranScreen extends StatefulWidget {
  const VerifikasiIuranScreen({super.key});

  @override
  State<VerifikasiIuranScreen> createState() => _VerifikasiIuranScreenState();
}

class _VerifikasiIuranScreenState extends State<VerifikasiIuranScreen> {
  String _filter = 'Menunggu';
  late Future<List<JsonMap>> _future = IuranRepo.semuaPembayaran(_filter);

  void _reload() => setState(() => _future = IuranRepo.semuaPembayaran(_filter));

  Future<void> _detail(JsonMap p) async {
    final catatan = TextEditingController();
    final hasil = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Bukti Transfer', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
            Text('${p['warga']?['nama_lengkap']} - ${tanggalPanjang(p['created_at'])}', style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 12),
            if ((p['bukti_url'] ?? '').toString().isNotEmpty)
              GestureDetector(
                onTap: () => showImageDialog(context, p['bukti_url'] as String?),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    '${p['bukti_url']}',
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => Container(height: 120, color: AppColors.greyBg, alignment: Alignment.center, child: const Text('Gambar tidak dapat dimuat')),
                  ),
                ),
              ),
            const SizedBox(height: 4),
            const Text('Ketuk gambar untuk memperbesar', style: TextStyle(fontSize: 11, color: AppColors.muted)),
            const SizedBox(height: 12),
            InfoRow('Nominal', rupiah(p['nominal'] as num)),
            InfoRow('Penerima', 'Kas RT 01 / RW 02'),
            InfoRow('Nama', '${p['warga']?['nama_lengkap']}'),
            InfoRow('Bulan tagihan', '${p['tagihan_iuran']?['periode'] ?? '-'}'),
            InfoRow('Status', '${p['status']}'),
            if (p['status'] == 'Menunggu') ...[
              const SizedBox(height: 12),
              AppTextField(label: 'Catatan (wajib jika menolak)', controller: catatan, hint: 'Contoh: Nominal tidak sesuai'),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      if (catatan.text.trim().isEmpty) {
                        showMsg(ctx, 'Isi catatan penolakan terlebih dahulu.', error: true);
                        return;
                      }
                      Navigator.pop(ctx, 'tolak');
                    },
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, side: const BorderSide(color: AppColors.red), minimumSize: const Size(0, 48)),
                    child: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, 'sah'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, foregroundColor: Colors.white, elevation: 0, minimumSize: const Size(0, 48)),
                    child: const Text('Verifikasi Sah'),
                  ),
                ),
              ]),
            ],
          ]),
        ),
      ),
    );
    final cat = catatan.text.trim();
    catatan.dispose();
    if (hasil == null) return;
    try {
      await IuranRepo.verifikasi((p['id'] as num).toInt(), sah: hasil == 'sah', catatan: cat.isEmpty ? null : cat);
      if (!mounted) return;
      await showSuccessDialog(
        context,
        hasil == 'sah' ? 'Kas berhasil ditambahkan' : 'Iuran Tidak Sah\nBerhasil Ditolak',
        gagal: hasil != 'sah',
        pesan: hasil == 'sah' ? '${rupiah(p['nominal'] as num)} dari ${p['warga']?['nama_lengkap']} tercatat di kas.' : null,
      );
      if (mounted) _reload();
    } catch (e) {
      if (mounted) showMsg(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Verifikasi Iuran Warga'),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: FilterChips(
            options: const ['Menunggu', 'Terverifikasi', 'Ditolak'],
            selected: _filter,
            onSelected: (v) {
              _filter = v;
              _reload();
            },
          ),
        ),
        Expanded(
          child: AsyncBody<List<JsonMap>>(
            future: _future,
            onRetry: _reload,
            builder: (list) {
              if (list.isEmpty) return EmptyState(icon: Icons.fact_check_outlined, title: 'Tidak ada iuran "$_filter"');
              return RefreshIndicator(
                onRefresh: () async => _reload(),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final p = list[i];
                    return AppCard(
                      onTap: () => _detail(p),
                      child: Row(children: [
                        InitialsAvatar('${p['warga']?['nama_lengkap']}'),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${p['warga']?['nama_lengkap'] ?? 'Warga'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text('NIK ${p['warga']?['nik'] ?? '-'} • ${p['tagihan_iuran']?['periode'] ?? ''}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                          ]),
                        ),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          StatusPill('${p['status']}'),
                          const SizedBox(height: 4),
                          Text(rupiah(p['nominal'] as num), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy)),
                        ]),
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
