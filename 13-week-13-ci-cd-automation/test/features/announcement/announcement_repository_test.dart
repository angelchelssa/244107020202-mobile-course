import 'package:campu_notify/features/announcement/data/announcement_remote_datasource.dart';
import 'package:campu_notify/features/announcement/data/announcement_repository.dart';
import 'package:campu_notify/features/announcement/domain/entities/announcement.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRemote implements AnnouncementRemoteDataSource {
  int calls = 0;
  bool fail = false;

  @override
  Future<List<Announcement>> fetchPage(int page) async {
    calls++;
    if (fail) throw Exception('network down');
    return [
      Announcement(
        id: page,
        title: 't$page',
        body: 'b',
        imageUrl: 'i',
        thumbUrl: 't',
        date: DateTime(2026),
      ),
    ];
  }

  @override
  Future<List<Announcement>> fetchAll() async => const [];
}

void main() {
  late _FakeRemote remote;
  late DateTime clock;
  late AnnouncementRepository repo;

  setUp(() {
    remote = _FakeRemote();
    clock = DateTime(2026, 12, 5, 10);
    repo = AnnouncementRepository(
      remote,
      ttl: const Duration(minutes: 2),
      now: () => clock,
    );
  });

  test(
    'request kedua dalam TTL memakai cache (tidak memanggil API lagi)',
    () async {
      await repo.getPage(1);
      await repo.getPage(1);
      expect(remote.calls, 1);
    },
  );

  test('setelah TTL lewat, data diambil ulang', () async {
    await repo.getPage(1);
    clock = clock.add(const Duration(minutes: 3));
    await repo.getPage(1);
    expect(remote.calls, 2);
  });

  test('forceRefresh selalu memanggil API', () async {
    await repo.getPage(1);
    await repo.getPage(1, forceRefresh: true);
    expect(remote.calls, 2);
  });

  test(
    'jika API gagal dan ada cache, cache dipakai sebagai fallback',
    () async {
      final first = await repo.getPage(1);
      remote.fail = true;
      final second = await repo.getPage(1, forceRefresh: true);
      expect(second, first);
    },
  );

  test('jika API gagal dan tidak ada cache, error dilempar', () async {
    remote.fail = true;
    expect(repo.getPage(1), throwsException);
  });

  test('cachedPage mengembalikan null sebelum ada data', () async {
    expect(repo.cachedPage(1), isNull);
    await repo.getPage(1);
    expect(repo.cachedPage(1), isNotNull);
  });
}
