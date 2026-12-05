// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
// Dimatikan sengaja: file ini adalah baseline tanpa optimasi const untuk profiling.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/announcement.dart';
import '../providers/announcement_providers.dart';

/// BASELINE: versi SENGAJA tidak dioptimasi, hanya untuk profiling "before".
/// Masalah yang disengaja:
/// 1. `ListView(children: ...)` membangun semua 200 item sekaligus (tanpa lazy loading).
/// 2. `Image.network` memuat gambar 1600x1000 untuk kotak 72px (decode besar, tanpa cache disk).
/// 3. Timer 1 detik memanggil setState di root, sehingga seluruh 200 item rebuild.
/// 4. Semua data diambil sekaligus tanpa pagination dan tanpa cache.
/// 5. Tidak ada `const`, `RepaintBoundary`, atau widget terpisah; closure baru tiap build.
class AnnouncementListBaselinePage extends ConsumerStatefulWidget {
  const AnnouncementListBaselinePage({super.key});

  @override
  ConsumerState<AnnouncementListBaselinePage> createState() =>
      _AnnouncementListBaselinePageState();
}

class _AnnouncementListBaselinePageState
    extends ConsumerState<AnnouncementListBaselinePage> {
  List<Announcement> _items = [];
  bool _loading = true;
  Timer? _clock;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    ref.read(announcementRemoteProvider).fetchAll().then((data) {
      if (!mounted) return;
      setState(() {
        _items = data;
        _loading = false;
      });
    });
    // Jam berdetak: memaksa rebuild seluruh halaman tiap detik.
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Baseline ${_now.hour}:${_now.minute.toString().padLeft(2, '0')}:'
          '${_now.second.toString().padLeft(2, '0')}',
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator())
          : ListView(
              children: _items.map((a) {
                return Card(
                  margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    leading: Image.network(
                      a.imageUrl,
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                    ),
                    title: Text(a.title),
                    subtitle: Text(a.body, maxLines: 2),
                    onTap: () => context.push('/pengumuman/${a.id}'),
                  ),
                );
              }).toList(),
            ),
    );
  }
}
