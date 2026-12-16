import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/catalog_repository.dart';
import '../models/anime.dart';
import '../widgets/realtime_sections.dart';
import '../widgets/time_text.dart';

/// Jadwal tayang 7 hari ke depan (real-time dari AniList).
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late Future<List<AiringItem>> _future = context.read<CatalogRepository>().upcoming();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal Tayang')),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() => _future = context.read<CatalogRepository>().upcoming());
          await _future;
        },
        child: FutureBuilder<List<AiringItem>>(
          future: _future,
          builder: (context, snap) {
            if (snap.hasError) {
              return ListView(children: [Center(child: Text('Gagal memuat: ${snap.error}'))]);
            }
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final byDay = <String, List<AiringItem>>{};
            for (final it in snap.data!) {
              final t = it.airingAt;
              byDay.putIfAbsent('${dayName(t)}, ${dateText(t)}', () => []).add(it);
            }
            if (byDay.isEmpty) {
              return ListView(children: const [Center(child: Text('Tidak ada jadwal'))]);
            }
            return ListView(
              children: [
                for (final e in byDay.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                    child: Text(e.key,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                  ),
                  SizedBox(
                    height: 250,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: e.value.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => AiringCard(item: e.value[i], upcoming: true),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
