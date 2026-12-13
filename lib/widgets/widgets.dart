import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../services/storage_repo.dart';

// ---------------------------------------------------------------- navigasi
Future<T?> pushPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

// ---------------------------------------------------------------- feedback
void showMsg(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text),
      backgroundColor: error ? AppColors.red : AppColors.navy,
      behavior: SnackBarBehavior.floating,
    ));
}

Future<bool> konfirmasi(BuildContext context, String judul, String pesan, {String ya = 'Ya', bool bahaya = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(judul),
      content: Text(pesan),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ya, style: TextStyle(color: bahaya ? AppColors.red : AppColors.navy, fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
  return r ?? false;
}

Future<void> showSuccessDialog(BuildContext context, String judul, {String? pesan, bool gagal = false}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: gagal ? AppColors.redBg : AppColors.greenBg, shape: BoxShape.circle),
            child: Icon(gagal ? Icons.close_rounded : Icons.check_rounded,
                size: 40, color: gagal ? AppColors.red : AppColors.green),
          ),
          const SizedBox(height: 16),
          Text(judul,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.navy)),
          if (pesan != null) ...[
            const SizedBox(height: 8),
            Text(pesan, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
          ],
          const SizedBox(height: 20),
          PrimaryButton(label: 'Lanjut', onPressed: () => Navigator.pop(ctx)),
        ]),
      ),
    ),
  );
}

void showImageDialog(BuildContext context, String? url) {
  if (url == null || url.isEmpty) {
    showMsg(context, 'Tidak ada gambar.', error: true);
    return;
  }
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: Stack(children: [
        InteractiveViewer(
          child: Image.network(
            url,
            fit: BoxFit.contain,
            loadingBuilder: (c, child, p) => p == null
                ? child
                : const SizedBox(height: 240, child: Center(child: CircularProgressIndicator())),
            errorBuilder: (c, e, s) => const SizedBox(
                height: 200, child: Center(child: Text('Gambar tidak dapat dimuat'))),
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: IconButton(
            icon: const Icon(Icons.close),
            style: IconButton.styleFrom(backgroundColor: Colors.white70),
            onPressed: () => Navigator.pop(ctx),
          ),
        ),
      ]),
    ),
  );
}

// ---------------------------------------------------------------- app bar
PreferredSizeWidget buildAppBar(BuildContext context, String title,
    {String? subtitle, List<Widget>? actions, bool back = true}) {
  return AppBar(
    automaticallyImplyLeading: false,
    leading: back
        ? IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.maybePop(context))
        : null,
    titleSpacing: back ? 0 : 16,
    title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.navy)),
      if (subtitle != null)
        Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w400)),
    ]),
    actions: actions,
    bottom: const PreferredSize(
      preferredSize: Size.fromHeight(1),
      child: Divider(height: 1, thickness: 1, color: AppColors.border),
    ),
  );
}

// ---------------------------------------------------------------- kartu & teks
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: child,
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 18, 0, 10),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.navy)),
        if (actionLabel != null)
          GestureDetector(
            onTap: onAction,
            child: Text(actionLabel!,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.blue)),
          ),
      ]),
    );
  }
}

class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const InfoRow(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 4, child: Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13))),
        Expanded(
            flex: 6,
            child: Text(value,
                textAlign: TextAlign.right,
                style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

// ---------------------------------------------------------------- status pill
enum Tone { green, amber, red, blue, grey }

Tone toneFor(String? status) {
  switch ((status ?? '').toLowerCase()) {
    case 'diterima':
    case 'terverifikasi':
    case 'valid':
    case 'selesai':
    case 'lunas':
      return Tone.green;
    case 'menunggu':
    case 'belum dibayar':
      return Tone.amber;
    case 'ditolak':
      return Tone.red;
    case 'diproses':
    case 'terjadwal':
      return Tone.blue;
    default:
      return Tone.grey;
  }
}

class StatusPill extends StatelessWidget {
  final String text;
  final Tone? tone;
  const StatusPill(this.text, {super.key, this.tone});

  @override
  Widget build(BuildContext context) {
    final t = tone ?? toneFor(text);
    late Color bg, fg;
    switch (t) {
      case Tone.green:
        bg = AppColors.greenBg;
        fg = AppColors.green;
        break;
      case Tone.amber:
        bg = AppColors.amberBg;
        fg = AppColors.amber;
        break;
      case Tone.red:
        bg = AppColors.redBg;
        fg = AppColors.red;
        break;
      case Tone.blue:
        bg = AppColors.blueBg;
        fg = AppColors.blue;
        break;
      case Tone.grey:
        bg = AppColors.greyBg;
        fg = AppColors.muted;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

class InitialsAvatar extends StatelessWidget {
  final String? nama;
  final double size;
  final Color bg;
  final Color fg;
  const InitialsAvatar(this.nama,
      {super.key, this.size = 42, this.bg = AppColors.blueBg, this.fg = AppColors.navy});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Text(inisial(nama), style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: size * 0.36)),
    );
  }
}

// ---------------------------------------------------------------- state view
class LoadingState extends StatelessWidget {
  const LoadingState({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? text;
  const EmptyState({super.key, this.icon = Icons.inbox_outlined, required this.title, this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 52, color: AppColors.border),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text, fontSize: 15)),
          if (text != null) ...[
            const SizedBox(height: 4),
            Text(text!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          ],
        ]),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const ErrorState({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.cloud_off_rounded, size: 52, color: AppColors.red),
          const SizedBox(height: 12),
          const Text('Gagal memuat data', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 4),
          Text(errMsg(error), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 16),
          OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Coba lagi')),
        ]),
      ),
    );
  }
}

/// FutureBuilder siap pakai: loading / error (+retry) / data.
class AsyncBody<T> extends StatelessWidget {
  final Future<T> future;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;
  const AsyncBody({super.key, required this.future, required this.onRetry, required this.builder});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return const LoadingState();
        if (snap.hasError) return ErrorState(error: snap.error!, onRetry: onRetry);
        return builder(snap.data as T);
      },
    );
  }
}

// ---------------------------------------------------------------- form
class AppTextField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboard;
  final bool obscure;
  final int maxLines;
  final bool readOnly;
  final IconData? icon;
  final String? prefixText;
  final List<TextInputFormatter>? formatters;
  final String? Function(String?)? validator;
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.keyboard,
    this.obscure = false,
    this.maxLines = 1,
    this.readOnly = false,
    this.icon,
    this.prefixText,
    this.formatters,
    this.validator,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hide = widget.obscure;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
        const SizedBox(height: 6),
        TextFormField(
          controller: widget.controller,
          obscureText: _hide,
          readOnly: widget.readOnly,
          maxLines: widget.obscure ? 1 : widget.maxLines,
          keyboardType: widget.keyboard,
          inputFormatters: widget.formatters,
          validator: widget.validator,
          style: TextStyle(color: widget.readOnly ? AppColors.muted : AppColors.text),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
            prefixText: widget.prefixText,
            prefixIcon: widget.icon == null ? null : Icon(widget.icon, size: 20, color: const Color(0xFF9CA3AF)),
            suffixIcon: widget.obscure
                ? IconButton(
                    icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        size: 20, color: AppColors.navy),
                    onPressed: () => setState(() => _hide = !_hide),
                  )
                : null,
            filled: true,
            fillColor: widget.readOnly ? AppColors.greyBg : AppColors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.navy, width: 1.5)),
            errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.red)),
            focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.red, width: 1.5)),
          ),
        ),
      ]),
    );
  }
}

class AppDropdown<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<T> items;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  const AppDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    String Function(T)? labelOf,
  }) : labelOf = labelOf ?? _defaultLabel;

  static String _defaultLabel(Object? v) => '$v';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              items: items.map((e) => DropdownMenuItem<T>(value: e, child: Text(labelOf(e)))).toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ),
      ]),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final Color? color;
  final Color? textColor;
  final IconData? icon;
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.color,
    this.textColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color ?? AppColors.navy,
          foregroundColor: textColor ?? Colors.white,
          disabledBackgroundColor: (color ?? AppColors.navy).withAlpha(140),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: loading
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
                Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ]),
      ),
    );
  }
}

/// Kotak pesan sukses/gagal di dalam form (login, daftar)
class MessageBox extends StatelessWidget {
  final String text;
  final bool error;
  const MessageBox(this.text, {super.key, this.error = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: error ? AppColors.redBg : AppColors.greenBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: TextStyle(fontSize: 13, color: error ? const Color(0xFFB91C1C) : const Color(0xFF15803D))),
    );
  }
}

/// Area upload gambar (galeri / kamera)
class UploadBox extends StatelessWidget {
  final String title;
  final String hint;
  final PickedImage? picked;
  final ValueChanged<PickedImage?> onChanged;
  const UploadBox({super.key, required this.title, required this.hint, required this.picked, required this.onChanged});

  Future<void> _pick(BuildContext context) async {
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Pilih dari galeri'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Ambil foto'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
        ]),
      ),
    );
    if (src == null) return;
    try {
      final img = await StorageRepo.pick(src);
      if (img != null) onChanged(img);
    } catch (e) {
      if (context.mounted) showMsg(context, 'Tidak dapat membuka gambar: ${errMsg(e)}', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final has = picked != null;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _pick(context),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: has ? AppColors.navy : const Color(0xFFCBD5E1), width: 1.4),
        ),
        child: has
            ? Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(picked!.bytes, width: 64, height: 64, fit: BoxFit.cover),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(picked!.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const Text('Ketuk untuk mengganti gambar', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  ]),
                ),
                IconButton(icon: const Icon(Icons.close), onPressed: () => onChanged(null)),
              ])
            : Column(children: [
                const Icon(Icons.cloud_upload_outlined, size: 32, color: AppColors.navy),
                const SizedBox(height: 6),
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                Text(hint, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
      ),
    );
  }
}

/// Chip filter horizontal (Semua / Tersedia / Dipinjam, dst.)
class FilterChips extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;
  final Map<String, int>? counts;
  const FilterChips({super.key, required this.options, required this.selected, required this.onSelected, this.counts});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final o = options[i];
          final on = o == selected;
          final c = counts?[o];
          return GestureDetector(
            onTap: () => onSelected(o),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? AppColors.navy : AppColors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: on ? AppColors.navy : AppColors.border),
              ),
              child: Text(c == null ? o : '$o ($c)',
                  style: TextStyle(color: on ? Colors.white : AppColors.muted, fontWeight: FontWeight.w600, fontSize: 13)),
            ),
          );
        },
      ),
    );
  }
}
