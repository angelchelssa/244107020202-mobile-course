import 'package:campu_notify/features/announcement/data/announcement_remote_datasource.dart';
import 'package:campu_notify/features/announcement/presentation/providers/announcement_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        announcementRemoteProvider.overrideWithValue(
          MockAnnouncementRemoteDataSource(
            total: 45,
            pageSize: 20,
            latency: Duration.zero,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('loadNext memuat halaman bertahap sampai data habis', () async {
    final c = makeContainer();
    final n = c.read(announcementListProvider.notifier);

    await n.loadNext();
    expect(c.read(announcementListProvider).items.length, 20);

    await n.loadNext();
    expect(c.read(announcementListProvider).items.length, 40);

    await n.loadNext();
    expect(c.read(announcementListProvider).items.length, 45);

    await n.loadNext();
    expect(c.read(announcementListProvider).hasMore, isFalse);
    expect(c.read(announcementListProvider).items.length, 45);
  });

  test('loadNext tidak memuat ganda saat sedang loading', () async {
    final c = makeContainer();
    final n = c.read(announcementListProvider.notifier);

    await Future.wait([n.loadNext(), n.loadNext()]);
    expect(c.read(announcementListProvider).items.length, 20);
  });

  test('refresh mengembalikan daftar ke halaman pertama', () async {
    final c = makeContainer();
    final n = c.read(announcementListProvider.notifier);

    await n.loadNext();
    await n.loadNext();
    await n.refresh();

    final s = c.read(announcementListProvider);
    expect(s.items.length, 20);
    expect(s.page, 2);
    expect(s.isLoading, isFalse);
  });
}
