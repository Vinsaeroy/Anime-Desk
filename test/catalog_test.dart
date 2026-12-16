import 'package:flutter_test/flutter_test.dart';
import 'package:nimora/data/catalog_repository.dart';
import 'package:nimora/models/anime.dart';
import 'package:nimora/models/official_video.dart';

void main() {
  test('Anime.fromJson membaca format API', () {
    final a = Anime.fromJson({
      'id': 1,
      'title': 'Uji',
      'poster': 'p.jpg',
      'type': 'donghua',
      'genres': ['Action'],
      'rating': 8,
      'episodes': [
        {'id': 'e1', 'number': 1, 'videoUrl': 'v.m3u8', 'durationSec': 60}
      ],
    });
    expect(a.id, '1');
    expect(a.type, AnimeType.donghua);
    expect(a.banner, 'p.jpg');
    expect(a.episodes.single.title, 'Episode 1');
    expect(a.episodes.single.duration, const Duration(minutes: 1));
  });

  test('Repositori demo: filter, populer, cari, detail', () async {
    final repo = DemoCatalogRepository();
    final d = await repo.latest(type: AnimeType.donghua);
    expect(d, isNotEmpty);
    expect(d.every((a) => a.type == AnimeType.donghua), isTrue);
    final pop = await repo.popular();
    for (var i = 1; i < pop.length; i++) {
      expect(pop[i - 1].rating >= pop[i].rating, isTrue);
    }
    expect(await repo.search('naga'), isNotEmpty);
    final detail = await repo.detail(pop.first.id);
    expect(detail.episodes, isNotEmpty);
  });

  test('Nomor episode & penyaringan video resmi', () {
    OfficialVideo v(String t) => OfficialVideo(
        videoId: 'x', title: t, channelId: 'c', channelName: 'n',
        published: DateTime(2026), thumbnail: '');
    expect(v('Aku Memulai Hidup - Episode 11 [Takarir Indonesia]').episodeNumber, 11);
    expect(v('《闇機 DARK MACHINE》第10話 (繁中字幕)').episodeNumber, 10);
    expect(v('《轉生就是劍 第二季》#12 (繁中字幕)').episodeNumber, 12);
    expect(v('EP48 Preview 预告｜The Heavenly Fate Villain').isFullEpisode, isFalse);
    expect(v('Pratinjau The Detective Is Already Dead - Episode 11').isFullEpisode, isFalse);
    expect(v('Renegade Immortal EP120 MULTI SUB').isFullEpisode, isTrue);
    expect(v('Sasaki dan Pipi S2 - Episode 23 (S2E11) [Takarir Indonesia]').episodeNumber, 11);
    expect(v('【会员专享】MULTI SUB《炼气十万年》EP401').isFullEpisode, isFalse);
  });
}
