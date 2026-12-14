/// Entitas pengumuman kampus (domain murni, tanpa dependensi Flutter).
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.imageUrl,
    required this.thumbUrl,
    required this.date,
  });

  final int id;
  final String title;
  final String body;

  /// Gambar resolusi penuh (besar). Dipakai halaman baseline.
  final String imageUrl;

  /// Thumbnail kecil dari server. Dipakai halaman teroptimasi.
  final String thumbUrl;
  final DateTime date;
}
