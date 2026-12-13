import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/komunitas_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';

/// Warga mengelola anggota keluarganya sendiri.
class KeluargaSayaScreen extends StatefulWidget {
  const KeluargaSayaScreen({super.key});

  @override
  State<KeluargaSayaScreen> createState() => _KeluargaSayaScreenState();
}

class _KeluargaSayaScreenState extends State<KeluargaSayaScreen> {
  late Future<List<JsonMap>> _future = KeluargaRepo.anggota(uid!);
  void _reload() => setState(() => _future = KeluargaRepo.anggota(uid!));

  Future<void> _tambah() async {
    final nama = TextEditingController();
    final nik = TextEditingController();
    String hubungan = 'Istri';
    String jk = 'Perempuan';
    final form = GlobalKey<FormState>();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Tambah Anggota Keluarga', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Nama Lengkap',
                  controller: nama,
                  validator: (v) => (v == null || v.trim().length < 3) ? 'Nama wajib diisi' : null,
                ),
                AppTextField(
                  label: 'NIK',
                  controller: nik,
                  keyboard: TextInputType.number,
                  formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(16)],
                  validator: (v) => (v == null || v.length != 16) ? 'NIK harus 16 digit' : null,
                ),
                AppDropdown<String>(
                  label: 'Status hubungan dalam keluarga',
                  value: hubungan,
                  items: const ['Istri', 'Suami', 'Anak', 'Orang Tua', 'Famili Lain'],
                  onChanged: (v) => setSt(() => hubungan = v),
                ),
                AppDropdown<String>(
                  label: 'Jenis kelamin',
                  value: jk,
                  items: const ['Laki-laki', 'Perempuan'],
                  onChanged: (v) => setSt(() => jk = v),
                ),
                PrimaryButton(
                  label: 'Simpan',
                  onPressed: () {
                    if (form.currentState!.validate()) Navigator.pop(ctx, true);
                  },
                ),
              ]),
            ),
          ),
        ),
      ),
    );
    final n = nama.text;
    final k = nik.text;
    nama.dispose();
    nik.dispose();
    if (ok != true) return;
    try {
      await KeluargaRepo.tambah(nama: n, nik: k, hubungan: hubungan, jenisKelamin: jk);
      if (mounted) {
        showMsg(context, 'Anggota keluarga ditambahkan');
        _reload();
      }
    } catch (e) {
      if (mounted) showMsg(context, errMsg(e), error: true);
    }
  }

  Future<void> _hapus(JsonMap a) async {
    final ya = await konfirmasi(context, 'Hapus anggota?', '${a['nama_lengkap']} akan dihapus dari data keluarga.', ya: 'Hapus', bahaya: true);
    if (!ya) return;
    try {
      await KeluargaRepo.hapus((a['id'] as num).toInt());
      if (mounted) _reload();
    } catch (e) {
      if (mounted) showMsg(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Anggota Keluarga', subtitle: 'Data keluarga Anda'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tambah,
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Tambah'),
      ),
      body: AsyncBody<List<JsonMap>>(
        future: _future,
        onRetry: _reload,
        builder: (list) {
          if (list.isEmpty) return const EmptyState(icon: Icons.groups_outlined, title: 'Belum ada data anggota keluarga');
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final a = list[i];
              final kepala = a['status_hubungan'] == 'Kepala Keluarga';
              return AppCard(
                child: Row(children: [
                  InitialsAvatar('${a['nama_lengkap']}'),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${a['nama_lengkap']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('NIK ${a['nik'] ?? '-'}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      Text('${a['status_hubungan']} • ${a['jenis_kelamin']}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ]),
                  ),
                  if (!kepala)
                    IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.red), onPressed: () => _hapus(a))
                  else
                    const StatusPill('Kepala', tone: Tone.blue),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}
