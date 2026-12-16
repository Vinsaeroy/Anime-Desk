import 'package:flutter/material.dart';

import '../models/anime.dart';
import '../services/episodes_service.dart';

/// Contoh implementasi Player Screen dengan AnimeKAI streaming
/// 
/// Implementasi lengkap harus menggunakan video_player atau chewie
/// untuk render m3u8 stream. Ini hanya skeleton.
///
/// Usage:
/// ```
/// Navigator.push(
///   context,
///   MaterialPageRoute(
///     builder: (context) => AnimeKaiPlayerScreen(
///       anime: anime,
///       initialEpisode: 1,
///     ),
///   ),
/// );
/// ```
class AnimeKaiPlayerScreen extends StatefulWidget {
  final Anime anime;
  final int initialEpisode;
  final String aniId; // Dari anime.id

  const AnimeKaiPlayerScreen({
    Key? key,
    required this.anime,
    this.initialEpisode = 1,
    required this.aniId,
  }) : super(key: key);

  @override
  State<AnimeKaiPlayerScreen> createState() => _AnimeKaiPlayerScreenState();
}

class _AnimeKaiPlayerScreenState extends State<AnimeKaiPlayerScreen> {
  late EpisodesService _service;
  late int _currentEpisode;

  String? _streamUrl;
  bool _loading = true;
  String? _error;
  String _selectedLanguage = 'sub';

  List<AnimeKaiEpisode> _episodes = [];
  Map<String, List<AnimeKaiServer>>? _servers;
  List<SubtitleTrack> _subtitles = [];
  List<SkipTime> _skipTimes = [];

  @override
  void initState() {
    super.initState();
    _service = EpisodesService(
      baseUrl: 'http://localhost:5000', // Set dari config
    );
    _currentEpisode = widget.initialEpisode;
    _loadEpisode();
  }

  Future<void> _loadEpisode() async {
    try {
      setState(() {
        _loading = true;
        _error = null;
      });

      // Fetch episodes jika belum
      if (_episodes.isEmpty) {
        _episodes = await _service.fetchEpisodes(widget.aniId);
      }

      // Fetch full data untuk episode ini
      final fullData = await _service.getFullEpisodeData(
        widget.aniId,
        _currentEpisode,
        preferredLang: _selectedLanguage,
      );

      _servers = fullData.servers;
      if (fullData.sourceData != null) {
        _streamUrl = fullData.sourceData!.sources.isNotEmpty
            ? fullData.sourceData!.sources.last.url
            : null;
        _subtitles = fullData.sourceData!.subtitles;
        _skipTimes = fullData.sourceData!.skipTimes;
      }

      setState(() {
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _changeLanguage(String lang) async {
    if (lang == _selectedLanguage) return;

    setState(() {
      _selectedLanguage = lang;
      _loading = true;
      _streamUrl = null;
    });

    await _loadEpisode();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.anime.title),
        subtitle: Text('Ep $_currentEpisode'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Video Player Area
            Container(
              width: double.infinity,
              height: 250,
              color: Colors.black,
              child: _buildPlayerArea(),
            ),

            // Episode Info
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Episode $_currentEpisode',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  if (_episodes.isNotEmpty)
                    Text(
                      _episodes[_currentEpisode - 1].title,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                ],
              ),
            ),

            // Language Selection
            if (_servers != null && _servers!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Language',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: _servers!.keys.map((lang) {
                        final isSelected = lang == _selectedLanguage;
                        return FilterChip(
                          label: Text(lang.toUpperCase()),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              _changeLanguage(lang);
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

            // Servers List
            if (_servers != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Available Servers',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    if (_servers![_selectedLanguage] != null &&
                        _servers![_selectedLanguage]!.isNotEmpty)
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _servers![_selectedLanguage]!.length,
                        itemBuilder: (context, index) {
                          final server = _servers![_selectedLanguage]![index];
                          return ListTile(
                            title: Text(server.name),
                            trailing: const Icon(Icons.play_arrow),
                            onTap: () {
                              // Switch server and re-resolve stream
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Loading ${server.name}...'),
                                ),
                              );
                            },
                          );
                        },
                      ),
                  ],
                ),
              ),

            // Skip Times
            if (_skipTimes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Skip Times',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    ..._skipTimes.map((skip) => ListTile(
                          title: Text(skip.type.toUpperCase()),
                          subtitle: Text(
                            '${_formatTime(skip.start)} - ${_formatTime(skip.end)}',
                          ),
                        )),
                  ],
                ),
              ),

            // Subtitles
            if (_subtitles.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Subtitles',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: _subtitles.map((sub) {
                        return Chip(
                          label: Text(sub.language),
                          onDeleted: null,
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

            // Episodes List
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Episodes',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      childAspectRatio: 1.5,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                    ),
                    itemCount: _episodes.length,
                    itemBuilder: (context, index) {
                      final ep = _episodes[index];
                      final isSelected = ep.number == _currentEpisode;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _currentEpisode = ep.number;
                          });
                          _loadEpisode();
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.blue : Colors.grey,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Center(
                            child: Text(
                              ep.number.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerArea() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error, size: 48, color: Colors.white54),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadEpisode,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_streamUrl == null) {
      return const Center(
        child: Text(
          'No stream available',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    // TODO: Integrate with Chewie/VideoPlayer
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.play_circle, size: 64, color: Colors.white54),
          const SizedBox(height: 16),
          Text(
            'Stream URL loaded',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white54,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            _streamUrl!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white38,
                ),
          ),
        ],
      ),
    );
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }
}
