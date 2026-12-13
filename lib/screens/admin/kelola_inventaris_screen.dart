import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../core/format.dart';
import '../../services/inventaris_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';
import '../warga/katalog_screen.dart';

class KelolaInventarisScreen extends StatefulWidget {
  const KelolaInventarisScreen({super.key});

  @override
  State<KelolaInventarisScreen> createState() => _KelolaInventarisScreenState();
}

class _KelolaInventarisScreenState extends State<KelolaInventarisScreen> {
  late Future<List<JsonMap>> _future = InventarisRepo.semua();
  void _reload() => setState(() => _future = InventarisRepo.semua());

  /// [item] null = tambah baru
  Future<void> _form([JsonMap? item]) async {
    final nama = TextEditingController(text: '${item?['nama_barang'] ?? ''}');
    final desk = TextEditingController(text: '${item?['deskripsi'] ?? ''}');
    final stok = TextEditingController(text: '${item?['total_stok'] ?? 1}');
    final form = GlobalKey<FormState>();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item == null ? 'Tambah Barang' : 'Ubah Barang', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
              const SizedBox(height: 14),
              AppTextField(label: 'Nama barang', controller: nama, validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null),
              AppTextField(label: 'Deskripsi', controller: desk, maxLines: 2),
              AppTextField(
                label: 'Total stok',
                controller: stok,
                keyboard: TextInputType.number,
                formatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) => (int.tryParse(v ?? '') == null) ? 'Isi angka' : null,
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
    );
    final n = nama.text;
    final d = desk.text;
    final s = int.tryParse(stok.text) ?? 1;
    nama.dispose();
    desk.dispose();
    stok.dispose();
    if (ok != true) return;
    try {
      if (item == null) {
        await InventarisRepo.tambah(n, d, s);
      } else {
        await InventarisRepo.ubah(item, n, d, s);
      }
      if (!mounted) return;
      showMsg(context, 'Inventaris disimpan');
      _reload();
    } catch (e) {
      if (mounted) showMsg(context, errMsg(e), error: true);
    }
  }

  Future<void> _hapus(JsonMap item) async {
    final ya = await konfirmasi(context, 'Hapus barang?', '${item['nama_barang']} akan dihapus dari katalog.', ya: 'Hapus', bahaya: true);
    if (!ya) return;
    try {
      await InventarisRepo.hapus((item['id'] as num).toInt());
      if (mounted) _reload();
    } catch (e) {
      if (mounted) showMsg(context, 'Tidak bisa dihapus (mungkin masih punya riwayat peminjaman): ${errMsg(e)}', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Kelola Inventaris', subtitle: 'Aset bersama RT 01/RW 02'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Barang'),
      ),
      body: AsyncBody<List<JsonMap>>(
        future: _future,
        onRetry: _reload,
        builder: (list) {
          if (list.isEmpty) return const EmptyState(icon: Icons.inventory_2_outlined, title: 'Belum ada inventaris');
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final it = list[i];
              return AppCard(
                child: Row(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 64, height: 64, child: gambarBarangWidget(it))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${it['nama_barang']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('Tersedia ${it['stok_tersedia']} dari ${it['total_stok']} unit', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ]),
                  ),
                  IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _form(it)),
                  IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.red), onPressed: () => _hapus(it)),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}
