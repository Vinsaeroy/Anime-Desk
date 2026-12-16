enum AnimeType { anime, donghua }

class Episode {
  final String id;
  final int number;
  final String title;
  /// URL video dari server Anda sendiri (MP4/HLS), jika ada.
  final String? videoUrl;

  /// ID video YouTube dari channel resmi, jika ada.
  final String? youtubeId;

  /// Nama channel resmi sumber video YouTube.
  final String? sourceName;

  /// Waktu tayang asli (dari jadwal AniList).
  final DateTime? airedAt;
  final String? thumbnail;
  final Duration? duration;

  bool get isPlayable => videoUrl != null || youtubeId != null;

  const Episode({
    required this.id,
    required this.number,
    required this.title,
    this.videoUrl,
    this.youtubeId,
    this.sourceName,
    this.airedAt,
    this.thumbnail,
    this.duration,
  });

  Episode copyWith({String? youtubeId, String? sourceName, String? thumbnail, String? title}) =>
      Episode(
        id: id,
        number: number,
        title: title ?? this.title,
        videoUrl: videoUrl,
        youtubeId: youtubeId ?? this.youtubeId,
        sourceName: sourceName ?? this.sourceName,
        airedAt: airedAt,
        thumbnail: thumbnail ?? this.thumbnail,
        duration: duration,
      );

  factory Episode.fromJson(Map<String, dynamic> j) => Episode(
        id: j['id'].toString(),
        number: (j['number'] as num).toInt(),
        title: j['title'] as String? ?? 'Episode ${j['number']}',
        videoUrl: j['videoUrl'] as String?,
        youtubeId: j['youtubeId'] as String?,
        thumbnail: j['thumbnail'] as String?,
        duration: j['durationSec'] == null
            ? null
            : Duration(seconds: (j['durationSec'] as num).toInt()),
      );
}

class Anime {
  final String id;
  final String title;
  final String synopsis;
  final String poster;
  final String banner;
  final AnimeType type;
  final List<String> genres;
  final double rating;
  final int year;
  final String status; // Ongoing / Completed
  final List<Episode> episodes;

  /// ID video YouTube trailer resmi (jika ada).
  final String? trailerYoutubeId;

  /// Jumlah episode menurut katalog (bisa berbeda dari [episodes] yang
  /// benar-benar punya sumber video).
  final int? episodeCount;

  int get totalEpisodes => episodeCount ?? episodes.length;

  /// Judul lain (romaji, native, sinonim), dipakai untuk mencocokkan video.
  final List<String> altTitles;

  /// Episode berikutnya yang akan tayang & waktunya (real-time dari AniList).
  final int? nextEpisode;
  final DateTime? nextAiringAt;

  const Anime({
    required this.id,
    required this.title,
    required this.synopsis,
    required this.poster,
    required this.banner,
    required this.type,
    required this.genres,
    required this.rating,
    required this.year,
    required this.status,
    this.episodes = const [],
    this.trailerYoutubeId,
    this.episodeCount,
    this.altTitles = const [],
    this.nextEpisode,
    this.nextAiringAt,
  });

  Anime copyWith({List<Episode>? episodes}) => Anime(
        id: id,
        title: title,
        synopsis: synopsis,
        poster: poster,
        banner: banner,
        type: type,
        genres: genres,
        rating: rating,
        year: year,
        status: status,
        trailerYoutubeId: trailerYoutubeId,
        episodeCount: episodeCount,
        altTitles: altTitles,
        nextEpisode: nextEpisode,
        nextAiringAt: nextAiringAt,
        episodes: episodes ?? this.episodes,
      );

  factory Anime.fromJson(Map<String, dynamic> j) => Anime(
        id: j['id'].toString(),
        title: j['title'] as String,
        synopsis: j['synopsis'] as String? ?? '',
        poster: j['poster'] as String,
        banner: j['banner'] as String? ?? j['poster'] as String,
        type: j['type'] == 'donghua' ? AnimeType.donghua : AnimeType.anime,
        genres: List<String>.from(j['genres'] ?? const []),
        rating: (j['rating'] as num?)?.toDouble() ?? 0,
        year: (j['year'] as num?)?.toInt() ?? 0,
        status: j['status'] as String? ?? 'Ongoing',
        episodes: (j['episodes'] as List? ?? const [])
            .map((e) => Episode.fromJson(e as Map<String, dynamic>))
            .toList(),
        trailerYoutubeId: j['trailerYoutubeId'] as String?,
        episodeCount: (j['episodeCount'] as num?)?.toInt(),
      );
}

/// Episode yang baru / akan tayang (jadwal real-time AniList).
class AiringItem {
  final Anime anime;
  final int episode;
  final DateTime airingAt;
  const AiringItem({required this.anime, required this.episode, required this.airingAt});
}
