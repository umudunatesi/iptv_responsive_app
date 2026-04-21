// lib/features/live_tv/presentation/pages/channel_player_page.dart

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vlc_player/flutter_vlc_player.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/cast/cast_device_sheet.dart';
import '../../../../core/cast/cast_service.dart';
import '../../domain/live_tv_models.dart';

enum _PlayerTopAction {
  back,
  cast,
  close,
}

class ChannelPlayerPage extends StatefulWidget {
  final TvChannel channel;

  const ChannelPlayerPage({
    super.key,
    required this.channel,
  });

  @override
  State<ChannelPlayerPage> createState() => _ChannelPlayerPageState();
}

class _ChannelPlayerPageState extends State<ChannelPlayerPage> {
  VlcPlayerController? _vlcController;
  VideoPlayerController? _videoController;

  final FocusNode _playerFocusNode =
      FocusNode(debugLabel: 'channel_player_focus');
  final FocusNode _topBarFocusNode =
      FocusNode(debugLabel: 'channel_player_topbar');

  String? _errorMessage;
  bool _isReady = false;
  bool _isPlaying = false;
  bool _showControls = true;
  bool _isSeeking = false;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  double _volume = 1.0;
  double _brightnessOverlay = 0.0;

  Timer? _positionTimer;
  Timer? _hideControlsTimer;
  Timer? _actionFeedbackTimer;

  bool _showActionFeedback = false;
  String _actionFeedbackText = '';
  IconData _actionFeedbackIcon = Icons.info_outline;

  bool _isTopBarFocused = false;
  _PlayerTopAction _topAction =
      Platform.isAndroid || Platform.isIOS ? _PlayerTopAction.cast : _PlayerTopAction.close;

  bool get _useNativePlayer =>
      Platform.isWindows || Platform.isAndroid || Platform.isIOS;

  bool get _canCast => Platform.isAndroid || Platform.isIOS;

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
    _initPlayer();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _playerFocusNode.requestFocus();
    });
  }

  Future<void> _initPlayer() async {
    try {
      final url = widget.channel.streamUrl?.trim() ?? '';

      if (url.isEmpty) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'Stream URL bulunamadı.';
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
      });

      _stopTimers();

      if (_useNativePlayer) {
        final controller = VideoPlayerController.networkUrl(Uri.parse(url));
        _videoController = controller;

        controller.addListener(() {
          if (!mounted) return;

          final value = controller.value;

          if (value.hasError) {
            setState(() {
              _errorMessage = value.errorDescription ?? 'Video oynatma hatası';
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
      } catch (_) {}
    });
  }

  void _stopTimers() {
    _positionTimer?.cancel();
    _hideControlsTimer?.cancel();
    _actionFeedbackTimer?.cancel();
  }

  void _startHideControlsTimer() {
    _hideControlsTimer?.cancel();
    if (!_isPlaying) return;

    _hideControlsTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      setState(() {
        _showControls = false;
        _isTopBarFocused = false;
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

  Future<void> _togglePlayPause({bool showFeedback = false}) async {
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
          _isPlaying ? 'Oynat' : 'Duraklat',
          _isPlaying ? Icons.play_arrow : Icons.pause,
        );
      }

      _startHideControlsTimer();
    } catch (_) {}
  }

  Future<void> _seekRelative(int seconds, {bool showFeedback = false}) async {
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

  void _goBack() {
    Navigator.of(context).maybePop();
  }

  void _focusTopBar([_PlayerTopAction? action]) {
    setState(() {
      _showControls = true;
      _isTopBarFocused = true;
      _topAction = action ??
          (_canCast ? _PlayerTopAction.cast : _PlayerTopAction.close);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _topBarFocusNode.requestFocus();
    });

    _startHideControlsTimer();
  }

  void _focusPlayerSurface() {
    setState(() {
      _showControls = true;
      _isTopBarFocused = false;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _playerFocusNode.requestFocus();
    });

    _startHideControlsTimer();
  }

  Future<void> _showCastSheetAndCast({
    required String url,
    required String title,
    String? imageUrl,
    String contentType = 'application/x-mpegURL',
  }) async {
    if (url.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cast için geçerli video URL bulunamadı.')),
      );
      return;
    }

    if (!_canCast) {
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
    _focusTopBar(_PlayerTopAction.cast);
  }

  KeyEventResult _handleTopBarKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowLeft) {
      if (_canCast) {
        switch (_topAction) {
          case _PlayerTopAction.back:
            break;
          case _PlayerTopAction.cast:
            _topAction = _PlayerTopAction.back;
            break;
          case _PlayerTopAction.close:
            _topAction = _PlayerTopAction.cast;
            break;
        }
      } else {
        if (_topAction == _PlayerTopAction.close) {
          _topAction = _PlayerTopAction.back;
        }
      }
      setState(() {});
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      if (_canCast) {
        switch (_topAction) {
          case _PlayerTopAction.back:
            _topAction = _PlayerTopAction.cast;
            break;
          case _PlayerTopAction.cast:
            _topAction = _PlayerTopAction.close;
            break;
          case _PlayerTopAction.close:
            break;
        }
      } else {
        if (_topAction == _PlayerTopAction.back) {
          _topAction = _PlayerTopAction.close;
        }
      }
      setState(() {});
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      _focusPlayerSurface();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.gameButtonA) {
      switch (_topAction) {
        case _PlayerTopAction.back:
          _goBack();
          break;
        case _PlayerTopAction.cast:
          _showCastSheetAndCast(
            url: widget.channel.streamUrl ?? '',
            title: widget.channel.name,
            imageUrl: widget.channel.logoUrl,
            contentType: 'application/x-mpegURL',
          );
          break;
        case _PlayerTopAction.close:
          _goBack();
          break;
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.browserBack) {
      _goBack();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  KeyEventResult _handlePlayerKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowUp) {
      _focusTopBar(_canCast ? _PlayerTopAction.cast : _PlayerTopAction.close);
      return KeyEventResult.handled;
    }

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

    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.audioVolumeDown) {
      _decreaseVolume();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.audioVolumeUp) {
      _increaseVolume();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyM) {
      _toggleControls();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.browserBack) {
      _goBack();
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

  Widget _buildTopActionButton({
    required IconData icon,
    required bool focused,
    required VoidCallback onPressed,
    double size = 28,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: focused ? Colors.white : Colors.transparent,
          width: 2,
        ),
        boxShadow: focused
            ? [
                BoxShadow(
                  color: Colors.white.withOpacity(0.15),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ]
            : const [],
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, color: Colors.white, size: size),
        ),
      ),
    );
  }

  Widget _buildTopOverlay() {
    final backFocused = _isTopBarFocused && _topAction == _PlayerTopAction.back;
    final castFocused = _isTopBarFocused && _topAction == _PlayerTopAction.cast;
    final closeFocused = _isTopBarFocused && _topAction == _PlayerTopAction.close;

    return AnimatedOpacity(
      opacity: _showControls ? 1 : 0,
      duration: const Duration(milliseconds: 220),
      child: IgnorePointer(
        ignoring: !_showControls,
        child: Focus(
          focusNode: _topBarFocusNode,
          onKeyEvent: _handleTopBarKey,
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
                _buildTopActionButton(
                  icon: Icons.arrow_back,
                  focused: backFocused,
                  onPressed: _goBack,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.channel.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_canCast) ...[
                  _buildTopActionButton(
                    icon: Icons.cast,
                    focused: castFocused,
                    onPressed: () => _showCastSheetAndCast(
                      url: widget.channel.streamUrl ?? '',
                      title: widget.channel.name,
                      imageUrl: widget.channel.logoUrl,
                      contentType: 'application/x-mpegURL',
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                _buildTopActionButton(
                  icon: Icons.close,
                  focused: closeFocused,
                  onPressed: _goBack,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCenterOverlay() {
    final canSeek = _duration.inMilliseconds > 0;

    return AnimatedOpacity(
      opacity: _showControls ? 1 : 0,
      duration: const Duration(milliseconds: 220),
      child: IgnorePointer(
        ignoring: true,
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _OverlayCircleButton(
                icon: Icons.replay_10,
                enabled: canSeek,
              ),
              const SizedBox(width: 16),
              _OverlayCircleButton(
                icon: _isPlaying ? Icons.pause : Icons.play_arrow,
                enabled: true,
                isMain: true,
              ),
              const SizedBox(width: 16),
              _OverlayCircleButton(
                icon: Icons.forward_10,
                enabled: canSeek,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomOverlay() {
    final double progressMax =
        _duration.inMilliseconds > 0 ? _duration.inMilliseconds.toDouble() : 1;

    final double progressValue = _position.inMilliseconds
        .clamp(0, progressMax.toInt())
        .toDouble();

    return AnimatedOpacity(
      opacity: _showControls ? 1 : 0,
      duration: const Duration(milliseconds: 220),
      child: IgnorePointer(
        ignoring: !_showControls,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              _bottomHorizontalPadding(context),
              14,
              _bottomHorizontalPadding(context),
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
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 7),
                    overlayShape:
                        const RoundSliderOverlayShape(overlayRadius: 12),
                  ),
                  child: Slider(
                    value: progressValue,
                    min: 0,
                    max: progressMax,
                    onChangeStart: (_) {
                      setState(() {
                        _isSeeking = true;
                      });
                    },
                    onChanged: (value) {
                      setState(() {
                        _position = Duration(milliseconds: value.round());
                        _showControls = true;
                      });
                    },
                    onChangeEnd: (value) async {
                      await _seekTo(Duration(milliseconds: value.round()));
                      if (!mounted) return;
                      setState(() {
                        _isSeeking = false;
                      });
                    },
                  ),
                ),
                Row(
                  children: [
                    Text(
                      _formatDuration(_position),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: _controlSliderWidth(context),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.volume_up,
                            color: Colors.white70,
                            size: 18,
                          ),
                          Expanded(
                            child: Slider(
                              value: _volume,
                              min: 0,
                              max: 1,
                              onChanged: (value) => _setVolume(value),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _formatDuration(_duration),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionFeedbackOverlay() {
    return IgnorePointer(
      ignoring: true,
      child: AnimatedOpacity(
        opacity: _showActionFeedback ? 1 : 0,
        duration: const Duration(milliseconds: 160),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_actionFeedbackIcon, color: Colors.white),
                const SizedBox(width: 10),
                Text(
                  _actionFeedbackText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorOverlay() {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF111827),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.redAccent,
              size: 56,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Bir hata oluştu',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tekrar Dene'),
                ),
                OutlinedButton.icon(
                  onPressed: _goBack,
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Geri'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _stopTimers();
    _playerFocusNode.dispose();
    _topBarFocusNode.dispose();
    _vlcController?.stop();
    _vlcController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        focusNode: _playerFocusNode,
        autofocus: true,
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
                    color: Colors.white.withOpacity(_brightnessOverlay),
                  ),
                ),
              _buildTopOverlay(),
              _buildCenterOverlay(),
              _buildBottomOverlay(),
              _buildActionFeedbackOverlay(),
              if (_errorMessage != null) _buildErrorOverlay(),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverlayCircleButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final bool isMain;

  const _OverlayCircleButton({
    required this.icon,
    required this.enabled,
    this.isMain = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = isMain ? 68.0 : 58.0;
    final iconSize = isMain ? 34.0 : 28.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: enabled ? Colors.black87 : Colors.black45,
        shape: BoxShape.circle,
        border: Border.all(
          color: enabled ? Colors.white24 : Colors.white10,
          width: 1.5,
        ),
      ),
      child: Icon(
        icon,
        color: enabled ? Colors.white : Colors.white38,
        size: iconSize,
      ),
    );
  }
}