import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/anime.dart';
import '../models/official_video.dart';
import '../screens/detail_screen.dart';
import '../screens/youtube_watch_screen.dart';
import 'time_text.dart';

Widget _header(BuildContext context, String title, {String? subtitle}) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
          if (subtitle != null)
            Text(subtitle,
                style: TextStyle(
                    fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ),
    );

/// Episode yang baru tayang (jadwal AniList, real-time).
class RecentlyAiredSection extends StatelessWidget {
  const RecentlyAiredSection({super.key, required this.future});
  final Future<List<AiringItem>> future;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(context, 'Baru Tayang', subtitle: 'Episode yang rilis 48 jam terakhir'),
        SizedBox(
          height: 250,
          child: FutureBuilder<List<AiringItem>>(
            future: future,
            builder: (context, snap) {
              if (snap.hasError) return Center(child: Text('Gagal memuat: ${snap.error}'));
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final items = snap.data!;
              if (items.isEmpty) return const Center(child: Text('Belum ada episode baru'));
              return ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) => AiringCard(item: items[i]),
              );
            },
          ),
        ),
      ],
    );
  }
}

class AiringCard extends StatelessWidget {
  const AiringCard({super.key, required this.item, this.upcoming = false});
  final AiringItem item;
  final bool upcoming;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final a = item.anime;
    return SizedBox(
      width: 120,
      child: InkWell(
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => DetailScreen(animeId: a.id))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                      imageUrl: a.poster, width: 120, height: 170, fit: BoxFit.cover),
                ),
                Positioned(
                  left: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                        color: cs.primary, borderRadius: BorderRadius.circular(6)),
                    child: Text('EP ${item.episode}',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(a.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            Text(upcoming ? clockText(item.airingAt) : agoText(item.airingAt),
                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

/// Episode gratis yang baru diunggah channel YouTube resmi.
class OfficialUploadsSection extends StatelessWidget {
  const OfficialUploadsSection({super.key, required this.future, required this.title});
  final Future<List<OfficialVideo>> future;
  final String title;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(context, title, subtitle: 'Gratis & legal dari channel resmi pemegang lisensi'),
        SizedBox(
          height: 190,
          child: FutureBuilder<List<OfficialVideo>>(
            future: future,
            builder: (context, snap) {
              if (!snap.hasData) return const Center(child: CircularProgressIndicator());
              final items = snap.data!;
              if (items.isEmpty) {
                return const Center(child: Text('Belum ada unggahan baru'));
              }
              return ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final v = items[i];
                  return SizedBox(
                    width: 220,
                    child: InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => YoutubeWatchScreen(
                              youtubeId: v.videoId, title: v.title, source: v.channelName),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: CachedNetworkImage(
                                imageUrl: v.thumbnail,
                                width: 220,
                                height: 124,
                                fit: BoxFit.cover),
                          ),
                          const SizedBox(height: 6),
                          Text(v.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          Text('${v.channelName} • ${agoText(v.published)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
