import 'package:flutter_test/flutter_test.dart';
import 'package:nimora/data/catalog_repository.dart';
import 'package:nimora/models/anime.dart';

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
}
