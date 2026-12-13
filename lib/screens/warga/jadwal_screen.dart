import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/auth_repo.dart';
import '../../services/komunitas_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';
import 'home_screen.dart';

class JadwalScreen extends StatefulWidget {
  const JadwalScreen({super.key});

  @override
  State<JadwalScreen> createState() => _JadwalScreenState();
}

class _JadwalScreenState extends State<JadwalScreen> {
  late Future<JsonMap> _future = _load();
  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month, 1);

  Future<JsonMap> _load() async {
    final r = await Future.wait<dynamic>([AgendaRepo.semua(), AuthRepo.profile()]);
    return {'agenda': r[0], 'profil': r[1]};
  }

  void _reload() => setState(() => _future = _load());

  void _geser(int n) => setState(() => _bulan = DateTime(_bulan.year, _bulan.month + n, 1));

  Future<void> _tambah() async {
    final nama = TextEditingController();
    final jam = TextEditingController(text: '19.00');
    final lokasi = TextEditingController(text: 'Pos RT');
    final desk = TextEditingController();
    DateTime tgl = DateTime.now();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Tambah Kegiatan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
              const SizedBox(height: 14),
              AppTextField(label: 'Nama kegiatan', controller: nama, hint: 'Contoh: Kerja Bakti'),
              Row(children: [
                Expanded(child: AppTextField(label: 'Jam', controller: jam)),
                const SizedBox(width: 10),
                Expanded(child: AppTextField(label: 'Lokasi', controller: lokasi)),
              ]),
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text('Tanggal: ${tanggalPanjang(tgl)}'),
                onPressed: () async {
                  final d = await showDatePicker(
                      context: ctx, initialDate: tgl, firstDate: DateTime(2024), lastDate: DateTime(2035));
                  if (d != null) setSt(() => tgl = d);
                },
              ),
              const SizedBox(height: 14),
              AppTextField(label: 'Deskripsi (opsional)', controller: desk, maxLines: 2),
              PrimaryButton(
                label: 'Simpan',
                onPressed: () {
                  if (nama.text.trim().isEmpty) return;
                  Navigator.pop(ctx, true);
                },
              ),
            ]),
          ),
        ),
      ),
    );
    final data = [nama.text, jam.text, lokasi.text, desk.text];
    nama.dispose();
    jam.dispose();
    lokasi.dispose();
    desk.dispose();
    if (ok != true) return;
    try {
      await AgendaRepo.tambah(nama: data[0], tanggal: dbDate(tgl), jam: data[1], lokasi: data[2], deskripsi: data[3]);
      if (!mounted) return;
      showMsg(context, 'Kegiatan ditambahkan');
      _reload();
    } catch (e) {
      if (mounted) showMsg(context, errMsg(e), error: true);
    }
  }

  Future<void> _hapus(JsonMap a) async {
    final ya = await konfirmasi(context, 'Hapus kegiatan?', '${a['nama_kegiatan']}', ya: 'Hapus', bahaya: true);
    if (!ya) return;
    try {
      await AgendaRepo.hapus((a['id'] as num).toInt());
      if (mounted) _reload();
    } catch (e) {
      if (mounted) showMsg(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<JsonMap>(
      future: _future,
      builder: (context, snap) {
        final isAdmin = snap.hasData && (snap.data!['profil'] as JsonMap?)?['role'] == 'admin';
        return Scaffold(
          appBar: buildAppBar(context, 'Jadwal Kegiatan', subtitle: 'Jadwal aktivitas kewajiban warga'),
          floatingActionButton: isAdmin
              ? FloatingActionButton.extended(
                  onPressed: _tambah,
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add),
                  label: const Text('Kegiatan'),
                )
              : null,
          body: Builder(builder: (context) {
            if (snap.connectionState != ConnectionState.done) return const LoadingState();
            if (snap.hasError) return ErrorState(error: snap.error!, onRetry: _reload);
            final agenda = snap.data!['agenda'] as List<JsonMap>;
            final bulanIni = agenda.where((a) {
              final d = toDate(a['tanggal']);
              return d != null && d.year == _bulan.year && d.month == _bulan.month;
            }).toList();
            final hariAgenda = bulanIni.map((a) => toDate(a['tanggal'])!.day).toSet();

            return ListView(padding: const EdgeInsets.all(16), children: [
              _Kalender(bulan: _bulan, hariAgenda: hariAgenda, onGeser: _geser),
              const SizedBox(height: 14),
              if (bulanIni.isEmpty)
                const EmptyState(icon: Icons.event_busy_outlined, title: 'Belum ada kegiatan bulan ini')
              else
                for (final a in bulanIni) ...[
                  AgendaTile(a, onLongPress: isAdmin ? () => _hapus(a) : null),
                  const SizedBox(height: 8),
                ],
              if (isAdmin)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('Tahan lama kartu kegiatan untuk menghapus.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: AppColors.muted)),
                ),
              const SizedBox(height: 80),
            ]);
          }),
        );
      },
    );
  }
}

class _Kalender extends StatelessWidget {
  final DateTime bulan;
  final Set<int> hariAgenda;
  final ValueChanged<int> onGeser;
  const _Kalender({required this.bulan, required this.hariAgenda, required this.onGeser});

  @override
  Widget build(BuildContext context) {
    final offset = DateTime(bulan.year, bulan.month, 1).weekday % 7; // Minggu = 0
    final jumlahHari = DateTime(bulan.year, bulan.month + 1, 0).day;
    final now = DateTime.now();
    const hari = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
    return AppCard(
      child: Column(children: [
        Row(children: [
          IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => onGeser(-1)),
          Expanded(
            child: Text(DateFormat('MMMM y', 'id_ID').format(bulan),
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.navy)),
          ),
          IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => onGeser(1)),
        ]),
        Row(children: [
          for (final h in hari)
            Expanded(child: Center(child: Text(h, style: const TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w600)))),
        ]),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.2,
          children: [
            for (int i = 0; i < offset; i++) const SizedBox.shrink(),
            for (int d = 1; d <= jumlahHari; d++)
              Builder(builder: (context) {
                final adaAgenda = hariAgenda.contains(d);
                final hariIni = now.year == bulan.year && now.month == bulan.month && now.day == d;
                return Center(
                  child: Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: adaAgenda ? AppColors.navy : null,
                      shape: BoxShape.circle,
                      border: hariIni && !adaAgenda ? Border.all(color: AppColors.navy, width: 1.5) : null,
                    ),
                    child: Text('$d',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: adaAgenda || hariIni ? FontWeight.w800 : FontWeight.w500,
                            color: adaAgenda ? Colors.white : AppColors.text)),
                  ),
                );
              }),
          ],
        ),
      ]),
    );
  }
}
