import '../domain/entities/announcement.dart';

/// Sumber data pengumuman.
abstract class AnnouncementRemoteDataSource {
  /// Mengambil satu halaman (mulai dari 1). Mengembalikan list kosong jika habis.
  Future<List<Announcement>> fetchPage(int page);

  /// Mengambil seluruh data sekaligus (dipakai halaman baseline yang tidak dioptimasi).
  Future<List<Announcement>> fetchAll();
}

/// Mock API: menghasilkan [total] pengumuman dengan latensi jaringan simulasi.
/// Gambar diambil dari picsum.photos (resolusi besar vs thumbnail).
class MockAnnouncementRemoteDataSource implements AnnouncementRemoteDataSource {
  MockAnnouncementRemoteDataSource({
    this.total = 200,
    this.pageSize = 20,
    this.latency = const Duration(milliseconds: 600),
  });

  final int total;
  final int pageSize;
  final Duration latency;

  Announcement _build(int id) => Announcement(
        id: id,
        title: 'Pengumuman #$id',
        body: 'Informasi kegiatan kampus nomor $id. '
            'Harap dibaca oleh seluruh mahasiswa dan dosen terkait.',
        imageUrl: 'https://picsum.photos/seed/campus$id/1600/1000',
        thumbUrl: 'https://picsum.photos/seed/campus$id/300/200',
        date: DateTime(2026, 12, 1).subtract(Duration(days: id)),
      );

  @override
  Future<List<Announcement>> fetchPage(int page) async {
    await Future<void>.delayed(latency);
    final start = (page - 1) * pageSize;
    if (page < 1 || start >= total) return const [];
    final end = (start + pageSize) > total ? total : start + pageSize;
    return [for (var i = start; i < end; i++) _build(i + 1)];
  }

  @override
  Future<List<Announcement>> fetchAll() async {
    await Future<void>.delayed(latency);
    return [for (var i = 0; i < total; i++) _build(i + 1)];
  }
}
