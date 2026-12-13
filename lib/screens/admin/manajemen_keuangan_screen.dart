import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/kas_repo.dart';
import '../../services/storage_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';
import '../warga/home_screen.dart';
import '../warga/riwayat_kas_screen.dart';
import 'verifikasi_iuran_screen.dart';

class ManajemenKeuanganScreen extends StatefulWidget {
  const ManajemenKeuanganScreen({super.key});

  @override
  State<ManajemenKeuanganScreen> createState() => _ManajemenKeuanganScreenState();
}

class _ManajemenKeuanganScreenState extends State<ManajemenKeuanganScreen> {
  late Future<JsonMap> _future = _load();
  final _form = GlobalKey<FormState>();
  final _nominal = TextEditingController();
  final _desk = TextEditingController();
  String _tipe = 'keluar';
  String _kategori = 'Perbaikan';
  PickedImage? _bukti;
  bool _loading = false;

  static const _kategoriKeluar = ['Perbaikan', 'Operasional', 'Listrik & Air', 'Acara RT', 'Lainnya'];
  static const _kategoriMasuk = ['Donasi', 'Sumbangan', 'Sewa Aset', 'Lainnya'];

  Future<JsonMap> _load() async {
    final r = await Future.wait<dynamic>([KasRepo.ringkasan(), KasRepo.daftar(limit: 8), IuranRepo.semuaPembayaran('Menunggu')]);
    return {'ringkasan': r[0], 'kas': r[1], 'menunggu': (r[2] as List).length};
  }

  void _reload() => setState(() => _future = _load());

  @override
  void dispose() {
    _nominal.dispose();
    _desk.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    final n = parseRupiah(_nominal.text);
    if (n <= 0) {
      showMsg(context, 'Nominal harus lebih dari 0.', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      String? url;
      if (_bukti != null) url = await StorageRepo.upload(_bukti!, 'kas');
      await KasRepo.tambah(tipe: _tipe, kategori: _kategori, deskripsi: _desk.text.trim(), nominal: n, buktiUrl: url);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _bukti = null;
      });
      _nominal.clear();
      _desk.clear();
      await showSuccessDialog(context, _tipe == 'keluar' ? 'Pengeluaran Berhasil\nDitambahkan' : 'Pemasukan Berhasil\nDitambahkan');
      if (mounted) _reload();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMsg(context, errMsg(e), error: true);
    }
  }

  Future<void> _buatTagihan() async {
    final periode = TextEditingController(text: DateFormat('MMMM y', 'id_ID').format(DateTime.now()));
    final nominal = TextEditingController(text: '15.000');
    DateTime tempo = DateTime.now().add(const Duration(days: 10));
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Buat Tagihan Iuran', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
              const SizedBox(height: 14),
              AppTextField(label: 'Periode', controller: periode, hint: 'Contoh: Desember 2026'),
              AppTextField(label: 'Nominal per warga', controller: nominal, keyboard: TextInputType.number, prefixText: 'Rp ', formatters: [RupiahInputFormatter()]),
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text('Jatuh tempo: ${tanggalPanjang(tempo)}'),
                onPressed: () async {
                  final d = await showDatePicker(context: ctx, initialDate: tempo, firstDate: DateTime(2024), lastDate: DateTime(2035));
                  if (d != null) setSt(() => tempo = d);
                },
              ),
              const SizedBox(height: 14),
              PrimaryButton(label: 'Buat Tagihan', onPressed: () => Navigator.pop(ctx, true)),
            ]),
          ),
        ),
      ),
    );
    final p = periode.text.trim();
    final n = parseRupiah(nominal.text);
    periode.dispose();
    nominal.dispose();
    if (ok != true) return;
    if (p.isEmpty || n <= 0) {
      if (mounted) showMsg(context, 'Periode dan nominal wajib diisi.', error: true);
      return;
    }
    try {
      await IuranRepo.buatTagihan(p, n, tempo);
      if (mounted) showMsg(context, 'Tagihan $p dibuat. Warga akan melihatnya di menu Bayar Iuran.');
    } catch (e) {
      if (mounted) showMsg(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kategoriList = _tipe == 'keluar' ? _kategoriKeluar : _kategoriMasuk;
    return Scaffold(
      appBar: buildAppBar(context, 'Manajemen Keuangan', subtitle: 'Pemasukan dan Pengeluaran RT'),
      body: AsyncBody<JsonMap>(
        future: _future,
        onRetry: _reload,
        builder: (d) {
          final r = d['ringkasan'] as JsonMap;
          final kas = d['kas'] as List<JsonMap>;
          final menunggu = d['menunggu'] as int;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Row(children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await pushPage(context, const VerifikasiIuranScreen());
                      if (mounted) _reload();
                    },
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: Text(menunggu > 0 ? 'Verifikasi Iuran ($menunggu)' : 'Verifikasi Iuran'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.navy, foregroundColor: Colors.white, elevation: 0, minimumSize: const Size(0, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _buatTagihan,
                    icon: const Icon(Icons.receipt_long_outlined, size: 18),
                    label: const Text('Buat Tagihan'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  ),
                ),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: _Sum('Saldo Saat Ini', rupiah(r['saldo'] as num), 'Masuk bulan ini ${rupiah(r['masuk_bulan_ini'] as num)}', AppColors.ink)),
                const SizedBox(width: 10),
                Expanded(child: _Sum('Pengeluaran Bulan Ini', rupiah(r['keluar_bulan_ini'] as num), 'Dari kas RT', AppColors.red)),
              ]),
              SectionHeader('Riwayat Kas', actionLabel: 'Semua', onAction: () => pushPage(context, const RiwayatKasScreen())),
              if (kas.isEmpty)
                const AppCard(child: EmptyState(icon: Icons.receipt_long_outlined, title: 'Belum ada riwayat tercatat'))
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
              const SectionHeader('Input Transaksi Kas'),
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _form,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: _TipeBtn('Pengeluaran', _tipe == 'keluar', () => setState(() { _tipe = 'keluar'; _kategori = _kategoriKeluar.first; }))),
                      const SizedBox(width: 8),
                      Expanded(child: _TipeBtn('Pemasukan Lain', _tipe == 'masuk', () => setState(() { _tipe = 'masuk'; _kategori = _kategoriMasuk.first; }))),
                    ]),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Nominal *',
                      controller: _nominal,
                      hint: 'Contoh: 150.000',
                      keyboard: TextInputType.number,
                      prefixText: 'Rp ',
                      formatters: [RupiahInputFormatter()],
                      validator: (v) => parseRupiah(v ?? '') <= 0 ? 'Nominal wajib diisi' : null,
                    ),
                    AppDropdown<String>(label: 'Kategori *', value: _kategori, items: kategoriList, onChanged: (v) => setState(() => _kategori = v)),
                    AppTextField(
                      label: 'Deskripsi *',
                      controller: _desk,
                      hint: 'Contoh: Perbaikan lampu jalan depan blok B',
                      validator: (v) => (v == null || v.trim().length < 3) ? 'Deskripsi wajib diisi' : null,
                    ),
                    UploadBox(title: 'Upload Bukti Transaksi (opsional)', hint: 'JPG atau PNG', picked: _bukti, onChanged: (v) => setState(() => _bukti = v)),
                    const SizedBox(height: 14),
                    PrimaryButton(label: _tipe == 'keluar' ? 'Simpan Pengeluaran' : 'Simpan Pemasukan', onPressed: _simpan, loading: _loading),
                  ]),
                ),
              ),
              const SizedBox(height: 20),
            ]),
          );
        },
      ),
    );
  }
}

class _Sum extends StatelessWidget {
  final String judul;
  final String nilai;
  final String sub;
  final Color bg;
  const _Sum(this.judul, this.nilai, this.sub, this.bg);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(judul, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 4),
        FittedBox(fit: BoxFit.scaleDown, child: Text(nilai, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800))),
        const SizedBox(height: 4),
        Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 11)),
      ]),
    );
  }
}

class _TipeBtn extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;
  const _TipeBtn(this.label, this.aktif, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: aktif ? AppColors.navy : AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: aktif ? AppColors.navy : AppColors.border),
        ),
        child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: aktif ? Colors.white : AppColors.muted)),
      ),
    );
  }
}
