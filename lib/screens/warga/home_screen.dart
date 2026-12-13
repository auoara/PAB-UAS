import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/auth_repo.dart';
import '../../services/kas_repo.dart';
import '../../services/komunitas_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';
import '../admin/admin_dashboard.dart';
import 'bayar_iuran_screen.dart';
import 'dokumen_screen.dart';
import 'jadwal_screen.dart';
import 'pengaduan_screen.dart';
import 'riwayat_kas_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onGoTab;
  const HomeScreen({super.key, required this.onGoTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<JsonMap> _future = _load();

  Future<JsonMap> _load() async {
    final r = await Future.wait<dynamic>([
      AuthRepo.profile(),
      KasRepo.ringkasan(),
      KasRepo.daftar(limit: 3),
      AgendaRepo.mendatang(limit: 2),
      IuranRepo.tagihanAktif(),
      IuranRepo.pembayaranSaya(),
    ]);
    return {'profil': r[0], 'ringkasan': r[1], 'kas': r[2], 'agenda': r[3], 'tagihan': r[4], 'bayar': r[5]};
  }

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    return AsyncBody<JsonMap>(
      future: _future,
      onRetry: _reload,
      builder: (d) {
        final profil = d['profil'] as JsonMap?;
        final ringkasan = d['ringkasan'] as JsonMap;
        final kas = d['kas'] as List<JsonMap>;
        final agenda = d['agenda'] as List<JsonMap>;
        final tagihan = d['tagihan'] as JsonMap?;
        final bayar = d['bayar'] as List<JsonMap>;
        final isAdmin = profil?['role'] == 'admin';

        // status tagihan aktif untuk warga ini
        String statusTagihan = 'Belum Dibayar';
        if (tagihan != null) {
          final p = bayar.where((b) => b['tagihan_id'] == tagihan['id'] && b['status'] != 'Ditolak');
          if (p.isNotEmpty) statusTagihan = p.first['status'] == 'Terverifikasi' ? 'Lunas' : 'Menunggu';
        }

        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(padding: EdgeInsets.zero, children: [
            // ---- header
            Container(
              padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 24, 20, 56),
              color: AppColors.navy,
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Halo, ${namaDepan(profil?['nama_lengkap'] as String?)}!',
                        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(DateFormat('EEEE, d MMMM y', 'id_ID').format(DateTime.now()),
                        style: const TextStyle(color: Colors.white70)),
                  ]),
                ),
                InitialsAvatar(profil?['nama_lengkap'] as String?, size: 44, bg: Colors.white, fg: AppColors.navy),
              ]),
            ),
            Transform.translate(
              offset: const Offset(0, -34),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // ---- saldo
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(18)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Row(children: [
                        Text('Total Saldo Kas RT', style: TextStyle(color: Colors.white70)),
                        Spacer(),
                        Icon(Icons.account_balance_wallet_outlined, color: Colors.white70, size: 20),
                      ]),
                      const SizedBox(height: 8),
                      Text(rupiah(ringkasan['saldo'] as num),
                          style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('Masuk bulan ini ${rupiah(ringkasan['masuk_bulan_ini'] as num)}',
                          style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  // ---- aksi cepat
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.82,
                    children: [
                      _Aksi(Icons.payments_outlined, 'Bayar\nIuran', () => pushPage(context, const BayarIuranScreen()).then((_) => _reload())),
                      _Aksi(Icons.inventory_2_outlined, 'Pinjam\nAset', () => widget.onGoTab(1)),
                      _Aksi(Icons.campaign_outlined, 'Pengaduan', () => pushPage(context, const PengaduanScreen())),
                      _Aksi(Icons.folder_open_outlined, 'Dokumen', () => pushPage(context, const DokumenScreen())),
                    ],
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: 'Buka Panel Admin',
                      icon: Icons.admin_panel_settings_outlined,
                      onPressed: () => pushPage(context, const AdminDashboard()),
                    ),
                  ],
                  // ---- tagihan
                  if (tagihan != null) ...[
                    const SectionHeader('Tagihan Iuran'),
                    AppCard(
                      onTap: () => pushPage(context, const BayarIuranScreen()).then((_) => _reload()),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Iuran RT - ${tagihan['periode']}',
                                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
                            const SizedBox(height: 2),
                            Text('${rupiah(tagihan['nominal'] as num)} • jatuh tempo ${tanggalPendek(tagihan['jatuh_tempo'])}',
                                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                          ]),
                        ),
                        StatusPill(statusTagihan),
                      ]),
                    ),
                  ],
                  // ---- arus kas
                  SectionHeader('Arus Saldo Kas',
                      actionLabel: 'Lihat semua', onAction: () => pushPage(context, const RiwayatKasScreen())),
                  if (kas.isEmpty)
                    const AppCard(child: EmptyState(icon: Icons.receipt_long_outlined, title: 'Belum ada transaksi kas'))
                  else
                    AppCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      child: Column(children: [
                        for (int i = 0; i < kas.length; i++) ...[
                          if (i > 0) const Divider(height: 1, color: AppColors.border),
                          KasTile(kas[i]),
                        ],
                      ]),
                    ),
                  // ---- jadwal
                  SectionHeader('Jadwal Kegiatan',
                      actionLabel: 'Lihat semua', onAction: () => pushPage(context, const JadwalScreen())),
                  if (agenda.isEmpty)
                    const AppCard(child: EmptyState(icon: Icons.event_busy_outlined, title: 'Belum ada kegiatan mendatang'))
                  else
                    for (final a in agenda) ...[
                      AgendaTile(a, onTap: () => pushPage(context, const JadwalScreen())),
                      const SizedBox(height: 8),
                    ],
                  const SizedBox(height: 20),
                ]),
              ),
            ),
          ]),
        );
      },
    );
  }
}

class _Aksi extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Aksi(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
      onTap: onTap,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: AppColors.navy, size: 26),
        const SizedBox(height: 6),
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.text, height: 1.2)),
      ]),
    );
  }
}

/// Satu baris transaksi kas (dipakai di beranda & riwayat kas)
class KasTile extends StatelessWidget {
  final JsonMap k;
  final VoidCallback? onTap;
  const KasTile(this.k, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    final masuk = k['tipe'] == 'masuk';
    final nominal = num.tryParse('${k['nominal']}') ?? 0;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: masuk ? AppColors.greenBg : AppColors.redBg, shape: BoxShape.circle),
            child: Icon(masuk ? Icons.south_west_rounded : Icons.north_east_rounded,
                size: 18, color: masuk ? AppColors.green : AppColors.red),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k['deskripsi']?.toString().isNotEmpty == true ? k['deskripsi'] : k['kategori'],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text, fontSize: 14)),
              Text('${k['kategori']} • ${tanggalPendek(k['tanggal'])}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ]),
          ),
          Text('${masuk ? '+' : '-'}${rupiah(nominal)}',
              style: TextStyle(fontWeight: FontWeight.w800, color: masuk ? AppColors.green : AppColors.red)),
        ]),
      ),
    );
  }
}

/// Kartu agenda kegiatan
class AgendaTile extends StatelessWidget {
  final JsonMap a;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  const AgendaTile(this.a, {super.key, this.onTap, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final d = toDate(a['tanggal']);
    return GestureDetector(
      onLongPress: onLongPress,
      child: AppCard(
        onTap: onTap,
        child: Row(children: [
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: AppColors.blueBg, borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Text(d == null ? '-' : '${d.day}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.navy)),
              Text(d == null ? '' : DateFormat('MMM', 'id_ID').format(d).toUpperCase(),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.blue)),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${a['nama_kegiatan']}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text)),
              const SizedBox(height: 2),
              Text('${a['jam'] ?? ''} • ${a['lokasi'] ?? ''}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ]),
          ),
          StatusPill('${a['status'] ?? 'Terjadwal'}'),
        ]),
      ),
    );
  }
}
