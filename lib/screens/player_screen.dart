import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../config.dart';
import '../models/anime.dart';
import '../services/ad_service.dart';
import '../services/subscription_service.dart';
import '../widgets/banner_ad_widget.dart';
import 'paywall_screen.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.anime, required this.index});
  final Anime anime;
  final int index;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late int _index = widget.index;
  VideoPlayerController? _video;
  ChewieController? _chewie;
  String? _error;

  Episode get _ep => widget.anime.episodes[_index];

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    _chewie?.dispose();
    await _video?.dispose();
    setState(() {
      _chewie = null;
      _error = null;
    });
    final v = VideoPlayerController.networkUrl(Uri.parse(_ep.videoUrl));
    _video = v;
    try {
      await v.initialize();
      if (!mounted || _video != v) return;
      setState(() {
        _chewie = ChewieController(
          videoPlayerController: v,
          autoPlay: true,
          allowPlaybackSpeedChanging: true,
          deviceOrientationsAfterFullScreen: const [DeviceOrientation.portraitUp],
        );
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Video gagal dimuat.\n$e');
    }
  }

  void _goTo(int i) {
    final premium = context.read<SubscriptionService>().isPremium;
    _video?.pause();
    AdService.showInterstitial(
      isPremium: premium,
      onDone: () {
        if (!mounted) return;
        setState(() => _index = i);
        _open();
      },
    );
  }

  @override
  void dispose() {
    _chewie?.dispose();
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final premium = context.watch<SubscriptionService>().isPremium;
    final eps = widget.anime.episodes;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.anime.title} • Eps ${_ep.number}')),
      body: Column(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              color: Colors.black,
              child: _error != null
                  ? Center(
                      child: Text(_error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70)))
                  : _chewie == null
                      ? const Center(child: CircularProgressIndicator())
                      : Chewie(controller: _chewie!),
            ),
          ),
          if (AppConfig.episodeVideoUrlTemplate.isEmpty &&
              AppConfig.catalogApiBaseUrl.isEmpty)
            Container(
              width: double.infinity,
              color: Colors.orange.withValues(alpha: 0.15),
              padding: const EdgeInsets.all(10),
              child: const Text(
                'Ini VIDEO CONTOH, bukan episode asli. Episode asli diputar '
                'setelah server video berlisensi Anda disambungkan '
                '(AppConfig.episodeVideoUrlTemplate).',
                style: TextStyle(fontSize: 12),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                  icon: const Icon(Icons.skip_previous),
                  label: const Text('Sebelumnya'),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _index < eps.length - 1 ? () => _goTo(_index + 1) : null,
                  icon: const Icon(Icons.skip_next),
                  label: const Text('Berikutnya'),
                ),
              ],
            ),
          ),
          if (!premium)
            ListTile(
              tileColor: Colors.amber.withValues(alpha: 0.12),
              leading: const Icon(Icons.workspace_premium, color: Colors.amber),
              title: const Text('Nonton tanpa iklan'),
              subtitle: const Text('Berlangganan Premium mulai sekarang'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const PaywallScreen())),
            ),
          const BannerAdWidget(),
          Expanded(
            child: ListView.builder(
              itemCount: eps.length,
              itemBuilder: (_, i) => ListTile(
                selected: i == _index,
                leading: Icon(i == _index ? Icons.equalizer : Icons.play_arrow),
                title: Text(eps[i].title),
                onTap: i == _index ? null : () => _goTo(i),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
