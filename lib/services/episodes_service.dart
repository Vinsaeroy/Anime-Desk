import 'dart:convert';

import 'package:http/http.dart' as http;

/// Model untuk episode yang di-fetch dari AnimeKAI
class AnimeKaiEpisode {
  final String id;
  final int number;
  final String title;
  final String slug;
  final String token;
  final bool hasSub;
  final bool hasDub;

  const AnimeKaiEpisode({
    required this.id,
    required this.number,
    required this.title,
    required this.slug,
    required this.token,
    this.hasSub = false,
    this.hasDub = false,
  });

  factory AnimeKaiEpisode.fromJson(Map<String, dynamic> j) => AnimeKaiEpisode(
        id: j['slug'] ?? '',
        number: (j['number'] as dynamic?)?.toString().isEmpty ?? true
            ? 0
            : int.tryParse(j['number'].toString()) ?? 0,
        title: j['title'] ?? '',
        slug: j['slug'] ?? '',
        token: j['token'] ?? '',
        hasSub: j['has_sub'] == true,
        hasDub: j['has_dub'] == true,
      );
}

/// Model untuk server/source yang tersedia
class AnimeKaiServer {
  final String name;
  final String serverId;
  final String episodeId;
  final String linkId;

  const AnimeKaiServer({
    required this.name,
    required this.serverId,
    required this.episodeId,
    required this.linkId,
  });

  factory AnimeKaiServer.fromJson(Map<String, dynamic> j) => AnimeKaiServer(
        name: j['name'] ?? '',
        serverId: j['server_id'] ?? '',
        episodeId: j['episode_id'] ?? '',
        linkId: j['link_id'] ?? '',
      );
}

/// Model untuk streaming source (m3u8, mp4, dll)
class StreamingSource {
  final String quality;
  final String url;

  const StreamingSource({
    required this.quality,
    required this.url,
  });

  factory StreamingSource.fromJson(Map<String, dynamic> j) => StreamingSource(
        quality: j['label']?.toString() ?? j['quality']?.toString() ?? 'default',
        url: j['src']?.toString() ?? j['file']?.toString() ?? '',
      );
}

/// Model untuk subtitle track
class SubtitleTrack {
  final String language;
  final String url;

  const SubtitleTrack({
    required this.language,
    required this.url,
  });

  factory SubtitleTrack.fromJson(Map<String, dynamic> j) => SubtitleTrack(
        language: j['label']?.toString() ?? 'Unknown',
        url: j['file']?.toString() ?? j['src']?.toString() ?? '',
      );
}

/// Model untuk skip times (opening, ending)
class SkipTime {
  final String type; // opening, ending
  final int start; // seconds
  final int end; // seconds

  const SkipTime({
    required this.type,
    required this.start,
    required this.end,
  });

  factory SkipTime.fromJson(Map<String, dynamic> j) => SkipTime(
        type: j['type'] ?? 'unknown',
        start: (j['start'] as num?)?.toInt() ?? 0,
        end: (j['end'] as num?)?.toInt() ?? 0,
      );
}

/// Service untuk fetch episode, servers, dan direct streaming dari AnimeKAI API
class EpisodesService {
  final String baseUrl;
  final http.Client _client;

  EpisodesService({
    this.baseUrl = 'http://localhost:5000',
    http.Client? client,
  }) : _client = client ?? http.Client();

  Future<dynamic> _get(String path, [Map<String, String>? q]) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: q);
    try {
      final res = await _client.get(uri).timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) {
        throw Exception('HTTP ${res.statusCode} saat memuat $path');
      }
      return jsonDecode(res.body);
    } catch (e) {
      throw Exception('Error fetching $path: $e');
    }
  }

  /// Fetch daftar episode untuk anime tertentu
  Future<List<AnimeKaiEpisode>> fetchEpisodes(String aniId) async {
    final data = await _get('/api/episodes/$aniId');
    if (data['error'] != null) {
      throw Exception(data['error']);
    }

    final episodes = data['episodes'] as List? ?? [];
    return episodes
        .map((e) => AnimeKaiEpisode.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Fetch available servers untuk episode tertentu
  Future<Map<String, List<AnimeKaiServer>>> fetchServers(String epToken) async {
    final data = await _get('/api/servers/$epToken');
    if (data['error'] != null) {
      throw Exception(data['error']);
    }

    final servers = data['servers'] as Map<String, dynamic>? ?? {};
    final result = <String, List<AnimeKaiServer>>{};

    servers.forEach((lang, serverList) {
      if (serverList is List) {
        result[lang] = serverList
            .map((s) => AnimeKaiServer.fromJson(s as Map<String, dynamic>))
            .toList();
      }
    });

    return result;
  }

  /// Resolve streaming source dari link_id (mendapatkan m3u8, skip times, etc)
  Future<({
    String embedUrl,
    List<StreamingSource> sources,
    List<SubtitleTrack> subtitles,
    List<SkipTime> skipTimes,
    String downloadUrl,
  })> resolveSource(String linkId) async {
    final data = await _get('/api/source/$linkId');
    if (data['error'] != null) {
      throw Exception(data['error']);
    }

    final sources = (data['sources'] as List? ?? [])
        .map((s) => StreamingSource.fromJson(s as Map<String, dynamic>))
        .toList();

    final tracks = (data['tracks'] as List? ?? [])
        .map((t) => SubtitleTrack.fromJson(t as Map<String, dynamic>))
        .toList();

    final skipObj = data['skip'] as Map? ?? {};
    final skipTimes = <SkipTime>[];
    skipObj.forEach((key, val) {
      if (val is Map) {
        skipTimes.add(SkipTime.fromJson(val as Map<String, dynamic>));
      }
    });

    return (
      embedUrl: data['embed_url'] ?? '',
      sources: sources,
      subtitles: tracks,
      skipTimes: skipTimes,
      downloadUrl: data['download'] ?? '',
    );
  }

  /// Helper: fetch episode, resolve first available server, return m3u8
  Future<String> getEpisodeStreamUrl(
    String aniId,
    int episodeNumber, {
    String preferredLang = 'sub',
  }) async {
    try {
      // 1. Fetch episodes
      final episodes = await fetchEpisodes(aniId);
      final episode = episodes.firstWhere(
        (e) => e.number == episodeNumber,
        orElse: () => throw Exception(
          'Episode $episodeNumber tidak ditemukan',
        ),
      );

      if (episode.token.isEmpty) {
        throw Exception('Episode token tidak tersedia');
      }

      // 2. Fetch servers
      final servers = await fetchServers(episode.token);
      
      // 3. Prioritas: sub, dub, any
      final priorityOrder = [preferredLang, 'sub', 'dub'];
      AnimeKaiServer? selectedServer;
      
      for (final lang in priorityOrder) {
        if (servers.containsKey(lang) && servers[lang]!.isNotEmpty) {
          selectedServer = servers[lang]!.first;
          break;
        }
      }

      if (selectedServer == null) {
        throw Exception('Tidak ada server tersedia untuk episode ini');
      }

      // 4. Resolve source
      final sourceData = await resolveSource(selectedServer.linkId);
      
      if (sourceData.sources.isEmpty) {
        throw Exception('Tidak ada streaming source ditemukan');
      }

      // Return kualitas tertinggi (usually last)
      return sourceData.sources.last.url;
    } catch (e) {
      rethrow;
    }
  }

  /// Helper: get all data sekaligus untuk episode (cocok untuk player screen)
  Future<({
    AnimeKaiEpisode episode,
    Map<String, List<AnimeKaiServer>> servers,
    ({
      String embedUrl,
      List<StreamingSource> sources,
      List<SubtitleTrack> subtitles,
      List<SkipTime> skipTimes,
      String downloadUrl,
    })? sourceData,
  })> getFullEpisodeData(
    String aniId,
    int episodeNumber, {
    String preferredLang = 'sub',
  }) async {
    final episodes = await fetchEpisodes(aniId);
    final episode = episodes.firstWhere(
      (e) => e.number == episodeNumber,
      orElse: () => throw Exception(
        'Episode $episodeNumber tidak ditemukan',
      ),
    );

    final servers = await fetchServers(episode.token);

    // Resolve first available server
    var sourceData;
    try {
      final priorityOrder = [preferredLang, 'sub', 'dub'];
      AnimeKaiServer? selectedServer;
      
      for (final lang in priorityOrder) {
        if (servers.containsKey(lang) && servers[lang]!.isNotEmpty) {
          selectedServer = servers[lang]!.first;
          break;
        }
      }

      if (selectedServer != null) {
        sourceData = await resolveSource(selectedServer.linkId);
      }
    } catch (e) {
      // Ignore error, sourceData akan null
    }

    return (
      episode: episode,
      servers: servers,
      sourceData: sourceData,
    );
  }
}
