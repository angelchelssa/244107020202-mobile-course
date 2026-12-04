import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/announcement_remote_datasource.dart';
import '../../data/announcement_repository.dart';
import '../../domain/entities/announcement.dart';

final announcementRemoteProvider = Provider<AnnouncementRemoteDataSource>(
  (ref) => MockAnnouncementRemoteDataSource(),
);

final announcementRepositoryProvider = Provider<AnnouncementRepository>(
  (ref) => AnnouncementRepository(ref.watch(announcementRemoteProvider)),
);

class AnnouncementListState {
  const AnnouncementListState({
    this.items = const [],
    this.page = 1,
    this.isLoading = false,
    this.hasMore = true,
    this.error,
  });

  final List<Announcement> items;

  /// Halaman berikutnya yang akan dimuat.
  final int page;
  final bool isLoading;
  final bool hasMore;
  final String? error;

  AnnouncementListState copyWith({
    List<Announcement>? items,
    int? page,
    bool? isLoading,
    bool? hasMore,
    String? error,
    bool clearError = false,
  }) =>
      AnnouncementListState(
        items: items ?? this.items,
        page: page ?? this.page,
        isLoading: isLoading ?? this.isLoading,
        hasMore: hasMore ?? this.hasMore,
        error: clearError ? null : (error ?? this.error),
      );
}

/// Pagination (infinite scroll) + pull-to-refresh dengan stale-while-revalidate.
class AnnouncementListNotifier extends Notifier<AnnouncementListState> {
  @override
  AnnouncementListState build() => const AnnouncementListState();

  AnnouncementRepository get _repo => ref.read(announcementRepositoryProvider);

  Future<void> loadNext() async {
    if (state.isLoading || !state.hasMore) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final page = state.page;
      final newItems = await _repo.getPage(page);
      state = state.copyWith(
        items: [...state.items, ...newItems],
        page: page + 1,
        hasMore: newItems.isNotEmpty,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Gagal memuat pengumuman. Tarik untuk mencoba lagi.',
      );
    }
  }

  /// Stale-while-revalidate: tampilkan cache halaman 1 lebih dulu,
  /// lalu ambil data baru di belakang layar dan ganti.
  Future<void> refresh() async {
    final stale = _repo.cachedPage(1);
    state = AnnouncementListState(
      items: stale ?? const [],
      page: stale == null ? 1 : 2,
      isLoading: true,
      hasMore: true,
    );
    try {
      final fresh = await _repo.getPage(1, forceRefresh: true);
      state = AnnouncementListState(
        items: fresh,
        page: 2,
        hasMore: fresh.isNotEmpty,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Gagal menyegarkan pengumuman.',
      );
    }
  }
}

final announcementListProvider =
    NotifierProvider<AnnouncementListNotifier, AnnouncementListState>(
  AnnouncementListNotifier.new,
);
