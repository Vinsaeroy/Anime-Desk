import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../data/catalog_repository.dart';
import '../models/anime.dart';
import '../services/official_video_service.dart';
import '../services/subscription_service.dart';
import '../models/official_video.dart';
import '../widgets/realtime_sections.dart';
import 'schedule_screen.dart';
import '../widgets/anime_card.dart';
import '../widgets/banner_ad_widget.dart';
import 'detail_screen.dart';
import 'paywall_screen.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late CatalogRepository repo;
  late Future<List<Anime>> featured, latest, popularAnime, popularDonghua;
  late Future<List<AiringItem>> recent;
  late Future<List<OfficialVideo>> officialAnime, officialDonghua;

  @override
  void initState() {
    super.initState();
    repo = context.read<CatalogRepository>();
    _load();
  }

  void _load() {
    featured = repo.featured();
    latest = repo.latest();
    popularAnime = repo.popular(type: AnimeType.anime);
    popularDonghua = repo.popular(type: AnimeType.donghua);
    recent = repo.recentlyAired();
    final videos = context.read<OfficialVideoService>();
    officialAnime = videos.latestEpisodes(type: AnimeType.anime);
    officialDonghua = videos.latestEpisodes(type: AnimeType.donghua);
  }

  @override
  Widget build(BuildContext context) {
    final premium = context.watch<SubscriptionService>().isPremium;
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appName,
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Jadwal tayang',
            icon: const Icon(Icons.calendar_month),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const ScheduleScreen())),
          ),
          if (!premium)
            TextButton.icon(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const PaywallScreen())),
              icon: const Icon(Icons.workspace_premium, color: Colors.amber),
              label: const Text('Premium', style: TextStyle(color: Colors.amber)),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(_load);
          await featured;
        },
        child: ListView(
          children: [
            _FeaturedCarousel(future: featured),
            const Center(child: BannerAdWidget()),
            RecentlyAiredSection(future: recent),
            OfficialUploadsSection(
                title: 'Episode Gratis: Anime', future: officialAnime),
            OfficialUploadsSection(
                title: 'Episode Gratis: Donghua', future: officialDonghua),
            AnimeSection(title: 'Sedang Tayang', future: latest),
            AnimeSection(title: 'Anime Populer', future: popularAnime),
            AnimeSection(title: 'Donghua Populer', future: popularDonghua),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _FeaturedCarousel extends StatelessWidget {
  const _FeaturedCarousel({required this.future});
  final Future<List<Anime>> future;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      child: FutureBuilder<List<Anime>>(
        future: future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          return PageView.builder(
            controller: PageController(viewportFraction: 0.9),
            itemCount: items.length,
            itemBuilder: (_, i) {
              final a = items[i];
              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => DetailScreen(animeId: a.id)),
                ),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CachedNetworkImage(imageUrl: a.banner, fit: BoxFit.cover),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black87],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 14,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.title,
                                style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                            Text('${a.genres.join(' • ')}  •  ★ ${a.rating.toStringAsFixed(1)}',
                                style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
