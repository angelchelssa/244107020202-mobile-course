import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../domain/entities/announcement.dart';

/// Item pengumuman sebagai widget terpisah:
/// - `const` constructor, hanya rebuild jika [announcement] berubah.
/// - [RepaintBoundary] mengisolasi repaint tiap item saat scroll.
/// - Thumbnail dari server + `memCacheWidth/Height` agar decode sesuai ukuran tampil.
/// - Cache disk lewat [CachedNetworkImage] (tidak download ulang).
class AnnouncementTile extends StatelessWidget {
  const AnnouncementTile({
    super.key,
    required this.announcement,
    required this.onTap,
  });

  final Announcement announcement;
  final ValueChanged<Announcement> onTap;

  static const double thumbSize = 72;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: ListTile(
          leading: CachedNetworkImage(
            imageUrl: announcement.thumbUrl,
            width: thumbSize,
            height: thumbSize,
            fit: BoxFit.cover,
            memCacheWidth: 150,
            memCacheHeight: 150,
            fadeInDuration: const Duration(milliseconds: 200),
            placeholder: (_, _) => const ColoredBox(
              color: Color(0xFFE0E0E0),
              child: SizedBox(width: thumbSize, height: thumbSize),
            ),
            errorWidget: (_, _, _) => const Icon(Icons.broken_image),
          ),
          title: Text(announcement.title),
          subtitle: Text(announcement.body, maxLines: 2),
          onTap: () => onTap(announcement),
        ),
      ),
    );
  }
}
