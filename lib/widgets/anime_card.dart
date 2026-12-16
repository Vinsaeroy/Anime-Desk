import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/anime.dart';
import '../screens/detail_screen.dart';

class AnimeCard extends StatelessWidget {
  const AnimeCard({super.key, required this.anime, this.width = 120});
  final Anime anime;
  final double width;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DetailScreen(animeId: anime.id)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: anime.poster,
                      fit: BoxFit.cover,
                      placeholder: (_, _) =>
                          Container(color: cs.surfaceContainerHighest),
                      errorWidget: (_, _, _) => Container(
                        color: cs.surfaceContainerHighest,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 6,
                    top: 6,
                    child: _Chip(
                      anime.type == AnimeType.donghua ? 'Donghua' : 'Anime',
                      anime.type == AnimeType.donghua
                          ? Colors.orange.shade700
                          : cs.primary,
                    ),
                  ),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: _Chip('★ ${anime.rating.toStringAsFixed(1)}',
                        Colors.black54),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(anime.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            Text('${anime.totalEpisodes == 0 ? '?' : anime.totalEpisodes} Eps • ${anime.status}',
                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(6)),
        child: Text(text,
            style: const TextStyle(
                fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
      );
}

/// Baris horizontal berjudul (mis. "Episode Terbaru").
class AnimeSection extends StatelessWidget {
  const AnimeSection({super.key, required this.title, required this.future});
  final String title;
  final Future<List<Anime>> future;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
          child: Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
        ),
        SizedBox(
          height: 272,
          child: FutureBuilder<List<Anime>>(
            future: future,
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(child: Text('Gagal memuat: ${snap.error}'));
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final items = snap.data!;
              return ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) => AnimeCard(anime: items[i]),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Grid poster untuk halaman jelajah & pencarian.
class AnimeGrid extends StatelessWidget {
  const AnimeGrid({super.key, required this.items});
  final List<Anime> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(child: Text('Tidak ada hasil'));
    }
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 140,
        childAspectRatio: 0.46,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) => AnimeCard(anime: items[i], width: double.infinity),
    );
  }
}
