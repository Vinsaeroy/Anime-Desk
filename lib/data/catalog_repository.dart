import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/anime.dart';
import 'anilist_repository.dart';

/// Sumber data katalog. Ganti implementasinya ke backend Anda sendiri.
abstract class CatalogRepository {
  Future<List<Anime>> featured();
  Future<List<Anime>> latest({AnimeType? type});
  Future<List<Anime>> popular({AnimeType? type});
  Future<List<Anime>> search(String query);
  Future<Anime> detail(String id);

  /// Episode yang tayang 48 jam terakhir (real-time).
  Future<List<AiringItem>> recentlyAired();

  /// Jadwal tayang 7 hari ke depan.
  Future<List<AiringItem>> upcoming();

  /// Backend sendiri jika diisi; jika tidak, katalog asli dari AniList.
  factory CatalogRepository.create() => AppConfig.catalogApiBaseUrl.isEmpty
      ? AniListCatalogRepository()
      : ApiCatalogRepository(AppConfig.catalogApiBaseUrl);
}

/// Mengambil data dari REST API milik Anda. Format: lihat README.md.
class ApiCatalogRepository implements CatalogRepository {
  ApiCatalogRepository(this.baseUrl);
  final String baseUrl;

  Future<dynamic> _get(String path, [Map<String, String>? q]) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: q);
    final res = await http.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode} saat memuat $path');
    }
    return jsonDecode(res.body);
  }

  List<Anime> _list(dynamic data) => (data as List)
      .map((e) => Anime.fromJson(e as Map<String, dynamic>))
      .toList();

  Map<String, String>? _t(AnimeType? t) => t == null ? null : {'type': t.name};

  @override
  Future<List<Anime>> featured() async => _list(await _get('/featured'));
  @override
  Future<List<Anime>> latest({AnimeType? type}) async =>
      _list(await _get('/latest', _t(type)));
  @override
  Future<List<Anime>> popular({AnimeType? type}) async =>
      _list(await _get('/popular', _t(type)));
  @override
  Future<List<Anime>> search(String query) async =>
      _list(await _get('/search', {'q': query}));
  @override
  Future<Anime> detail(String id) async =>
      Anime.fromJson(await _get('/anime/$id') as Map<String, dynamic>);
  @override
  Future<List<AiringItem>> recentlyAired() async => const [];
  @override
  Future<List<AiringItem>> upcoming() async => const [];
}

/// Data contoh offline (dipakai di unit test).
class DemoCatalogRepository implements CatalogRepository {
  static const _videos = ['https://contoh.invalid/demo.m3u8'];

  static String _img(String seed, int w, int h) =>
      'https://picsum.photos/seed/$seed/$w/$h';

  static final List<Anime> _all = List.generate(16, (i) {
    final donghua = i.isOdd;
    final titles = [
      'Pedang Langit Biru', 'Legenda Naga Giok', 'Akademi Bintang Senja',
      'Kultivator Abadi', 'Penjaga Gerbang Hujan', 'Kaisar Sembilan Api',
      'Sang Pemburu Roh', 'Lembah Seribu Bunga', 'Ksatria Bulan Perak',
      'Raja Petir Timur', 'Sekolah Sihir Aurora', 'Jalan Dewa Bela Diri',
      'Pelangi di Kota Mecha', 'Tuan Muda Pedang Es', 'Detektif Hantu Kyoto',
      'Jejak Phoenix Emas',
    ];
    final genresPool = [
      ['Action', 'Fantasy'], ['Martial Arts', 'Cultivation'],
      ['Romance', 'School'], ['Adventure', 'Isekai'], ['Mystery', 'Supernatural'],
      ['Comedy', 'Slice of Life'],
    ];
    final epCount = 6 + (i * 3) % 18;
    return Anime(
      id: 'demo$i',
      title: titles[i],
      synopsis:
          'Kisah ${titles[i]} mengikuti perjalanan seorang tokoh muda yang menemukan '
          'kekuatan tersembunyi dan harus melindungi dunianya dari ancaman kuno. '
          '(Data contoh – ganti dengan katalog dari backend Anda.)',
      poster: _img('nimora-p$i', 300, 450),
      banner: _img('nimora-b$i', 900, 500),
      type: donghua ? AnimeType.donghua : AnimeType.anime,
      genres: genresPool[i % genresPool.length],
      rating: 7.0 + (i % 6) * 0.4,
      year: 2020 + i % 7,
      status: i % 3 == 0 ? 'Completed' : 'Ongoing',
      episodes: List.generate(
        epCount,
        (e) => Episode(
          id: 'demo$i-$e',
          number: e + 1,
          title: 'Episode ${e + 1}',
          videoUrl: _videos[(i + e) % _videos.length],
          thumbnail: _img('nimora-e$i-$e', 320, 180),
        ),
      ),
    );
  });

  Future<T> _delay<T>(T v) =>
      Future.delayed(const Duration(milliseconds: 300), () => v);

  Iterable<Anime> _byType(AnimeType? t) =>
      t == null ? _all : _all.where((a) => a.type == t);

  @override
  Future<List<Anime>> featured() => _delay(_all.take(5).toList());
  @override
  Future<List<Anime>> latest({AnimeType? type}) =>
      _delay(_byType(type).toList().reversed.toList());
  @override
  Future<List<Anime>> popular({AnimeType? type}) {
    final l = _byType(type).toList()..sort((a, b) => b.rating.compareTo(a.rating));
    return _delay(l);
  }

  @override
  Future<List<Anime>> search(String query) {
    final q = query.toLowerCase();
    return _delay(_all
        .where((a) =>
            a.title.toLowerCase().contains(q) ||
            a.genres.any((g) => g.toLowerCase().contains(q)))
        .toList());
  }

  @override
  Future<Anime> detail(String id) => _delay(_all.firstWhere((a) => a.id == id));
  @override
  Future<List<AiringItem>> recentlyAired() async => const [];
  @override
  Future<List<AiringItem>> upcoming() async => const [];
}
