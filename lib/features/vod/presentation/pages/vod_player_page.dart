import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vlc_player/flutter_vlc_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/cast/cast_device_sheet.dart';
import '../../../../core/cast/cast_service.dart';
import '../../domain/vod_models.dart';

class VodPlayerPage extends StatefulWidget {
  final VodItem item;

  const VodPlayerPage({
    super.key,
    required this.item,
  });

  @override
  State<VodPlayerPage> createState() => _VodPlayerPageState();
}

class _VodPlayerPageState extends State<VodPlayerPage> {
  VlcPlayerController? _vlcController;
  VideoPlayerController? _videoController;

  final FocusNode _playerFocusNode = FocusNode(debugLabel: 'vod_player_focus');

  String? _errorMessage;
  bool _isReady = false;
  bool _isPlaying = false;
  bool _showControls = true;
  bool _isSeeking = false;
  bool _resumeDialogShown = false;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  double _volume = 1.0;
  double _brightnessOverlay = 0.0;

  Timer? _positionTimer;
  Timer? _hideControlsTimer;
  Timer? _saveProgressTimer;
  Timer? _doubleTapOverlayTimer;
  Timer? _actionFeedbackTimer;

  int _doubleTapSeconds = 0;
  bool _doubleTapOnLeft = false;
  bool _showDoubleTapOverlay = false;

  bool _showActionFeedback = false;
  String _actionFeedbackText = '';
  IconData _actionFeedbackIcon = Icons.info_outline;

  bool get _useNativePlayer =>
      Platform.isWindows || Platform.isAndroid || Platform.isIOS;

  String get _progressKey => 'vod_progress_${widget.item.id}';
  String get _durationKey => 'vod_duration_${widget.item.id}';

  int _asInt(dynamic value, [int fallback = 0]) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? fallback;
  }

  double _asDouble(dynamic value, [double fallback = 0]) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? fallback;
  }

  bool _isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < 700;

  double _controlSliderWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 500) return 90;
    if (width < 700) return 110;
    if (width < 1100) return 130;
    return 150;
  }

  double _bottomHorizontalPadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 500) return 12;
    if (width < 700) return 16;
    return 20;
  }

  @override
  void initState() {
    super.initState();
    _enterFullscreen();
    _initPlayer();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _playerFocusNode.requestFocus();
    });
  }

  Future<void> _enterFullscreen() async {
    if (!(Platform.isAndroid || Platform.isIOS)) return;
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _exitFullscreen() async {
    if (!(Platform.isAndroid || Platform.isIOS)) return;
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _showActionOverlay(String text, IconData icon) {
    if (!mounted) return;

    setState(() {
      _actionFeedbackText = text;
      _actionFeedbackIcon = icon;
      _showActionFeedback = true;
      _showControls = true;
    });

    _actionFeedbackTimer?.cancel();
    _actionFeedbackTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() {
        _showActionFeedback = false;
      });
    });

    _startHideControlsTimer();
  }

  Future<void> _initPlayer() async {
    try {
      final url = (widget.item.streamUrl ?? '').trim();

      if (url.isEmpty) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'VOD stream URL bulunamadı.';
          _isReady = false;
        });
        return;
      }

      setState(() {
        _isReady = false;
        _errorMessage = null;
        _isPlaying = false;
        _position = Duration.zero;
        _duration = Duration.zero;
        _resumeDialogShown = false;
      });

      _stopTimers();

      if (_useNativePlayer) {
        final controller = VideoPlayerController.networkUrl(Uri.parse(url));
        _videoController = controller;

        controller.addListener(() async {
          if (!mounted) return;
          final value = controller.value;

          if (value.hasError) {
            setState(() {
              _errorMessage =
                  value.errorDescription ?? 'Video oynatma hatası';
              _isReady = false;
            });
            return;
          }

          if (!_isSeeking) {
            setState(() {
              _position = value.position;
              _duration = value.duration;
              _isPlaying = value.isPlaying;
            });
          }

          await _handlePlaybackCompletion();
        });

        await controller.initialize();
        await controller.setLooping(false);
        await controller.setVolume(_volume);
        await controller.play();

        if (!mounted) return;
        setState(() {
          _isReady = true;
          _errorMessage = null;
          _position = controller.value.position;
          _duration = controller.value.duration;
          _isPlaying = controller.value.isPlaying;
        });

        _startHideControlsTimer();
        _startSaveProgressTimer();
        await _tryResumePlayback();
      } else {
        final controller = VlcPlayerController.network(
          url,
          hwAcc: HwAcc.auto,
          autoInitialize: true,
          autoPlay: true,
          options: VlcPlayerOptions(),
        );

        _vlcController = controller;

        controller.addListener(() {
          if (!mounted) return;
          final value = controller.value;

          if (value.hasError) {
            setState(() {
              _errorMessage = value.errorDescription ?? 'VLC oynatma hatası';
              _isReady = false;
            });
          }
        });

        controller.addOnInitListener(() async {
          if (!mounted) return;

          try {
            await _vlcController?.setVolume((_volume * 100).round());
          } catch (_) {}

          setState(() {
            _isReady = true;
            _errorMessage = null;
            _isPlaying = true;
          });

          _startPositionTimer();
          _startHideControlsTimer();
          _startSaveProgressTimer();
          await _tryResumePlayback();
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isReady = false;
      });
    }
  }

  void _startPositionTimer() {
    _positionTimer?.cancel();
    _positionTimer = Timer.periodic(const Duration(milliseconds: 500), (_) async {
      if (!mounted || _vlcController == null || !_isReady || _useNativePlayer) {
        return;
      }

      try {
        final dynamic rawPosition = await _vlcController!.getPosition();
        final dynamic rawDuration = await _vlcController!.getDuration();
        final bool isPlaying = (await _vlcController!.isPlaying()) ?? false;

        final int positionMs = _asInt(rawPosition);
        final int durationMs = _asInt(rawDuration);

        if (!_isSeeking) {
          setState(() {
            _position = Duration(milliseconds: positionMs);
            _duration = Duration(milliseconds: durationMs);
            _isPlaying = isPlaying;
          });
        }

        await _handlePlaybackCompletion();
      } catch (_) {}
    });
  }

  void _startSaveProgressTimer() {
    _saveProgressTimer?.cancel();
    _saveProgressTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      await _saveProgress();
    });
  }

  void _stopTimers() {
    _positionTimer?.cancel();
    _hideControlsTimer?.cancel();
    _saveProgressTimer?.cancel();
    _doubleTapOverlayTimer?.cancel();
    _actionFeedbackTimer?.cancel();
  }

  void _startHideControlsTimer() {
    _hideControlsTimer?.cancel();
    if (!_isPlaying) return;

    _hideControlsTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      setState(() {
        _showControls = false;
      });
    });
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });

    if (_showControls) {
      _startHideControlsTimer();
    }
  }

  Future<void> _retry() async {
    _stopTimers();

    await _vlcController?.stop();
    await _vlcController?.dispose();
    await _videoController?.dispose();

    _vlcController = null;
    _videoController = null;

    if (!mounted) return;
    setState(() {
      _isReady = false;
      _errorMessage = null;
      _isPlaying = false;
      _position = Duration.zero;
      _duration = Duration.zero;
    });

    await _initPlayer();
    if (!mounted) return;
    _playerFocusNode.requestFocus();
  }

  Future<void> _togglePlayPause({bool showFeedback = true}) async {
    try {
      if (_useNativePlayer) {
        final controller = _videoController;
        if (controller == null || !controller.value.isInitialized) return;

        if (controller.value.isPlaying) {
          await controller.pause();
        } else {
          await controller.play();
        }

        setState(() {
          _isPlaying = controller.value.isPlaying;
          _showControls = true;
        });
      } else {
        final controller = _vlcController;
        if (controller == null) return;

        final isPlaying = await controller.isPlaying() ?? false;
        if (isPlaying) {
          await controller.pause();
        } else {
          await controller.play();
        }

        final current = await controller.isPlaying() ?? false;

        setState(() {
          _isPlaying = current;
          _showControls = true;
        });
      }

      if (showFeedback) {
        _showActionOverlay(
          _isPlaying ? 'Oynat' : 'Pause',
          _isPlaying ? Icons.play_arrow : Icons.pause,
        );
      }

      _startHideControlsTimer();
    } catch (_) {}
  }

  Future<void> _seekRelative(
    int seconds, {
    bool showFeedback = false,
  }) async {
    if (_duration.inMilliseconds <= 0) return;
    final target = _position + Duration(seconds: seconds);
    await _seekTo(target);

    if (showFeedback) {
      _showActionOverlay(
        seconds > 0 ? '$seconds sn ileri' : '${seconds.abs()} sn geri',
        seconds > 0 ? Icons.forward_10 : Icons.replay_10,
      );
    }
  }

  Future<void> _seekTo(Duration target) async {
    if (_duration.inMilliseconds <= 0) return;

    final int safeMs = _asInt(
      target.inMilliseconds.clamp(0, _duration.inMilliseconds),
    );
    final safeTarget = Duration(milliseconds: safeMs);

    try {
      if (_useNativePlayer) {
        final controller = _videoController;
        if (controller == null || !controller.value.isInitialized) return;
        await controller.seekTo(safeTarget);
      } else {
        final controller = _vlcController;
        if (controller == null) return;
        await controller.seekTo(safeTarget);
      }

      setState(() {
        _position = safeTarget;
        _showControls = true;
      });

      _startHideControlsTimer();
    } catch (_) {}
  }

  Future<void> _setVolume(double value, {bool showFeedback = false}) async {
    final double safeVolume = _asDouble(value.clamp(0.0, 1.0), 1.0);
    final int vlcVolume = _asInt((safeVolume * 100).round(), 100);

    try {
      if (_useNativePlayer) {
        await _videoController?.setVolume(safeVolume);
      } else {
        await _vlcController?.setVolume(vlcVolume);
      }

      setState(() {
        _volume = safeVolume;
        _showControls = true;
      });

      if (showFeedback) {
        _showActionOverlay(
          'Ses ${(safeVolume * 100).round()}',
          Icons.volume_up,
        );
      }
    } catch (_) {}
  }

  Future<void> _increaseVolume() async {
    await _setVolume(_volume + 0.1, showFeedback: true);
  }

  Future<void> _decreaseVolume() async {
    await _setVolume(_volume - 0.1, showFeedback: true);
  }

  Future<void> _saveProgress() async {
    if (!_isReady) return;
    if (_duration.inSeconds <= 0) return;
    if (_position.inSeconds <= 0) return;

    final remaining = _duration - _position;

    if (remaining.inSeconds <= 15) {
      await _clearProgress();
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_progressKey, _position.inMilliseconds);
    await prefs.setInt(_durationKey, _duration.inMilliseconds);
  }

  Future<void> _clearProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_progressKey);
    await prefs.remove(_durationKey);
  }

  Future<void> _tryResumePlayback() async {
    if (_resumeDialogShown) return;

    final prefs = await SharedPreferences.getInstance();
    final savedPositionMs = prefs.getInt(_progressKey) ?? 0;
    final savedDurationMs = prefs.getInt(_durationKey) ?? 0;

    if (savedPositionMs <= 0) return;
    if (!mounted) return;

    final savedPosition = Duration(milliseconds: savedPositionMs);
    final savedDuration = Duration(milliseconds: savedDurationMs);

    final effectiveDuration =
        _duration.inMilliseconds > 0 ? _duration : savedDuration;

    if (effectiveDuration.inMilliseconds > 0 &&
        savedPosition >= effectiveDuration) {
      await _clearProgress();
      return;
    }

    if (savedPosition.inSeconds < 10) return;

    _resumeDialogShown = true;

    final shouldResume = await showDialog<bool>(
          context: context,
          builder: (context) {
            return AlertDialog(
              backgroundColor: const Color(0xFF111827),
              title: const Text(
                'Kaldığın yerden devam et',
                style: TextStyle(color: Colors.white),
              ),
              content: Text(
                '${_formatDuration(savedPosition)} noktasından devam etmek ister misin?',
                style: const TextStyle(color: Colors.white70),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Baştan'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Devam Et'),
                ),
              ],
            );
          },
        ) ??
        false;

    if (!mounted) return;

    if (shouldResume) {
      await _seekTo(savedPosition);
    } else {
      await _clearProgress();
      await _seekTo(Duration.zero);
    }

    _playerFocusNode.requestFocus();
  }

  Future<void> _handlePlaybackCompletion() async {
    if (_duration.inMilliseconds <= 0) return;

    final remaining = _duration - _position;
    if (remaining.inSeconds <= 2 && _position.inSeconds > 0) {
      await _clearProgress();
    }
  }

  Future<void> _showCastSheetAndCast({
    required String url,
    required String title,
    String? imageUrl,
    String contentType = 'video/mp4',
  }) async {
    if (url.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cast için geçerli video URL bulunamadı.')),
      );
      return;
    }

    if (!(Platform.isAndroid || Platform.isIOS)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cast şu anda sadece Android ve iOS için etkin.'),
        ),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF111111),
      isScrollControlled: true,
      builder: (_) {
        return CastDeviceSheet(
          onConnected: () async {
            await CastService.castMedia(
              url: url,
              title: title,
              imageUrl: imageUrl,
              contentType: contentType,
            );
          },
        );
      },
    );

    if (!mounted) return;
    _playerFocusNode.requestFocus();
  }

  void _showSubtitleInfo() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Altyazı desteği için ayrıca altyazı kaynağı ve entegrasyon eklenmeli.',
        ),
      ),
    );
  }

  Future<void> _handleDoubleTapSeek({
    required bool leftSide,
  }) async {
    final seconds = leftSide ? -10 : 10;
    await _seekRelative(seconds);

    if (!mounted) return;

    setState(() {
      _doubleTapOnLeft = leftSide;
      _doubleTapSeconds = seconds.abs();
      _showDoubleTapOverlay = true;
      _showControls = false;
    });

    _doubleTapOverlayTimer?.cancel();
    _doubleTapOverlayTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() {
        _showDoubleTapOverlay = false;
      });
    });
  }

  KeyEventResult _handlePlayerKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.mediaPlayPause ||
        key == LogicalKeyboardKey.gameButtonA) {
      _togglePlayPause(showFeedback: true);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.mediaRewind) {
      _seekRelative(-10, showFeedback: true);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.mediaFastForward) {
      _seekRelative(10, showFeedback: true);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.audioVolumeUp) {
      _increaseVolume();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.audioVolumeDown) {
      _decreaseVolume();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.browserBack) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}';
    }

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  Widget _buildPlayerWidget() {
    if (_useNativePlayer) {
      if (_videoController == null || !_videoController!.value.isInitialized) {
        return const Center(child: CircularProgressIndicator());
      }

      final aspectRatio = _videoController!.value.aspectRatio == 0
          ? 16 / 9
          : _videoController!.value.aspectRatio;

      return Center(
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: VideoPlayer(_videoController!),
        ),
      );
    }

    if (_vlcController == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Center(
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: VlcPlayer(
          controller: _vlcController!,
          aspectRatio: 16 / 9,
          placeholder: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
      ),
    );
  }

  Widget _buildGestureLayer() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onDoubleTap: () => _handleDoubleTapSeek(leftSide: true),
            onTap: _toggleControls,
          ),
        ),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onDoubleTap: () => _handleDoubleTapSeek(leftSide: false),
            onTap: _toggleControls,
          ),
        ),
      ],
    );
  }

  Widget _buildDoubleTapOverlay() {
    if (!_showDoubleTapOverlay) return const SizedBox.shrink();

    return IgnorePointer(
      child: Align(
        alignment:
            _doubleTapOnLeft ? Alignment.centerLeft : Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _doubleTapOnLeft ? Icons.replay_10 : Icons.forward_10,
                  color: Colors.white,
                  size: 28,
                ),
                const SizedBox(width: 8),
                Text(
                  '$_doubleTapSeconds sn',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionFeedbackOverlay() {
    if (!_showActionFeedback) return const SizedBox.shrink();

    return IgnorePointer(
      child: Center(
        child: AnimatedOpacity(
          opacity: _showActionFeedback ? 1 : 0,
          duration: const Duration(milliseconds: 120),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.78),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _actionFeedbackIcon,
                  color: Colors.white,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Text(
                  _actionFeedbackText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopOverlay() {
    return AnimatedOpacity(
      opacity: _showControls ? 1 : 0,
      duration: const Duration(milliseconds: 220),
      child: IgnorePointer(
        ignoring: !_showControls,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black87,
                Colors.transparent,
              ],
            ),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (widget.item.quality.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        widget.item.quality,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                onPressed: _showSubtitleInfo,
                icon: const Icon(Icons.subtitles, color: Colors.white),
                tooltip: 'Altyazı',
              ),
              if (Platform.isAndroid || Platform.isIOS)
                IconButton(
                  onPressed: () => _showCastSheetAndCast(
                    url: widget.item.streamUrl ?? '',
                    title: widget.item.name,
                    imageUrl: widget.item.posterUrl,
                    contentType: 'video/mp4',
                  ),
                  icon: const Icon(Icons.cast, color: Colors.white),
                  tooltip: 'Ekran Yansıtma',
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCenterOverlay() {
    return AnimatedOpacity(
      opacity: _showControls ? 1 : 0,
      duration: const Duration(milliseconds: 220),
      child: IgnorePointer(
        ignoring: !_showControls,
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _CircleControlButton(
                icon: Icons.replay_10,
                onTap: () => _seekRelative(-10, showFeedback: true),
              ),
              const SizedBox(width: 18),
              _CircleControlButton(
                icon: _isPlaying ? Icons.pause : Icons.play_arrow,
                size: 68,
                iconSize: 36,
                onTap: () => _togglePlayPause(showFeedback: true),
              ),
              const SizedBox(width: 18),
              _CircleControlButton(
                icon: Icons.forward_10,
                onTap: () => _seekRelative(10, showFeedback: true),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomOverlay() {
    final hasDuration = _duration.inMilliseconds > 0;
    final maxMs = hasDuration ? _duration.inMilliseconds : 1;
    final currentMs = _position.inMilliseconds.clamp(0, maxMs).toDouble();

    return AnimatedOpacity(
      opacity: _showControls ? 1 : 0,
      duration: const Duration(milliseconds: 220),
      child: IgnorePointer(
        ignoring: !_showControls,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isMobile = _isMobile(context);
              final sliderWidth = _controlSliderWidth(context);
              final horizontalPadding = _bottomHorizontalPadding(context);

              return Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  18,
                  horizontalPadding,
                  16,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black87,
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          _formatDuration(_position),
                          style: const TextStyle(color: Colors.white70),
                        ),
                        Expanded(
                          child: Slider(
                            value: currentMs,
                            min: 0,
                            max: maxMs.toDouble(),
                            onChangeStart: hasDuration
                                ? (_) {
                                    setState(() {
                                      _isSeeking = true;
                                    });
                                  }
                                : null,
                            onChanged: hasDuration
                                ? (value) {
                                    setState(() {
                                      _position =
                                          Duration(milliseconds: value.round());
                                    });
                                  }
                                : null,
                            onChangeEnd: hasDuration
                                ? (value) async {
                                    setState(() {
                                      _isSeeking = false;
                                    });
                                    await _seekTo(
                                      Duration(milliseconds: value.round()),
                                    );
                                  }
                                : null,
                          ),
                        ),
                        Text(
                          hasDuration ? _formatDuration(_duration) : '--:--',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (isMobile) ...[
                      Row(
                        children: [
                          const Icon(
                            Icons.volume_up,
                            color: Colors.white70,
                            size: 20,
                          ),
                          SizedBox(
                            width: sliderWidth,
                            child: Slider(
                              value: _volume,
                              min: 0,
                              max: 1,
                              onChanged: _setVolume,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.brightness_6,
                            color: Colors.white70,
                            size: 20,
                          ),
                          Expanded(
                            child: Slider(
                              value: _brightnessOverlay,
                              min: 0,
                              max: 0.6,
                              onChanged: (value) {
                                setState(() {
                                  _brightnessOverlay = value;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Text(
                            widget.item.quality.trim().isEmpty
                                ? 'VOD'
                                : widget.item.quality,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      Row(
                        children: [
                          const Icon(Icons.volume_up, color: Colors.white70, size: 20),
                          SizedBox(
                            width: sliderWidth,
                            child: Slider(
                              value: _volume,
                              min: 0,
                              max: 1,
                              onChanged: _setVolume,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.brightness_6,
                            color: Colors.white70,
                            size: 20,
                          ),
                          SizedBox(
                            width: sliderWidth,
                            child: Slider(
                              value: _brightnessOverlay,
                              min: 0,
                              max: 0.6,
                              onChanged: (value) {
                                setState(() {
                                  _brightnessOverlay = value;
                                });
                              },
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: Text(
                              widget.item.quality.trim().isEmpty
                                  ? 'VOD'
                                  : widget.item.quality,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerContent() {
    final streamUrl = widget.item.streamUrl ?? '';

    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.redAccent,
              size: 56,
            ),
            const SizedBox(height: 12),
            Text(
              widget.item.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 14),
            SelectableText(
              streamUrl,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.lightBlueAccent,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tekrar Dene'),
            ),
          ],
        ),
      );
    }

    if (!_isReady) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return Focus(
      autofocus: true,
      focusNode: _playerFocusNode,
      onKeyEvent: _handlePlayerKey,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleControls,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildPlayerWidget(),
            if (_brightnessOverlay > 0)
              IgnorePointer(
                child: Container(
                  color: Colors.black.withOpacity(_brightnessOverlay),
                ),
              ),
            _buildGestureLayer(),
            _buildDoubleTapOverlay(),
            _buildActionFeedbackOverlay(),
            _buildTopOverlay(),
            _buildCenterOverlay(),
            _buildBottomOverlay(),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _saveProgress();
    _stopTimers();
    _playerFocusNode.dispose();
    _vlcController?.stop();
    _vlcController?.dispose();
    _videoController?.dispose();
    _exitFullscreen();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SizedBox.expand(
          child: _buildPlayerContent(),
        ),
      ),
    );
  }
}

class _CircleControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final double iconSize;

  const _CircleControlButton({
    required this.icon,
    required this.onTap,
    this.size = 56,
    this.iconSize = 28,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            color: Colors.white,
            size: iconSize,
          ),
        ),
      ),
    );
  }
}