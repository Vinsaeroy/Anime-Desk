import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../models/anime.dart';
import '../models/official_video.dart';

/// Mengambil episode GRATIS & LEGAL dari channel YouTube resmi pemegang
/// lisensi (Muse Indonesia, Ani-One Asia, Tencent Video, YOUKU, dll.).
///
/// - Tanpa API key: feed RSS publik tiap channel (15 unggahan terbaru).
/// - Dengan [AppConfig.youtubeApiKey]: pencarian per judul lewat
///   YouTube Data API v3, hasilnya disaring hanya dari channel resmi.
class OfficialVideoService {
  final _channelsById = {for (final c in AppConfig.officialChannels) c.id: c};
  List<OfficialVideo>? _latest;
  DateTime? _latestAt;

  /// Unggahan episode terbaru dari semua channel resmi (diperbarui tiap 10 menit).
  Future<List<OfficialVideo>> latestEpisodes({AnimeType? type}) async {
    if (_latest == null ||
        DateTime.now().difference(_latestAt!) > const Duration(minutes: 10)) {
      final lists = await Future.wait(AppConfig.officialChannels.map(_rss));
      _latest = lists.expand((l) => l).where((v) => v.isFullEpisode).toList()
        ..sort((a, b) => b.published.compareTo(a.published));
      _latestAt = DateTime.now();
    }
    if (type == null) return _latest!;
    return _latest!.where((v) => _channelsById[v.channelId]?.type == type).toList();
  }

  Future<List<OfficialVideo>> _rss(OfficialChannel c) async {
    try {
      final res = await http
          .get(Uri.parse('https://www.youtube.com/feeds/videos.xml?channel_id=${c.id}'))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return const [];
      final body = utf8.decode(res.bodyBytes);
      return RegExp(r'<entry>([\s\S]*?)</entry>').allMatches(body).map((m) {
        final e = m.group(1)!;
        String tag(String name) =>
            RegExp('<$name>([\\s\\S]*?)</$name>').firstMatch(e)?.group(1) ?? '';
        final id = tag('yt:videoId');
        return OfficialVideo(
          videoId: id,
          title: _unescape(tag('title')),
          channelId: c.id,
          channelName: c.name,
          published: DateTime.tryParse(tag('published')) ?? DateTime.now(),
          thumbnail: 'https://i.ytimg.com/vi/$id/hqdefault.jpg',
        );
      }).where((v) => v.videoId.isNotEmpty).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Memasangkan episode [anime] dengan video resmi yang tersedia.
  Future<Anime> attachEpisodes(Anime anime) async {
    final found = <int, OfficialVideo>{};
    // 1) Dari unggahan terbaru (tanpa API key).
    for (final v in await latestEpisodes()) {
      if (_matchesTitle(anime, v.title)) found.putIfAbsent(v.episodeNumber!, () => v);
    }
    // 2) Pencarian per judul (butuh API key).
    if (AppConfig.youtubeApiKey.isNotEmpty) {
      for (final v in await _searchCached(anime)) {
        found.putIfAbsent(v.episodeNumber!, () => v);
      }
    }
    if (found.isEmpty) return anime;

    var episodes = anime.episodes;
    // Episode resmi bisa lebih baru dari data AniList: perpanjang daftar.
    final maxFound = found.keys.reduce((a, b) => a > b ? a : b);
    if (maxFound > episodes.length) {
      episodes = [
        ...episodes,
        for (var n = episodes.length + 1; n <= maxFound; n++)
          Episode(id: '${anime.id}-$n', number: n, title: 'Episode $n', thumbnail: anime.banner),
      ];
    }
    episodes = [
      for (final e in episodes)
        found[e.number] == null
            ? e
            : e.copyWith(
                youtubeId: found[e.number]!.videoId,
                sourceName: found[e.number]!.channelName,
                thumbnail: found[e.number]!.thumbnail,
              ),
    ];
    return anime.copyWith(episodes: episodes);
  }

  Future<List<OfficialVideo>> _searchCached(Anime anime) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'yt_search_${anime.id}';
    final cached = prefs.getString(key);
    if (cached != null) {
      final j = jsonDecode(cached) as Map<String, dynamic>;
      final at = DateTime.fromMillisecondsSinceEpoch(j['at'] as int);
      // Hemat kuota API: simpan hasil 6 jam.
      if (DateTime.now().difference(at) < const Duration(hours: 6)) {
        return (j['v'] as List).map((e) => _fromJson(e as Map<String, dynamic>)).toList();
      }
    }
    final result = <OfficialVideo>[];
    final queries = {anime.title, ...anime.altTitles.take(1)};
    for (final q in queries) {
      result.addAll(await _search(q));
    }
    final unique = {for (final v in result) v.videoId: v}.values.toList();
    await prefs.setString(key, jsonEncode({
      'at': DateTime.now().millisecondsSinceEpoch,
      'v': unique.map(_toJson).toList(),
    }));
    return unique;
  }

  /// YouTube Data API v3 search (100 unit kuota per panggilan).
  Future<List<OfficialVideo>> _search(String query) async {
    try {
      final uri = Uri.https('www.googleapis.com', '/youtube/v3/search', {
        'part': 'snippet',
        'type': 'video',
        'maxResults': '50',
        'q': query,
        'key': AppConfig.youtubeApiKey,
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return const [];
      final items = (jsonDecode(res.body) as Map<String, dynamic>)['items'] as List;
      return items
          .map((i) {
            final s = i['snippet'] as Map<String, dynamic>;
            final ch = _channelsById[s['channelId']];
            if (ch == null) return null; // hanya channel resmi
            final id = i['id']['videoId'] as String;
            return OfficialVideo(
              videoId: id,
              title: _unescape(s['title'] as String),
              channelId: ch.id,
              channelName: ch.name,
              published: DateTime.tryParse(s['publishedAt'] as String? ?? '') ?? DateTime.now(),
              thumbnail: 'https://i.ytimg.com/vi/$id/hqdefault.jpg',
            );
          })
          .whereType<OfficialVideo>()
          .where((v) => v.isFullEpisode)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Video dianggap milik judul ini jika judul videonya memuat salah satu
  /// judul anime (dinormalisasi).
  static bool _matchesTitle(Anime a, String videoTitle) {
    final t = _norm(videoTitle);
    return [a.title, ...a.altTitles].map(_norm).where((s) => s.length >= 4).any(t.contains);
  }

  static String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');

  static String _unescape(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  static Map<String, dynamic> _toJson(OfficialVideo v) => {
        'id': v.videoId,
        't': v.title,
        'c': v.channelId,
        'n': v.channelName,
        'p': v.published.millisecondsSinceEpoch,
      };

  static OfficialVideo _fromJson(Map<String, dynamic> j) => OfficialVideo(
        videoId: j['id'] as String,
        title: j['t'] as String,
        channelId: j['c'] as String,
        channelName: j['n'] as String,
        published: DateTime.fromMillisecondsSinceEpoch(j['p'] as int),
        thumbnail: 'https://i.ytimg.com/vi/${j['id']}/hqdefault.jpg',
      );
}
