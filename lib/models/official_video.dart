import 'anime.dart';

/// Channel YouTube resmi pemegang lisensi yang mengunggah episode gratis.
class OfficialChannel {
  final String id;
  final String name;
  final AnimeType type;
  const OfficialChannel(this.id, this.name, this.type);
}

/// Satu video dari channel resmi.
class OfficialVideo {
  final String videoId;
  final String title;
  final String channelId;
  final String channelName;
  final DateTime published;
  final String thumbnail;

  const OfficialVideo({
    required this.videoId,
    required this.title,
    required this.channelId,
    required this.channelName,
    required this.published,
    required this.thumbnail,
  });

  /// Nomor episode dari judul video: "Episode 11", "EP12", "第12話", "#12".
  int? get episodeNumber {
    final patterns = [
      // "(S2E11)" = episode ke-11 musim ini (dipakai Muse).
      RegExp(r'S\d+\s*E\s*0*(\d{1,4})', caseSensitive: false),
      RegExp(r'(?:Episode|Eps?\.?|EP)\s*0*(\d{1,4})', caseSensitive: false),
      RegExp(r'第\s*0*(\d{1,4})\s*[話话集]'),
      RegExp(r'#\s*0*(\d{1,4})\b'),
    ];
    for (final p in patterns) {
      final m = p.firstMatch(title);
      if (m != null) return int.parse(m.group(1)!);
    }
    return null;
  }

  /// true untuk episode penuh; false untuk preview, PV, highlight, shorts,
  /// atau kompilasi.
  bool get isFullEpisode {
    final t = title.toLowerCase();
    const skip = [
      'preview', 'pratinjau', '预告', 'pv', 'highlight', 'trailer', '#shorts',
      'shorts', 'teaser', 'opening', 'ending', 'semua episode', 'ep1-', 'ep 1-',
      // Khusus member berbayar (Tencent/YOUKU), bukan episode gratis.
      '会员', 'vip', 'members only', 'khusus member',
    ];
    if (skip.any(t.contains)) return false;
    return episodeNumber != null;
  }
}
