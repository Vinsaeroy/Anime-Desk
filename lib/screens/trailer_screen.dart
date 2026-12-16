import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

/// Memutar trailer resmi dari YouTube.
class TrailerScreen extends StatefulWidget {
  const TrailerScreen({super.key, required this.youtubeId, required this.title});
  final String youtubeId;
  final String title;

  @override
  State<TrailerScreen> createState() => _TrailerScreenState();
}

class _TrailerScreenState extends State<TrailerScreen> {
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
    return Scaffold(
      appBar: AppBar(title: Text('Trailer • ${widget.title}')),
      body: Column(
        children: [
          YoutubePlayer(controller: _controller),
        ],
      ),
    );
  }
}
