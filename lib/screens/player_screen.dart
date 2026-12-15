import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../models/channel.dart';

class PlayerScreen extends StatefulWidget {
  final Channel channel;
  const PlayerScreen({super.key, required this.channel});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  VideoPlayerController? _vc;
  ChewieController? _cc;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final vc = VideoPlayerController.networkUrl(
        Uri.parse(widget.channel.url),
        httpHeaders: const {'User-Agent': 'VineCastTV/1.0'},
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false, allowBackgroundPlayback: false),
      );
      await vc.initialize();
      vc.play();
      final cc = ChewieController(
        videoPlayerController: vc,
        autoPlay: true,
        looping: false,
        allowFullScreen: true,
        allowPlaybackSpeedChanging: false,
        showOptions: false,
        materialProgressColors: ChewieProgressColors(
          playedColor: const Color(0xFFE0A84A),
          handleColor: const Color(0xFFE0A84A),
          bufferedColor: Colors.white24,
          backgroundColor: Colors.white12,
        ),
        errorBuilder: (context, msg) => _ErrorView(message: msg, onRetry: _retry),
      );
      setState(() {
        _vc = vc;
        _cc = cc;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Yayın açılamadı.\n${widget.channel.url}\n\n$e';
        _loading = false;
      });
    }
  }

  Future<void> _retry() async {
    await _disposePlayer();
    _init();
  }

  Future<void> _disposePlayer() async {
    _cc?.dispose();
    _cc = null;
    await _vc?.dispose();
    _vc = null;
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _cc?.dispose();
    _vc?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: _loading
                  ? const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: Color(0xFFE0A84A)),
                        SizedBox(height: 16),
                        Text('Yayın açılıyor...', style: TextStyle(color: Colors.white70)),
                      ],
                    )
                  : _error != null
                      ? _ErrorView(message: _error!, onRetry: _retry)
                      : _cc != null
                          ? Chewie(controller: _cc!)
                          : const SizedBox.shrink(),
            ),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(
                children: [
                  _TvButton(
                    icon: Icons.arrow_back_rounded,
                    label: 'Geri',
                    onTap: () => Navigator.of(context).pop(),
                    autofocus: false,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.channel.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                  ),
                  _TvButton(icon: Icons.refresh_rounded, label: 'Yenile', onTap: _retry),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.tv_off_rounded, color: Color(0xFFE0A84A), size: 56),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 20),
          _TvButton(icon: Icons.refresh_rounded, label: 'Tekrar dene', onTap: onRetry, autofocus: true),
        ],
      ),
    );
  }
}

class _TvButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool autofocus;
  const _TvButton({required this.icon, required this.label, required this.onTap, this.autofocus = false});

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: autofocus,
      child: Builder(builder: (context) {
        final focused = Focus.of(context).hasFocus;
        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: focused ? const Color(0xFFE0A84A) : const Color(0xAA1E1E1E),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: focused ? const Color(0xFFE0A84A) : Colors.white24),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, color: focused ? Colors.black : Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(color: focused ? Colors.black : Colors.white, fontWeight: FontWeight.w700)),
            ]),
          ),
        );
      }),
    );
  }
}
