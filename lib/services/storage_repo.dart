import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;
import 'package:image_picker/image_picker.dart';
import '../core/env.dart';
import 'supa.dart';

/// Hasil memilih gambar dari galeri/kamera.
class PickedImage {
  final String name;
  final Uint8List bytes;
  PickedImage(this.name, this.bytes);
}

class StorageRepo {
  static final _picker = ImagePicker();

  static Future<PickedImage?> pick(ImageSource source) async {
    final x = await _picker.pickImage(source: source, maxWidth: 1600, imageQuality: 80);
    if (x == null) return null;
    final bytes = await x.readAsBytes();
    return PickedImage(x.name, bytes);
  }

  /// Unggah ke bucket `berkas` pada folder milik user, kembalikan URL publik.
  static Future<String> upload(PickedImage img, String folder) async {
    final id = uid;
    if (id == null) throw Exception('Sesi berakhir, silakan login ulang.');
    final ext = img.name.contains('.') ? img.name.split('.').last.toLowerCase() : 'jpg';
    final path = '$id/$folder/${DateTime.now().millisecondsSinceEpoch}.$ext';
    final mime = ext == 'png' ? 'image/png' : 'image/jpeg';
    await supa.storage.from(Env.bucket).uploadBinary(
          path,
          img.bytes,
          fileOptions: FileOptions(contentType: mime, upsert: true),
        );
    return supa.storage.from(Env.bucket).getPublicUrl(path);
  }
}
