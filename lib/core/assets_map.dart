/// Gambar lokal untuk barang inventaris berdasarkan namanya.
String gambarBarang(String? nama) {
  final n = (nama ?? '').toLowerCase();
  if (n.contains('meja')) return 'assets/images/mejapanjang.png';
  if (n.contains('suara') || n.contains('sound') || n.contains('speaker')) {
    return 'assets/images/pengerassuara.png';
  }
  if (n.contains('tenda') || n.contains('dome')) return 'assets/images/tenda.png';
  return 'assets/images/kursilipat.png';
}
