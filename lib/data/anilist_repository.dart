import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/anime.dart';
import 'catalog_repository.dart';

/// Katalog asli (judul, poster, banner, sinopsis, rating, trailer) dari
/// API publik AniList (https://anilist.co). Anime = asal Jepang,
/// Donghua = asal China.
///
/// AniList TIDAK menyediakan video. Video episode berasal dari channel
/// YouTube resmi (OfficialVideoService) atau server Anda sendiri
/// ([AppConfig.episodeVideoUrlTemplate]). Jadwal tayang bersifat real-time.
class AniListCatalogRepository implements CatalogRepository {
  static const _endpoint = 'https://graphql.anilist.co';
  final _cache = <String, (DateTime, Map<String, dynamic>)>{};

  static const _fields = '''
    id
    title { romaji english native }
    synonyms
    description(asHtml: false)
    coverImage { extraLarge large }
    bannerImage
    genres
    averageScore
    seasonYear
    startDate { year }
    status
    episodes
    countryOfOrigin
    trailer { id site }
    nextAiringEpisode { episode airingAt }
  ''';

  Future<Map<String, dynamic>> _query(String query, Map<String, dynamic> vars,
      {Duration ttl = const Duration(minutes: 15)}) async {
    final key = '$query${jsonEncode(vars)}';
    final hit = _cache[key];
    // Cache singkat agar data tetap real-time tapi hemat kuota AniList.
    if (hit != null && DateTime.now().difference(hit.$1) < ttl) return hit.$2;
    final res = await http
        .post(
          Uri.parse(_endpoint),
          headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
          body: jsonEncode({'query': query, 'variables': vars}),
        )
        .timeout(const Duration(seconds: 20));
    if (res.statusCode == 429) {
      throw Exception('Server katalog sedang sibuk, coba lagi sebentar.');
    }
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat katalog (HTTP ${res.statusCode}).');
    }
    final data = (jsonDecode(res.body) as Map<String, dynamic>)['data']
        as Map<String, dynamic>;
    _cache[key] = (DateTime.now(), data);
    return data;
  }

  Future<List<Anime>> _page({
    required String sort,
    AnimeType? type,
    String? status,
    String? search,
    bool needBanner = false,
    int perPage = 20,
  }) async {
    const q = r'''
      query ($sort: [MediaSort], $country: CountryCode, $status: MediaStatus,
             $search: String, $perPage: Int) {
        Page(perPage: $perPage) {
          media(type: ANIME, isAdult: false, sort: $sort, countryOfOrigin: $country,
                status: $status, search: $search) { FIELDS }
        }
      }''';
    // Variabel bernilai null TIDAK dikirim: AniList memperlakukan null
    // eksplisit sebagai filter "harus kosong" sehingga hasilnya kosong.
    final data = await _query(q.replaceFirst('FIELDS', _fields), {
      'sort': [sort],
      'perPage': perPage,
      if (type != null) 'country': type == AnimeType.donghua ? 'CN' : 'JP',
      if (status != null) 'status': status,
      if (search != null) 'search': search,
    });
    final list = ((data['Page'] as Map)['media'] as List)
        .cast<Map<String, dynamic>>()
        .where((m) => !needBanner || m['bannerImage'] != null)
        .map(_toAnime)
        // Katalog ini hanya untuk anime Jepang & donghua China.
        .whereType<Anime>()
        .toList();
    return list;
  }

  @override
  Future<List<Anime>> featured() async =>
      (await _page(sort: 'TRENDING_DESC', needBanner: true, perPage: 15)).take(6).toList();

  @override
  Future<List<Anime>> latest({AnimeType? type}) =>
      _page(sort: 'POPULARITY_DESC', status: 'RELEASING', type: type);

  @override
  Future<List<Anime>> popular({AnimeType? type}) =>
      _page(sort: 'POPULARITY_DESC', type: type);

  @override
  Future<List<Anime>> search(String query) =>
      _page(sort: 'SEARCH_MATCH', search: query);

  @override
  Future<Anime> detail(String id) async {
    final q = r'''query ($id: Int) {
        Media(id: $id) { FIELDS streamingEpisodes { title thumbnail } }
        Page(perPage: 50) {
          airingSchedules(mediaId: $id, notYetAired: false, sort: EPISODE_DESC) {
            episode airingAt
          }
        }
      }'''
        .replaceFirst('FIELDS', _fields);
    final data = await _query(q, {'id': int.parse(id)}, ttl: const Duration(minutes: 5));
    final m = data['Media'] as Map<String, dynamic>;
    final anime = _toAnime(m);
    if (anime == null) throw Exception('Judul tidak ditemukan');
    final aired = <int, DateTime>{
      for (final a in ((data['Page'] as Map)['airingSchedules'] as List))
        (a['episode'] as num).toInt(): _time(a['airingAt']),
    };
    return _withEpisodes(anime, m, aired);
  }

  @override
  Future<List<AiringItem>> recentlyAired() => _schedule(
        from: DateTime.now().subtract(const Duration(hours: 48)),
        to: DateTime.now(),
        newestFirst: true,
      );

  @override
  Future<List<AiringItem>> upcoming() => _schedule(
        from: DateTime.now(),
        to: DateTime.now().add(const Duration(days: 7)),
        newestFirst: false,
      );

  Future<List<AiringItem>> _schedule({
    required DateTime from,
    required DateTime to,
    required bool newestFirst,
  }) async {
    final q = r'''query ($from: Int, $to: Int, $sort: [AiringSort], $page: Int) {
        Page(page: $page, perPage: 50) {
          pageInfo { hasNextPage }
          airingSchedules(airingAt_greater: $from, airingAt_lesser: $to, sort: $sort) {
            episode airingAt media { FIELDS isAdult }
          }
        }
      }'''
        .replaceFirst('FIELDS', _fields);
    final items = <AiringItem>[];
    for (var page = 1; page <= 4; page++) {
      final data = await _query(q, {
        'from': from.millisecondsSinceEpoch ~/ 1000,
        'to': to.millisecondsSinceEpoch ~/ 1000,
        'sort': [newestFirst ? 'TIME_DESC' : 'TIME'],
        'page': page,
      }, ttl: const Duration(minutes: 5));
      final p = data['Page'] as Map<String, dynamic>;
      for (final a in p['airingSchedules'] as List) {
        final media = a['media'] as Map<String, dynamic>?;
        if (media == null || media['isAdult'] == true) continue;
        final anime = _toAnime(media);
        if (anime == null) continue;
        items.add(AiringItem(
          anime: anime,
          episode: (a['episode'] as num).toInt(),
          airingAt: _time(a['airingAt']),
        ));
      }
      if (p['pageInfo']['hasNextPage'] != true) break;
    }
    return items;
  }

  static DateTime _time(Object? unix) =>
      DateTime.fromMillisecondsSinceEpoch((unix as num).toInt() * 1000);

  Anime? _toAnime(Map<String, dynamic> m) {
    final country = m['countryOfOrigin'];
    if (country != 'JP' && country != 'CN') return null;
    final title = (m['title']['english'] ?? m['title']['romaji']) as String;
    final cover = (m['coverImage']['extraLarge'] ?? m['coverImage']['large']) as String;
    final trailer = m['trailer'] as Map<String, dynamic>?;
    final next = m['nextAiringEpisode'] as Map<String, dynamic>?;
    final aired = (m['episodes'] as num?)?.toInt() ??
        (next == null ? null : (next['episode'] as num).toInt() - 1);
    return Anime(
      id: m['id'].toString(),
      title: title,
      synopsis: _clean(m['description'] as String? ?? 'Sinopsis belum tersedia.'),
      poster: cover,
      banner: (m['bannerImage'] as String?) ?? cover,
      type: country == 'CN' ? AnimeType.donghua : AnimeType.anime,
      genres: List<String>.from(m['genres'] as List? ?? const []),
      rating: ((m['averageScore'] as num?) ?? 0) / 10,
      year: (m['seasonYear'] ?? m['startDate']?['year'] ?? 0) as int,
      status: switch (m['status']) {
        'RELEASING' => 'Ongoing',
        'FINISHED' => 'Completed',
        'NOT_YET_RELEASED' => 'Segera',
        _ => 'Hiatus',
      },
      trailerYoutubeId: trailer?['site'] == 'youtube' ? trailer!['id'] as String : null,
      episodeCount: aired,
      altTitles: {
        m['title']['romaji'],
        m['title']['english'],
        m['title']['native'],
        ...(m['synonyms'] as List? ?? const []),
      }.whereType<String>().where((t) => t != title).toList(),
      nextEpisode: next == null ? null : (next['episode'] as num).toInt(),
      nextAiringAt: next == null ? null : _time(next['airingAt']),
    );
  }

  Anime _withEpisodes(Anime a, Map<String, dynamic> m, Map<int, DateTime> aired) {
    // Thumbnail episode resmi dari AniList (jika tersedia), dipetakan per nomor.
    final thumbs = <int, String>{};
    final names = <int, String>{};
    for (final e in (m['streamingEpisodes'] as List? ?? const [])) {
      final t = e['title'] as String? ?? '';
      final n = int.tryParse(RegExp(r'(?:Episode|Ep\.?)\s*(\d+)', caseSensitive: false)
              .firstMatch(t)
              ?.group(1) ??
          '');
      if (n == null) continue;
      if (e['thumbnail'] != null) thumbs[n] = e['thumbnail'] as String;
      final name = t.replaceFirst(RegExp(r'^(Episode|Ep\.?)\s*\d+\s*[-:]?\s*', caseSensitive: false), '');
      if (name.isNotEmpty) names[n] = name;
    }
    final count = (a.episodeCount ?? thumbs.length).clamp(0, 2000);
    final episodes = List.generate(count, (i) {
      final n = i + 1;
      final tpl = AppConfig.episodeVideoUrlTemplate;
      return Episode(
        id: '${a.id}-$n',
        number: n,
        title: names[n] == null ? 'Episode $n' : 'Episode $n – ${names[n]}',
        // Tanpa server video sendiri, video diisi dari channel resmi.
        videoUrl: tpl.isEmpty ? null : tpl.replaceAll('{id}', a.id).replaceAll('{ep}', '$n'),
        airedAt: aired[n],
        thumbnail: thumbs[n] ?? a.banner,
      );
    });
    return a.copyWith(episodes: episodes);
  }

  static String _clean(String html) => html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&quot;', '"')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
