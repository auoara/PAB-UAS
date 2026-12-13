import 'package:flutter/material.dart';
import '../../core/assets_map.dart';
import '../../core/theme.dart';
import '../../services/inventaris_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';
import 'form_peminjaman_screen.dart';
import 'history_peminjaman_screen.dart';

/// Gambar barang: foto dari database bila ada, jika tidak pakai gambar lokal.
Widget gambarBarangWidget(JsonMap item, {double? height, BoxFit fit = BoxFit.cover}) {
  final url = (item['foto_url'] ?? '').toString();
  if (url.isNotEmpty) {
    return Image.network(url, height: height, width: double.infinity, fit: fit,
        errorBuilder: (c, e, s) => Image.asset(gambarBarang(item['nama_barang']), height: height, width: double.infinity, fit: fit));
  }
  return Image.asset(gambarBarang(item['nama_barang']), height: height, width: double.infinity, fit: fit);
}

class KatalogScreen extends StatefulWidget {
  const KatalogScreen({super.key});

  @override
  State<KatalogScreen> createState() => _KatalogScreenState();
}

class _KatalogScreenState extends State<KatalogScreen> {
  late Future<List<JsonMap>> _future = InventarisRepo.semua();
  String _tab = 'Semua';
  String _q = '';

  void _reload() => setState(() => _future = InventarisRepo.semua());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(
        context,
        'Katalog Inventaris',
        subtitle: 'Aset bersama RT 01/RW 02',
        back: false,
        actions: [
          IconButton(
            tooltip: 'Riwayat peminjaman',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => pushPage(context, const HistoryPeminjamanScreen()),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _q = v),
            decoration: InputDecoration(
              hintText: 'Cari aset warga...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: AppColors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: FilterChips(options: const ['Semua', 'Tersedia', 'Habis'], selected: _tab, onSelected: (v) => setState(() => _tab = v)),
        ),
        Expanded(
          child: AsyncBody<List<JsonMap>>(
            future: _future,
            onRetry: _reload,
            builder: (items) {
              final list = items.where((e) {
                final stok = (e['stok_tersedia'] as num).toInt();
                final cocok = '${e['nama_barang']}'.toLowerCase().contains(_q.toLowerCase());
                if (_tab == 'Tersedia') return cocok && stok > 0;
                if (_tab == 'Habis') return cocok && stok == 0;
                return cocok;
              }).toList();
              if (list.isEmpty) {
                return const EmptyState(icon: Icons.search_off_rounded, title: 'Aset tidak ditemukan');
              }
              return RefreshIndicator(
                onRefresh: () async => _reload(),
                child: GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final it = list[i];
                    final stok = (it['stok_tersedia'] as num).toInt();
                    final ada = stok > 0;
                    return AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                            child: SizedBox(width: double.infinity, child: gambarBarangWidget(it)),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${it['nama_barang']}',
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                            const SizedBox(height: 2),
                            Text(ada ? '$stok unit tersedia' : 'Sedang dipinjam',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: ada ? AppColors.green : AppColors.red)),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              height: 36,
                              child: ElevatedButton(
                                onPressed: ada
                                    ? () => pushPage(context, FormPeminjamanScreen(item: it)).then((_) => _reload())
                                    : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFF59E0B),
                                  foregroundColor: const Color(0xFF78350F),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: const Text('Pinjam', style: TextStyle(fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ]),
                        ),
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
