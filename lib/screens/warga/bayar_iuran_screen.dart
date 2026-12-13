import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/env.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/kas_repo.dart';
import '../../services/storage_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';

class BayarIuranScreen extends StatefulWidget {
  const BayarIuranScreen({super.key});

  @override
  State<BayarIuranScreen> createState() => _BayarIuranScreenState();
}

class _BayarIuranScreenState extends State<BayarIuranScreen> {
  late Future<JsonMap> _future = _load();
  final _nominal = TextEditingController();
  PickedImage? _bukti;
  bool _loading = false;
  bool _tersalin = false;
  int? _tagihanDiisi;

  Future<JsonMap> _load() async {
    final r = await Future.wait<dynamic>([IuranRepo.tagihanAktif(), IuranRepo.pembayaranSaya()]);
    return {'tagihan': r[0], 'bayar': r[1]};
  }

  void _reload() => setState(() => _future = _load());

  @override
  void dispose() {
    _nominal.dispose();
    super.dispose();
  }

  Future<void> _salin() async {
    await Clipboard.setData(const ClipboardData(text: Env.bankAccountNo));
    setState(() => _tersalin = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _tersalin = false);
  }

  Future<void> _kirim(JsonMap tagihan) async {
    final nominal = parseRupiah(_nominal.text);
    if (nominal <= 0) {
      showMsg(context, 'Mohon masukkan nominal pembayaran terlebih dahulu.', error: true);
      return;
    }
    if (_bukti == null) {
      showMsg(context, 'Upload bukti transfer terlebih dahulu.', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final url = await StorageRepo.upload(_bukti!, 'iuran');
      await IuranRepo.kirimBukti(tagihanId: (tagihan['id'] as num).toInt(), nominal: nominal, buktiUrl: url);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _bukti = null;
      });
      await showSuccessDialog(context, 'Bukti terkirim', pesan: 'Pengurus akan memverifikasi maksimal 1 x 24 jam.');
      if (mounted) _reload();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMsg(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context, 'Bayar Iuran', subtitle: 'Konfirmasi Pembayaran Warga'),
      body: AsyncBody<JsonMap>(
        future: _future,
        onRetry: _reload,
        builder: (d) {
          final tagihan = d['tagihan'] as JsonMap?;
          final bayar = d['bayar'] as List<JsonMap>;
          if (tagihan == null) {
            return const EmptyState(icon: Icons.receipt_long_outlined, title: 'Belum ada tagihan aktif', text: 'Pengurus belum membuat tagihan iuran.');
          }
          final tagihanId = (tagihan['id'] as num).toInt();
          final aktif = bayar.where((b) => b['tagihan_id'] == tagihanId && b['status'] != 'Ditolak').toList();
          final ditolak = bayar.where((b) => b['tagihan_id'] == tagihanId && b['status'] == 'Ditolak').toList();
          final sudahBayar = aktif.isNotEmpty;
          final status = sudahBayar ? (aktif.first['status'] == 'Terverifikasi' ? 'Lunas' : 'Menunggu Verifikasi') : 'Belum Dibayar';

          if (_tagihanDiisi != tagihanId) {
            _nominal.text = NumberFormatHelper.ribuan((tagihan['nominal'] as num).toInt());
            _tagihanDiisi = tagihanId;
          }

          return ListView(padding: const EdgeInsets.all(16), children: [
            // ---- tagihan
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(18)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Text('Tagihan Aktif', style: TextStyle(color: Colors.white70)),
                  const Spacer(),
                  StatusPill(status, tone: status == 'Lunas' ? Tone.green : status == 'Belum Dibayar' ? Tone.red : Tone.amber),
                ]),
                const SizedBox(height: 10),
                Text('Iuran RT - ${tagihan['periode']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 4),
                Text(rupiah(tagihan['nominal'] as num), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Batas pembayaran ${tanggalPanjang(tagihan['jatuh_tempo'])}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
            const SizedBox(height: 14),
            // ---- rekening
            AppCard(
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: AppColors.blueBg, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.account_balance_outlined, color: AppColors.navy),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Rekening Tujuan', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                    Text('${Env.bankName} - ${Env.bankAccountName}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(Env.bankAccountNo, style: const TextStyle(letterSpacing: 1.2, color: AppColors.navy, fontWeight: FontWeight.w700)),
                  ]),
                ),
                TextButton.icon(
                  onPressed: _salin,
                  icon: Icon(_tersalin ? Icons.check : Icons.copy_rounded, size: 16),
                  label: Text(_tersalin ? 'Tersalin!' : 'Salin'),
                ),
              ]),
            ),
            if (ditolak.isNotEmpty && !sudahBayar) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.redBg, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  'Pembayaran sebelumnya ditolak${(ditolak.first['catatan'] ?? '').toString().isNotEmpty ? ': ${ditolak.first['catatan']}' : '.'} Silakan kirim ulang bukti yang benar.',
                  style: const TextStyle(color: AppColors.red, fontSize: 13),
                ),
              ),
            ],
            const SizedBox(height: 18),
            if (!sudahBayar) ...[
              AppTextField(
                label: 'Nominal *',
                controller: _nominal,
                keyboard: TextInputType.number,
                prefixText: 'Rp ',
                formatters: [RupiahInputFormatter()],
              ),
              const Text('Bukti Pembayaran', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
              const SizedBox(height: 6),
              UploadBox(
                title: 'Upload Bukti Transfer',
                hint: 'JPG atau PNG, dari galeri atau kamera',
                picked: _bukti,
                onChanged: (v) => setState(() => _bukti = v),
              ),
              const SizedBox(height: 10),
              const Text('Konfirmasi akan diverifikasi pengurus maksimal 1 x 24 jam.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 14),
              PrimaryButton(label: 'Kirim Konfirmasi', icon: Icons.send_rounded, loading: _loading, onPressed: () => _kirim(tagihan)),
            ] else
              PrimaryButton(
                label: status == 'Lunas' ? 'Iuran Sudah Lunas' : 'Bukti Terkirim - Menunggu Verifikasi',
                color: AppColors.green,
                onPressed: null,
              ),
            // ---- riwayat
            if (bayar.isNotEmpty) ...[
              const SectionHeader('Riwayat Pembayaran Saya'),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Column(children: [
                  for (int i = 0; i < bayar.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: AppColors.border),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Iuran ${bayar[i]['tagihan_iuran']?['periode'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      subtitle: Text('${rupiah(bayar[i]['nominal'] as num)} • ${tanggalPendek(bayar[i]['created_at'])}', style: const TextStyle(fontSize: 12)),
                      trailing: StatusPill('${bayar[i]['status']}'),
                      onTap: () => showImageDialog(context, bayar[i]['bukti_url'] as String?),
                    ),
                  ],
                ]),
              ),
            ],
            const SizedBox(height: 20),
          ]);
        },
      ),
    );
  }
}

/// Pembantu kecil agar angka awal tampil dengan pemisah ribuan.
class NumberFormatHelper {
  static String ribuan(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}
