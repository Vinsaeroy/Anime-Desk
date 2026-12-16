import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

/// Memutar video YouTube resmi (episode atau trailer) di dalam aplikasi.
class YoutubeWatchScreen extends StatefulWidget {
  const YoutubeWatchScreen({
    super.key,
    required this.youtubeId,
    required this.title,
    this.source,
  });
  final String youtubeId;
  final String title;
  final String? source;

  @override
  State<YoutubeWatchScreen> createState() => _YoutubeWatchScreenState();
}

class _YoutubeWatchScreenState extends State<YoutubeWatchScreen> {
  late final _controller = YoutubePlayerController.fromVideoId(
    videoId: widget.youtubeId,
    autoPlay: true,
    params: const YoutubePlayerParams(showFullscreenButton: true),
  );

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: ListView(
        children: [
          YoutubePlayer(controller: _controller),
          ListTile(
            leading: const Icon(Icons.verified, color: Colors.lightBlueAccent),
            title: Text(widget.source ?? 'YouTube'),
            subtitle: const Text('Sumber resmi pemegang lisensi'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton.icon(
              onPressed: () => launchUrl(
                Uri.parse('https://www.youtube.com/watch?v=${widget.youtubeId}'),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Buka di aplikasi YouTube'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Jika video tidak bisa diputar di sini (dibatasi wilayah atau '
              'pemilik menonaktifkan pemutaran di aplikasi lain), buka di '
              'aplikasi YouTube.',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
