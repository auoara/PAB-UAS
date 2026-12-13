import 'package:flutter/material.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../services/inventaris_repo.dart';
import '../../services/supa.dart';
import '../../widgets/widgets.dart';
import 'history_peminjaman_screen.dart';
import 'katalog_screen.dart';

class FormPeminjamanScreen extends StatefulWidget {
  final JsonMap item;
  const FormPeminjamanScreen({super.key, required this.item});

  @override
  State<FormPeminjamanScreen> createState() => _FormPeminjamanScreenState();
}

class _FormPeminjamanScreenState extends State<FormPeminjamanScreen> {
  final _form = GlobalKey<FormState>();
  final _keperluan = TextEditingController();
  DateTime? _pinjam;
  DateTime? _kembali;
  int _jumlah = 1;
  bool _loading = false;
  bool _terkirim = false;

  int get _stok => (widget.item['stok_tersedia'] as num).toInt();

  @override
  void dispose() {
    _keperluan.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal(bool pinjam) async {
    final now = DateTime.now();
    final awal = pinjam ? now : (_pinjam ?? now);
    final d = await showDatePicker(
      context: context,
      initialDate: (pinjam ? _pinjam : _kembali) ?? awal,
      firstDate: DateTime(awal.year, awal.month, awal.day),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (d == null) return;
    setState(() {
      if (pinjam) {
        _pinjam = d;
        if (_kembali != null && _kembali!.isBefore(d)) _kembali = null;
      } else {
        _kembali = d;
      }
    });
  }

  Future<void> _kirim() async {
    if (!_form.currentState!.validate()) return;
    if (_pinjam == null || _kembali == null) {
      showMsg(context, 'Tanggal pinjam dan tanggal kembali wajib diisi.', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await PeminjamanRepo.ajukan(
        inventarisId: (widget.item['id'] as num).toInt(),
        jumlah: _jumlah,
        tanggalPinjam: dbDate(_pinjam!),
        tanggalKembali: dbDate(_kembali!),
        keperluan: _keperluan.text,
      );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _terkirim = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMsg(context, 'Gagal mengajukan peminjaman: ${errMsg(e)}', error: true);
    }
  }

  Widget _tanggalField(String label, DateTime? v, bool pinjam) {
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
        const SizedBox(height: 6),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _pilihTanggal(pinjam),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(children: [
              const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(v == null ? 'Pilih tanggal' : tanggalPendek(v),
                    style: TextStyle(color: v == null ? const Color(0xFF9CA3AF) : AppColors.text, fontSize: 13)),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nama = '${widget.item['nama_barang']}';
    return Scaffold(
      appBar: buildAppBar(context, 'Peminjaman Aset', subtitle: 'Lengkapi data peminjaman'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AppCard(
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(width: 80, height: 80, child: gambarBarangWidget(widget.item)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Aset dipilih', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  Text(nama, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
                  const SizedBox(height: 4),
                  Text('Tersedia • $_stok unit', style: const TextStyle(color: AppColors.green, fontWeight: FontWeight.w600, fontSize: 13)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          if (!_terkirim)
            Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _tanggalField('Tanggal Pinjam', _pinjam, true),
                  const SizedBox(width: 12),
                  _tanggalField('Tanggal Kembali', _kembali, false),
                ]),
                const SizedBox(height: 14),
                const Text('Jumlah Unit Dipinjam', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
                const SizedBox(height: 6),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: _jumlah > 1 ? () => setState(() => _jumlah--) : null,
                    ),
                    Text('$_jumlah', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: _jumlah < _stok ? () => setState(() => _jumlah++) : null,
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Deskripsi Keperluan',
                  controller: _keperluan,
                  hint: 'Contoh: Rapat koordinasi warga di balai RT.',
                  maxLines: 3,
                  validator: (v) => (v == null || v.trim().length < 5) ? 'Jelaskan keperluan peminjaman' : null,
                ),
                PrimaryButton(label: 'Ajukan Peminjaman', onPressed: _kirim, loading: _loading),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.blueBg, borderRadius: BorderRadius.circular(12)),
                  child: const Text('Pastikan melakukan peminjaman setidaknya 2 hari sebelum barang dibutuhkan.',
                      style: TextStyle(fontSize: 12, color: AppColors.blue)),
                ),
              ]),
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.amberBg, borderRadius: BorderRadius.circular(16)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Icon(Icons.schedule_rounded, color: AppColors.amber),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Menunggu Persetujuan', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.amber, fontSize: 16)),
                      Text('Hubungi pengurus jika belum dikonfirmasi', style: TextStyle(fontSize: 12, color: AppColors.amber)),
                    ]),
                  ),
                ]),
                const Divider(height: 24),
                InfoRow('Aset', '$nama ($_jumlah unit)'),
                InfoRow('Periode', '${tanggalPendek(_pinjam)} s/d ${tanggalPendek(_kembali)}'),
                InfoRow('Keperluan', _keperluan.text.trim()),
              ]),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Lihat Riwayat Peminjaman',
              color: const Color(0xFFF59E0B),
              textColor: const Color(0xFF78350F),
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const HistoryPeminjamanScreen()),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}
