import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/kas_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';
import 'home_screen.dart';

class RiwayatKasScreen extends StatefulWidget {
  const RiwayatKasScreen({super.key});

  @override
  State<RiwayatKasScreen> createState() => _RiwayatKasScreenState();
}

class _RiwayatKasScreenState extends State<RiwayatKasScreen> {
  late Future<List<JsonMap>> _future = KasRepo.daftar();
  late final List<DateTime> _bulanList = List.generate(6, (i) {
    final n = DateTime.now();
    return DateTime(n.year, n.month - i, 1);
  });
  DateTime? _bulan; // null = semua

  void _reload() => setState(() => _future = KasRepo.daftar());

  @override
  void initState() {
    super.initState();
    _bulan = _bulanList.first;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Riwayat Kas', subtitle: 'Transparansi kas warga'),
      body: AsyncBody<List<JsonMap>>(
        future: _future,
        onRetry: _reload,
        builder: (semua) {
          final list = semua.where((k) {
            if (_bulan == null) return true;
            final d = toDate(k['tanggal']);
            return d != null && d.year == _bulan!.year && d.month == _bulan!.month;
          }).toList();
          num masuk = 0, keluar = 0;
          for (final k in list) {
            final n = num.tryParse('${k['nominal']}') ?? 0;
            if (k['tipe'] == 'masuk') {
              masuk += n;
            } else {
              keluar += n;
            }
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Row(children: [
                const Expanded(child: Text('Riwayat Kas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<DateTime?>(
                      value: _bulan,
                      items: [
                        const DropdownMenuItem<DateTime?>(value: null, child: Text('Semua')),
                        for (final b in _bulanList)
                          DropdownMenuItem<DateTime?>(value: b, child: Text(DateFormat('MMMM y', 'id_ID').format(b))),
                      ],
                      onChanged: (v) => setState(() => _bulan = v),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _Ringkas('Pemasukan', masuk, AppColors.green, AppColors.greenBg)),
                const SizedBox(width: 10),
                Expanded(child: _Ringkas('Pengeluaran', keluar, AppColors.red, AppColors.redBg)),
              ]),
              const SizedBox(height: 14),
              if (list.isEmpty)
                const EmptyState(icon: Icons.receipt_long_outlined, title: 'Tidak ada transaksi', text: 'Belum ada catatan kas pada periode ini.')
              else
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Column(children: [
                    for (int i = 0; i < list.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: AppColors.border),
                      KasTile(list[i], onTap: () {
                        final url = list[i]['bukti_url'] as String?;
                        if (url != null && url.isNotEmpty) showImageDialog(context, url);
                      }),
                    ],
                  ]),
                ),
            ]),
          );
        },
      ),
    );
  }
}

class _Ringkas extends StatelessWidget {
  final String label;
  final num nilai;
  final Color fg;
  final Color bg;
  const _Ringkas(this.label, this.nilai, this.fg, this.bg);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 12, color: fg, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(rupiah(nilai), style: TextStyle(fontSize: 16, color: fg, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}
