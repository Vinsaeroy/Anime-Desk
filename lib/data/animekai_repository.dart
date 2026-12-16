import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/anime.dart';
import 'catalog_repository.dart';

/// Implementasi CatalogRepository yang fetch dari AnimeKAI API.
/// Endpoints yang di-call:
/// - GET /api/home → banner, latest_updates, top_trending
/// - GET /api/search?keyword=X → hasil pencarian
/// - GET /api/anime/<slug> → detail anime + ani_id
/// - GET /api/episodes/<ani_id> → list episode + tokens
/// - GET /api/servers/<ep_token> → available servers
/// - GET /api/source/<link_id> → direct m3u8 stream + skip times
class AnimeKaiRepository implements CatalogRepository {
  AnimeKaiRepository({this.baseUrl = 'http://localhost:5000'});
  final String baseUrl;

  Future<dynamic> _get(String path, [Map<String, String>? q]) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: q);
    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode} saat memuat $path');
      }
      final json = jsonDecode(res.body);
      return json;
    } catch (e) {
      throw Exception('Error fetching $path: $e');
    }
  }

  List<Anime> _parseSearchResults(dynamic data) {
    final results = data['results'] as List? ?? [];
    return results.map((item) {
      final title = item['title'] ?? '';
      final slug = item['slug'] ?? '';
      final poster = item['poster'] ?? '';
      final totalEpisodes = _parseEpisodeCount(item['total_episodes']);
      final rating = _parseRating(item['rating']);
      final year = _parseYear(item['year']);

      return Anime(
        id: slug,
        title: title,
        synopsis: '',
        poster: poster,
        banner: poster,
        type: AnimeType.anime,
        genres: [],
        rating: rating,
        year: year,
        status: 'Ongoing',
        episodeCount: totalEpisodes,
      );
    }).toList();
  }

  Future<Anime> _fetchAnimeDetail(String slug) async {
    final detail = await _get('/api/anime/$slug');
    if (detail['error'] != null) {
      throw Exception(detail['error']);
    }

    final title = detail['title'] ?? '';
    final japaneseTitle = detail['japanese_title'] ?? '';
    final description = detail['description'] ?? '';
    final poster = detail['poster'] ?? '';
    final banner = detail['banner'] ?? poster;
    final aniId = detail['ani_id'] ?? '';
    final subEps = _parseEpisodeCount(detail['sub_episodes']);
    final dubEps = _parseEpisodeCount(detail['dub_episodes']);
    final totalEps = subEps > 0 ? subEps : dubEps;
    final rating = _parseRating(detail['mal_score']);
    final details = detail['detail'] as Map? ?? {};

    // Extract genres, year, type
    final genres = <String>[];
    final genreStr = details['genres'] as dynamic;
    if (genreStr is String && genreStr.isNotEmpty) {
      genres.addAll(genreStr.split(',').map((g) => g.trim()));
    }

    final year = _parseYear(details['aired']);
    final type = (details['type'] as String? ?? '').contains('Movie')
        ? 'Movie'
        : (details['type'] as String? ?? 'TV');

    return Anime(
      id: aniId.isNotEmpty ? aniId : slug,
      title: title,
      synopsis: description,
      poster: poster,
      banner: banner,
      type: AnimeType.anime,
      genres: genres,
      rating: rating,
      year: year,
      status: (details['status'] as String? ?? 'Ongoing').contains('Finished')
          ? 'Completed'
          : 'Ongoing',
      trailerYoutubeId: null,
      episodeCount: totalEps,
    );
  }

  Future<List<Episode>> _fetchEpisodes(String aniId) async {
    try {
      final episodesData = await _get('/api/episodes/$aniId');
      if (episodesData['error'] != null) {
        return [];
      }

      final episodes = episodesData['episodes'] as List? ?? [];
      final episodeList = <Episode>[];

      for (final ep in episodes) {
        final number = int.tryParse(ep['number'].toString()) ?? 0;
        final slug = ep['slug'] ?? '';
        final title = ep['title'] ?? 'Episode $number';
        final token = ep['token'] ?? '';

        // Fetch servers untuk episode ini
        if (token.isNotEmpty) {
          try {
            final serversData = await _get('/api/servers/$token');
            if (serversData['error'] == null && serversData['servers'] != null) {
              final servers =
                  serversData['servers'] as Map<String, dynamic>? ?? {};
              
              // Coba ambil sub server pertama
              final subServers = servers['sub'] as List? ?? [];
              if (subServers.isNotEmpty) {
                final firstServer = subServers[0] as Map<String, dynamic>;
                final linkId = firstServer['link_id'] ?? '';

                if (linkId.isNotEmpty) {
                  try {
                    final sourceData = await _get('/api/source/$linkId');
                    if (sourceData['error'] == null &&
                        sourceData['sources'] != null) {
                      final sources = sourceData['sources'] as List? ?? [];
                      if (sources.isNotEmpty) {
                        final firstSource =
                            sources[0] as Map<String, dynamic>? ?? {};
                        final m3u8Url = firstSource['src'] ?? '';

                        if (m3u8Url.isNotEmpty) {
                          episodeList.add(Episode(
                            id: slug,
                            number: number,
                            title: title,
                            videoUrl: m3u8Url,
                            thumbnail: null,
                          ));
                          continue;
                        }
                      }
                    }
                  } catch (e) {
                    // Lanjut ke episode berikutnya
                  }
                }
              }
            }
          } catch (e) {
            // Lanjut ke episode berikutnya
          }
        }
      }

      return episodeList;
    } catch (e) {
      return [];
    }
  }

  int _parseEpisodeCount(dynamic value) {
    if (value == null) return 0;
    final str = value.toString().replaceAll(RegExp(r'[^\d]'), '');
    return int.tryParse(str) ?? 0;
  }

  double _parseRating(dynamic value) {
    if (value == null) return 0;
    return double.tryParse(value.toString()) ?? 0;
  }

  int _parseYear(dynamic value) {
    if (value == null) return 0;
    final str = value.toString();
    final match = RegExp(r'\d{4}').firstMatch(str);
    if (match != null) {
      return int.tryParse(match.group(0) ?? '') ?? 0;
    }
    return int.tryParse(str.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
  }

  @override
  Future<List<Anime>> featured() async {
    try {
      final home = await _get('/api/home');
      if (home['error'] != null) {
        return [];
      }

      final banner = home['banner'] as List? ?? [];
      return banner.take(5).map((item) {
        final title = item['title'] ?? '';
        final slug = item['title']?.toString().toLowerCase().replaceAll(' ', '-') ??
            '';
        final poster = item['poster'] ?? '';
        final banner = item['poster'] ?? poster;

        return Anime(
          id: slug,
          title: title,
          synopsis: item['description'] ?? '',
          poster: poster,
          banner: banner,
          type: AnimeType.anime,
          genres: (item['genres'] as String? ?? '')
              .split(',')
              .map((g) => g.trim())
              .where((g) => g.isNotEmpty)
              .toList(),
          rating: _parseRating(item['rating']),
          year: _parseYear(item['release']),
          status: 'Ongoing',
        );
      }).toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<Anime>> latest({AnimeType? type}) async {
    try {
      final home = await _get('/api/home');
      if (home['error'] != null) {
        return [];
      }

      final latest = home['latest_updates'] as List? ?? [];
      return latest.map((item) {
        final title = item['title'] ?? '';
        final slug = item['url']?.toString().split('/').last ?? '';
        final poster = item['poster'] ?? '';

        return Anime(
          id: slug,
          title: title,
          synopsis: '',
          poster: poster,
          banner: poster,
          type: AnimeType.anime,
          genres: [],
          rating: 0,
          year: 0,
          status: 'Ongoing',
        );
      }).toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<Anime>> popular({AnimeType? type}) async {
    try {
      final home = await _get('/api/home');
      if (home['error'] != null) {
        return [];
      }

      final trending = home['top_trending'] as Map? ?? {};
      final nowItems = trending['NOW'] as List? ?? [];

      return nowItems.map((item) {
        final title = item['title'] ?? '';
        final slug = item['url']?.toString().split('/').last ?? '';
        final poster = item['poster'] ?? '';

        return Anime(
          id: slug,
          title: title,
          synopsis: '',
          poster: poster,
          banner: poster,
          type: AnimeType.anime,
          genres: [],
          rating: 0,
          year: 0,
          status: 'Ongoing',
        );
      }).toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<List<Anime>> search(String query) async {
    if (query.isEmpty) return [];
    return _parseSearchResults(await _get('/api/search', {'keyword': query}));
  }

  @override
  Future<Anime> detail(String id) async {
    final anime = await _fetchAnimeDetail(id);
    // Fetch episodes jika punya ani_id
    if (anime.id.isNotEmpty) {
      try {
        final episodes = await _fetchEpisodes(anime.id);
        return Anime(
          id: anime.id,
          title: anime.title,
          synopsis: anime.synopsis,
          poster: anime.poster,
          banner: anime.banner,
          type: anime.type,
          genres: anime.genres,
          rating: anime.rating,
          year: anime.year,
          status: anime.status,
          episodes: episodes,
          trailerYoutubeId: anime.trailerYoutubeId,
          episodeCount: anime.episodeCount,
        );
      } catch (e) {
        return anime;
      }
    }
    return anime;
  }
}
