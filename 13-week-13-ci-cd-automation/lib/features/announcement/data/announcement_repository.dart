import '../domain/entities/announcement.dart';
import 'announcement_remote_datasource.dart';

class _CacheEntry {
  _CacheEntry(this.items, this.savedAt);
  final List<Announcement> items;
  final DateTime savedAt;
}

/// Repository dengan cache in-memory (stale-while-revalidate):
/// - [cachedPage] memberi data lama seketika untuk ditampilkan lebih dulu.
/// - [getPage] memakai cache selama masih segar (TTL), kalau tidak fetch ulang.
/// - Jika fetch gagal dan ada cache, cache dipakai sebagai fallback.
class AnnouncementRepository {
  AnnouncementRepository(
    this._remote, {
    this.ttl = const Duration(minutes: 2),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final AnnouncementRemoteDataSource _remote;
  final Duration ttl;
  final DateTime Function() _now;
  final Map<int, _CacheEntry> _cache = {};

  List<Announcement>? cachedPage(int page) => _cache[page]?.items;

  bool _isFresh(_CacheEntry e) => _now().difference(e.savedAt) < ttl;

  Future<List<Announcement>> getPage(
    int page, {
    bool forceRefresh = false,
  }) async {
    final entry = _cache[page];
    if (!forceRefresh && entry != null && _isFresh(entry)) {
      return entry.items;
    }
    try {
      final fresh = await _remote.fetchPage(page);
      _cache[page] = _CacheEntry(fresh, _now());
      return fresh;
    } catch (_) {
      if (entry != null) return entry.items;
      rethrow;
    }
  }

  void clearCache() => _cache.clear();
}
