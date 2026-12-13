import 'package:supabase_flutter/supabase_flutter.dart';

/// Akses cepat ke client Supabase.
SupabaseClient get supa => Supabase.instance.client;

/// ID user yang sedang login (null jika belum login).
String? get uid => supa.auth.currentUser?.id;

typedef JsonMap = Map<String, dynamic>;

List<JsonMap> asRows(dynamic data) =>
    (data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
