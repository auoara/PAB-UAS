import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/komunitas_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';
import 'admin_dashboard.dart';

class AktivitasScreen extends StatefulWidget {
  const AktivitasScreen({super.key});

  @override
  State<AktivitasScreen> createState() => _AktivitasScreenState();
}

class _AktivitasScreenState extends State<AktivitasScreen> {
  late Future<List<JsonMap>> _future = AktivitasRepo.terbaru(limit: 60);
  void _reload() => setState(() => _future = AktivitasRepo.terbaru(limit: 60));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Aktivitas Terbaru', subtitle: 'Riwayat aktivitas warga'),
      body: AsyncBody<List<JsonMap>>(
        future: _future,
        onRetry: _reload,
        builder: (list) {
          if (list.isEmpty) {
            return const EmptyState(icon: Icons.timeline_outlined, title: 'Belum ada aktivitas', text: 'Aktivitas warga akan muncul di sini.');
          }
          // kelompokkan per hari
          final grup = <String, List<JsonMap>>{};
          for (final a in list) {
            grup.putIfAbsent(labelHari(a['at']), () => []).add(a);
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              for (final e in grup.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 8),
                  child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy, fontSize: 15)),
                ),
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Column(children: [
                    for (int i = 0; i < e.value.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: AppColors.border),
                      AktivitasTile(e.value[i]),
                    ],
                  ]),
                ),
                const SizedBox(height: 10),
              ],
            ]),
          );
        },
      ),
    );
  }
}
