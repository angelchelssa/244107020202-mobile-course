import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/announcement.dart';
import '../providers/announcement_providers.dart';
import '../widgets/announcement_tile.dart';

/// Versi TEROPTIMASI dari daftar pengumuman:
/// - `ListView.builder` (lazy) + `itemExtent` tetap agar layout murah.
/// - Pagination infinite scroll (20 item per halaman).
/// - Riverpod `select` pada AppBar (hanya rebuild saat jumlah item berubah).
/// - Pull-to-refresh dengan stale-while-revalidate.
/// - `dispose()` untuk ScrollController (cegah leak).
/// - Tidak ada timer yang memaksa rebuild.
class AnnouncementListPage extends ConsumerStatefulWidget {
  const AnnouncementListPage({super.key});

  @override
  ConsumerState<AnnouncementListPage> createState() =>
      _AnnouncementListPageState();
}

class _AnnouncementListPageState extends ConsumerState<AnnouncementListPage> {
  final _scrollController = ScrollController();

  static const double _itemExtent = 96;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    // Muat halaman pertama setelah frame pertama (hindari ubah state saat build).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(announcementListProvider.notifier).loadNext();
    });
  }

  void _onScroll() {
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      ref.read(announcementListProvider.notifier).loadNext();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _openDetail(Announcement a) => context.push('/pengumuman/${a.id}');

  Future<void> _onRefresh() =>
      ref.read(announcementListProvider.notifier).refresh();

  @override
  Widget build(BuildContext context) {
    // select: widget ini hanya rebuild saat state ini berubah, bukan tiap perubahan kecil.
    final itemCount = ref.watch(
      announcementListProvider.select((s) => s.items.length),
    );
    final hasMore = ref.watch(
      announcementListProvider.select((s) => s.hasMore),
    );
    final error = ref.watch(announcementListProvider.select((s) => s.error));

    return Scaffold(
      appBar: AppBar(title: Text('Pengumuman ($itemCount)')),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: itemCount == 0 && error == null
            ? const _LoadingView()
            : ListView.builder(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                itemExtent: _itemExtent,
                itemCount: itemCount + (hasMore || error != null ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index >= itemCount) {
                    return error != null
                        ? _ErrorRow(message: error)
                        : const Center(child: CircularProgressIndicator());
                  }
                  final item = ref.read(announcementListProvider).items[index];
                  return AnnouncementTile(
                    key: ValueKey(item.id),
                    announcement: item,
                    onTap: _openDetail,
                  );
                },
              ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class _ErrorRow extends StatelessWidget {
  const _ErrorRow({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Center(child: Text(message));
}
