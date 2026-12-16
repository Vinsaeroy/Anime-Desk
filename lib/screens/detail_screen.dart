import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/catalog_repository.dart';
import '../models/anime.dart';
import '../services/ad_service.dart';
import '../services/official_video_service.dart';
import '../services/subscription_service.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/time_text.dart';
import 'player_screen.dart';
import 'youtube_watch_screen.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.animeId});
  final String animeId;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late Future<Anime> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  /// Detail AniList + episode resmi dari YouTube.
  Future<Anime> _load() async {
    final repo = context.read<CatalogRepository>();
    final videos = context.read<OfficialVideoService>();
    final anime = await repo.detail(widget.animeId);
    try {
      return await videos.attachEpisodes(anime);
    } catch (_) {
      return anime;
    }
  }

  void _play(Anime anime, int index) {
    final ep = anime.episodes[index];
    if (!ep.isPlayable) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Episode ${ep.number} belum tersedia dari sumber resmi.'),
      ));
      return;
    }
    final premium = context.read<SubscriptionService>().isPremium;
    AdService.showInterstitial(
      isPremium: premium,
      onDone: () {
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ep.youtubeId != null
                ? YoutubeWatchScreen(
                    youtubeId: ep.youtubeId!,
                    title: '${anime.title} • Eps ${ep.number}',
                    source: ep.sourceName,
                  )
                : PlayerScreen(anime: anime, index: index),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: FutureBuilder<Anime>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return Scaffold(appBar: AppBar(), body: Center(child: Text('${snap.error}')));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final a = snap.data!;
          final playable = a.episodes.where((e) => e.isPlayable).toList();
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 240,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(imageUrl: a.banner, fit: BoxFit.cover),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, cs.surface],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: CachedNetworkImage(
                                imageUrl: a.poster, width: 100, height: 150, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 6),
                                Text(
                                    '${a.type == AnimeType.donghua ? 'Donghua' : 'Anime'} • ${a.year} • ${a.status}',
                                    style: TextStyle(color: cs.onSurfaceVariant)),
                                const SizedBox(height: 4),
                                Text('★ ${a.rating.toStringAsFixed(1)}  •  ${a.totalEpisodes} Episode',
                                    style: const TextStyle(color: Colors.amber)),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: a.genres
                                      .map((g) => Chip(
                                            label: Text(g, style: const TextStyle(fontSize: 11)),
                                            visualDensity: VisualDensity.compact,
                                          ))
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          if (playable.isNotEmpty)
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () => _play(a, a.episodes.indexOf(playable.last)),
                                icon: const Icon(Icons.play_arrow),
                                label: Text('Tonton Eps ${playable.last.number}'),
                              ),
                            ),
                          if (playable.isNotEmpty && a.trailerYoutubeId != null)
                            const SizedBox(width: 10),
                          if (a.trailerYoutubeId != null)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => YoutubeWatchScreen(
                                        youtubeId: a.trailerYoutubeId!,
                                        title: 'Trailer • ${a.title}'),
                                  ),
                                ),
                                icon: const Icon(Icons.smart_display),
                                label: const Text('Tonton Trailer'),
                              ),
                            ),
                        ],
                      ),
                      if (a.nextAiringAt != null) ...[
                        const SizedBox(height: 12),
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.schedule, color: Colors.amber),
                            title: Text('Episode ${a.nextEpisode} tayang ${untilText(a.nextAiringAt!)}'),
                            subtitle: Text(
                                '${dayName(a.nextAiringAt!)}, ${dateText(a.nextAiringAt!)} • ${clockText(a.nextAiringAt!)} (waktu lokal)'),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        playable.isEmpty
                            ? 'Belum ada episode dari sumber resmi untuk judul ini. '
                                'Tonton trailernya, atau tunggu unggahan channel resmi.'
                            : '${playable.length} episode bisa ditonton gratis dari channel resmi.',
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                      ),
                      const SizedBox(height: 14),
                      Text('Sinopsis', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text(a.synopsis, style: TextStyle(color: cs.onSurfaceVariant, height: 1.4)),
                      const SizedBox(height: 12),
                      const Center(child: BannerAdWidget()),
                      const SizedBox(height: 12),
                      Text('Daftar Episode', style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                ),
              ),
              SliverList.builder(
                itemCount: a.episodes.length,
                itemBuilder: (_, i) {
                  final ep = a.episodes[i];
                  return ListTile(
                    onTap: () => _play(a, i),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: ep.thumbnail == null
                          ? Container(width: 96, height: 54, color: cs.surfaceContainerHighest)
                          : CachedNetworkImage(
                              imageUrl: ep.thumbnail!, width: 96, height: 54, fit: BoxFit.cover),
                    ),
                    title: Text(ep.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text([
                      if (ep.airedAt != null) 'Tayang ${dateText(ep.airedAt!)}',
                      ep.isPlayable ? (ep.sourceName ?? 'Server video') : 'Belum tersedia',
                    ].join(' • ')),
                    trailing: Icon(
                      ep.isPlayable ? Icons.play_circle_fill : Icons.lock_clock,
                      color: ep.isPlayable ? cs.primary : cs.onSurfaceVariant,
                    ),
                  );
                },
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          );
        },
      ),
    );
  }
}
