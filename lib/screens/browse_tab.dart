import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/catalog_repository.dart';
import '../models/anime.dart';
import '../widgets/anime_card.dart';

class BrowseTab extends StatefulWidget {
  const BrowseTab({super.key, required this.type});
  final AnimeType type;

  @override
  State<BrowseTab> createState() => _BrowseTabState();
}

class _BrowseTabState extends State<BrowseTab> {
  bool _popular = false;
  late Future<List<Anime>> _future;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  void _fetch() {
    final repo = context.read<CatalogRepository>();
    _future = _popular
        ? repo.popular(type: widget.type)
        : repo.latest(type: widget.type);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.type == AnimeType.anime ? 'Anime' : 'Donghua'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Sedang Tayang')),
                ButtonSegment(value: true, label: Text('Populer')),
              ],
              selected: {_popular},
              onSelectionChanged: (s) => setState(() {
                _popular = s.first;
                _fetch();
              }),
            ),
          ),
        ),
      ),
      body: FutureBuilder<List<Anime>>(
        future: _future,
        builder: (_, snap) {
          if (snap.hasError) return Center(child: Text('Gagal memuat: ${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return AnimeGrid(items: snap.data!);
        },
      ),
    );
  }
}
