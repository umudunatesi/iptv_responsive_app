import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/session/app_session.dart';
import '../../../../core/xtream/xtream_config.dart';
import '../../domain/series_models.dart';
import 'series_episode_player_page.dart';

class SeriesDetailPage extends StatefulWidget {
  final SeriesItem series;
  final Map<String, dynamic> detail;

  const SeriesDetailPage({
    super.key,
    required this.series,
    required this.detail,
  });

  @override
  State<SeriesDetailPage> createState() => _SeriesDetailPageState();
}

class _SeriesDetailPageState extends State<SeriesDetailPage> {
  String? selectedSeasonKey;
  Map<String, EpisodeProgressInfo> _episodeProgressMap = {};

  final FocusNode _seasonSwitcherFocusNode =
      FocusNode(debugLabel: 'series_detail_season_switcher');
  final ScrollController _episodeScrollController = ScrollController();

  late List<FocusNode> _episodeFocusNodes;
  int _focusedEpisodeIndex = 0;
  bool _isSeasonSwitcherFocused = true;

  int _sortSeasonKeys(String a, String b) {
    final aNum = int.tryParse(a) ?? 0;
    final bNum = int.tryParse(b) ?? 0;
    return aNum.compareTo(bNum);
  }

  int _resolveEpisodeNumber(
    Map<String, dynamic> episodeMap,
    Map<String, dynamic> episodeInfo,
    int fallbackIndex,
  ) {
    final raw = episodeInfo['episode_num'] ??
        episodeMap['episode_num'] ??
        episodeInfo['episode_number'] ??
        episodeMap['episode_number'] ??
        episodeInfo['sort'] ??
        episodeMap['sort'];

    if (raw == null) return fallbackIndex + 1;
    return int.tryParse(raw.toString()) ?? (fallbackIndex + 1);
  }

  String _resolveEpisodeTitle(
    Map<String, dynamic> episodeMap,
    Map<String, dynamic> episodeInfo,
    int episodeNumber,
  ) {
    final title = (episodeInfo['title'] ??
            episodeMap['title'] ??
            episodeInfo['name'] ??
            episodeMap['name'])
        ?.toString()
        .trim();

    if (title != null && title.isNotEmpty) {
      return '$episodeNumber. Bölüm - $title';
    }

    return '$episodeNumber. Bölüm';
  }

  String _buildEpisodeStreamUrl(
    XtreamConfig config,
    Map<String, dynamic> episodeMap,
    Map<String, dynamic> episodeInfo,
  ) {
    final episodeId = (episodeMap['id'] ??
            episodeInfo['id'] ??
            episodeMap['episode_id'] ??
            episodeInfo['episode_id'])
        ?.toString()
        .trim();

    if (episodeId == null || episodeId.isEmpty) {
      throw Exception('Episode id bulunamadı');
    }

    final ext = (episodeInfo['container_extension'] ??
            episodeMap['container_extension'] ??
            'mp4')
        .toString()
        .trim();

    final cleanBaseUrl = config.baseUrl.endsWith('/')
        ? config.baseUrl.substring(0, config.baseUrl.length - 1)
        : config.baseUrl;

    return '$cleanBaseUrl/series/${config.username}/${config.password}/$episodeId.$ext';
  }

  List<String> _getSeasonKeys() {
    final episodesRaw = widget.detail['episodes'];

    if (episodesRaw is! Map) return [];

    final seasonKeys = episodesRaw.keys.map((e) => e.toString()).toList()
      ..sort(_sortSeasonKeys);

    return seasonKeys;
  }

  List<Map<String, dynamic>> _getSeasonEpisodes(String seasonKey) {
    final episodesRaw = widget.detail['episodes'];

    if (episodesRaw is! Map) return [];

    final seasonEpisodes = episodesRaw[seasonKey];
    if (seasonEpisodes is! List) return [];

    return seasonEpisodes.map<Map<String, dynamic>>((rawEpisode) {
      if (rawEpisode is Map) {
        return Map<String, dynamic>.from(
          rawEpisode.map(
            (key, value) => MapEntry(key.toString(), value),
          ),
        );
      }
      return <String, dynamic>{};
    }).toList();
  }

  List<EpisodeItem> _buildEpisodeItemsForSeason(String seasonKey) {
    final XtreamConfig? config = AppSession.config;
    if (config == null) return [];

    final seasonEpisodes = _getSeasonEpisodes(seasonKey);
    final items = <EpisodeItem>[];

    for (int i = 0; i < seasonEpisodes.length; i++) {
      final episodeMap = seasonEpisodes[i];

      final episodeInfo = episodeMap['info'] is Map
          ? Map<String, dynamic>.from(
              (episodeMap['info'] as Map).map(
                (key, value) => MapEntry(key.toString(), value),
              ),
            )
          : <String, dynamic>{};

      final episodeNumber = _resolveEpisodeNumber(
        episodeMap,
        episodeInfo,
        i,
      );

      final title = _resolveEpisodeTitle(
        episodeMap,
        episodeInfo,
        episodeNumber,
      );

      final streamUrl = _buildEpisodeStreamUrl(
        config,
        episodeMap,
        episodeInfo,
      );

      items.add(
        EpisodeItem(
          seasonNumber: int.tryParse(seasonKey) ?? 0,
          episodeNumber: episodeNumber,
          title: title,
          streamUrl: streamUrl,
        ),
      );
    }

    items.sort((a, b) => a.episodeNumber.compareTo(b.episodeNumber));
    return items;
  }

  String _progressKeyFor({
    required int seasonNumber,
    required int episodeNumber,
  }) {
    return 'series_progress_${widget.series.name}_${seasonNumber}_${episodeNumber}';
  }

  String _durationKeyFor({
    required int seasonNumber,
    required int episodeNumber,
  }) {
    return 'series_duration_${widget.series.name}_${seasonNumber}_${episodeNumber}';
  }

  Future<void> _loadSeasonProgress(String seasonKey) async {
    final prefs = await SharedPreferences.getInstance();
    final seasonEpisodes = _getSeasonEpisodes(seasonKey);
    final progressMap = <String, EpisodeProgressInfo>{};

    for (int i = 0; i < seasonEpisodes.length; i++) {
      final episodeMap = seasonEpisodes[i];

      final episodeInfo = episodeMap['info'] is Map
          ? Map<String, dynamic>.from(
              (episodeMap['info'] as Map).map(
                (key, value) => MapEntry(key.toString(), value),
              ),
            )
          : <String, dynamic>{};

      final seasonNumber = int.tryParse(seasonKey) ?? 0;
      final episodeNumber = _resolveEpisodeNumber(
        episodeMap,
        episodeInfo,
        i,
      );

      final progressMs = prefs.getInt(
            _progressKeyFor(
              seasonNumber: seasonNumber,
              episodeNumber: episodeNumber,
            ),
          ) ??
          0;

      final durationMs = prefs.getInt(
            _durationKeyFor(
              seasonNumber: seasonNumber,
              episodeNumber: episodeNumber,
            ),
          ) ??
          0;

      if (progressMs > 0 && durationMs > 0 && progressMs < durationMs) {
        progressMap['$seasonNumber-$episodeNumber'] = EpisodeProgressInfo(
          progress: Duration(milliseconds: progressMs),
          duration: Duration(milliseconds: durationMs),
        );
      }
    }

    if (!mounted) return;
    setState(() {
      _episodeProgressMap = progressMap;
    });
  }

  void _rebuildEpisodeFocusNodes() {
    for (final node in _episodeFocusNodes) {
      node.dispose();
    }

    final currentSeason = selectedSeasonKey;
    final count = currentSeason == null ? 0 : _getSeasonEpisodes(currentSeason).length;

    _episodeFocusNodes = List.generate(
      count,
      (index) => FocusNode(debugLabel: 'series_episode_item_$index'),
    );

    _focusedEpisodeIndex = count == 0 ? 0 : _focusedEpisodeIndex.clamp(0, count - 1);
  }

  void _ensureEpisodeVisible(int index) {
    if (!_episodeScrollController.hasClients) return;

    const itemExtent = 122.0;
    final targetOffset = (index * itemExtent) - 80;

    _episodeScrollController.animateTo(
      targetOffset.clamp(
        0,
        _episodeScrollController.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
    );
  }

  void _focusSeasonSwitcher() {
    setState(() {
      _isSeasonSwitcherFocused = true;
    });
    _seasonSwitcherFocusNode.requestFocus();
  }

  void _focusEpisode(int index) {
    if (_episodeFocusNodes.isEmpty) return;

    final safeIndex = index.clamp(0, _episodeFocusNodes.length - 1);

    setState(() {
      _isSeasonSwitcherFocused = false;
      _focusedEpisodeIndex = safeIndex;
    });

    _ensureEpisodeVisible(safeIndex);
    _episodeFocusNodes[safeIndex].requestFocus();
  }

  Future<void> _selectPrevSeason() async {
    final seasonKeys = _getSeasonKeys();
    final current = selectedSeasonKey;
    if (seasonKeys.isEmpty || current == null) return;

    final currentIndex = seasonKeys.indexOf(current);
    if (currentIndex <= 0) return;

    final nextSeason = seasonKeys[currentIndex - 1];

    setState(() {
      selectedSeasonKey = nextSeason;
      _focusedEpisodeIndex = 0;
    });

    _rebuildEpisodeFocusNodes();
    await _loadSeasonProgress(nextSeason);
  }

  Future<void> _selectNextSeason() async {
    final seasonKeys = _getSeasonKeys();
    final current = selectedSeasonKey;
    if (seasonKeys.isEmpty || current == null) return;

    final currentIndex = seasonKeys.indexOf(current);
    if (currentIndex == -1 || currentIndex >= seasonKeys.length - 1) return;

    final nextSeason = seasonKeys[currentIndex + 1];

    setState(() {
      selectedSeasonKey = nextSeason;
      _focusedEpisodeIndex = 0;
    });

    _rebuildEpisodeFocusNodes();
    await _loadSeasonProgress(nextSeason);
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

  Future<void> _openEpisodePlayer({
    required EpisodeItem episode,
    required List<EpisodeItem> seasonEpisodes,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SeriesEpisodePlayerPage(
          seriesName: widget.series.name,
          seasonNumber: episode.seasonNumber,
          episodeNumber: episode.episodeNumber,
          episodeTitle: episode.title,
          streamUrl: episode.streamUrl,
          episodes: seasonEpisodes,
          onEpisodeSelected: (selectedEpisode) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => SeriesEpisodePlayerPage(
                  seriesName: widget.series.name,
                  seasonNumber: selectedEpisode.seasonNumber,
                  episodeNumber: selectedEpisode.episodeNumber,
                  episodeTitle: selectedEpisode.title,
                  streamUrl: selectedEpisode.streamUrl,
                  episodes: seasonEpisodes,
                  onEpisodeSelected: (nextSelectedEpisode) {
                    _openEpisodePlayer(
                      episode: nextSelectedEpisode,
                      seasonEpisodes: seasonEpisodes,
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );

    final seasonKey = selectedSeasonKey;
    if (seasonKey != null) {
      await _loadSeasonProgress(seasonKey);
    }

    if (!mounted) return;
    if (_isSeasonSwitcherFocused) {
      _focusSeasonSwitcher();
    } else if (_episodeFocusNodes.isNotEmpty) {
      _focusEpisode(_focusedEpisodeIndex);
    }
  }

  KeyEventResult _handleSeasonKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowLeft) {
      _selectPrevSeason();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      _selectNextSeason();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      if (_episodeFocusNodes.isNotEmpty) {
        _focusEpisode(0);
      }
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

  KeyEventResult _handleEpisodeKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    final currentSeasonKey = selectedSeasonKey;
    if (currentSeasonKey == null) return KeyEventResult.ignored;

    final episodeItems = _buildEpisodeItemsForSeason(currentSeasonKey);

    if (key == LogicalKeyboardKey.arrowUp) {
      if (_focusedEpisodeIndex == 0) {
        _focusSeasonSwitcher();
      } else {
        _focusEpisode(_focusedEpisodeIndex - 1);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      if (_focusedEpisodeIndex < _episodeFocusNodes.length - 1) {
        _focusEpisode(_focusedEpisodeIndex + 1);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowLeft) {
      _focusSeasonSwitcher();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.gameButtonA) {
      if (episodeItems.isNotEmpty && _focusedEpisodeIndex < episodeItems.length) {
        _openEpisodePlayer(
          episode: episodeItems[_focusedEpisodeIndex],
          seasonEpisodes: episodeItems,
        );
      }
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

  @override
  void initState() {
    super.initState();
    _episodeFocusNodes = <FocusNode>[];

    final seasonKeys = _getSeasonKeys();
    if (seasonKeys.isNotEmpty) {
      selectedSeasonKey = seasonKeys.first;
      _loadSeasonProgress(seasonKeys.first);
      _rebuildEpisodeFocusNodes();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focusSeasonSwitcher();
    });
  }

  @override
  void dispose() {
    _seasonSwitcherFocusNode.dispose();
    _episodeScrollController.dispose();
    for (final node in _episodeFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  Widget _buildSeasonSwitcher(List<String> seasonKeys) {
    final currentSeasonKey = selectedSeasonKey ?? seasonKeys.first;
    final currentIndex = seasonKeys.indexOf(currentSeasonKey);
    final canGoPrev = currentIndex > 0;
    final canGoNext = currentIndex >= 0 && currentIndex < seasonKeys.length - 1;

    return Focus(
      focusNode: _seasonSwitcherFocusNode,
      onKeyEvent: _handleSeasonKey,
      child: Builder(
        builder: (context) {
          final isFocused = Focus.of(context).hasFocus;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isFocused ? Colors.white : Colors.white10,
                width: isFocused ? 2.5 : 1,
              ),
              boxShadow: isFocused
                  ? [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.12),
                        blurRadius: 18,
                        spreadRadius: 1,
                      ),
                    ]
                  : const [],
            ),
            child: Row(
              children: [
                Icon(
                  Icons.chevron_left,
                  color: canGoPrev ? Colors.white : Colors.white24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Center(
                    child: Text(
                      '$currentSeasonKey. Sezon',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: isFocused ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right,
                  color: canGoNext ? Colors.white : Colors.white24,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEpisodeList() {
    final XtreamConfig? config = AppSession.config;
    final episodesRaw = widget.detail['episodes'];

    if (config == null) {
      return const Text(
        'Xtream yapılandırması bulunamadı.',
        style: TextStyle(color: Colors.white70),
      );
    }

    if (episodesRaw == null) {
      return const Text(
        'Bölüm bilgisi bulunamadı.',
        style: TextStyle(color: Colors.white70),
      );
    }

    if (episodesRaw is! Map) {
      return Text(
        episodesRaw.toString(),
        style: const TextStyle(color: Colors.white70),
      );
    }

    final seasonKeys = _getSeasonKeys();

    if (seasonKeys.isEmpty) {
      return const Text(
        'Sezon bulunamadı.',
        style: TextStyle(color: Colors.white70),
      );
    }

    final currentSeasonKey = selectedSeasonKey ?? seasonKeys.first;
    final seasonEpisodes = _getSeasonEpisodes(currentSeasonKey);

    if (seasonEpisodes.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text(
          'Bu sezon için bölüm bulunamadı.',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    final episodeItems = _buildEpisodeItemsForSeason(currentSeasonKey);

    return ListView.builder(
      controller: _episodeScrollController,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: seasonEpisodes.length,
      itemBuilder: (context, i) {
        final episodeMap = seasonEpisodes[i];

        final episodeInfo = episodeMap['info'] is Map
            ? Map<String, dynamic>.from(
                (episodeMap['info'] as Map).map(
                  (key, value) => MapEntry(key.toString(), value),
                ),
              )
            : <String, dynamic>{};

        final episodeNumber = _resolveEpisodeNumber(
          episodeMap,
          episodeInfo,
          i,
        );

        final title = _resolveEpisodeTitle(
          episodeMap,
          episodeInfo,
          episodeNumber,
        );

        final shortCode =
            'S${currentSeasonKey.padLeft(2, '0')} E${episodeNumber.toString().padLeft(2, '0')}';
        final longCode = '$currentSeasonKey. Sezon · $episodeNumber. Bölüm';

        final episodeItem = episodeItems.firstWhere(
          (item) => item.episodeNumber == episodeNumber,
        );

        final seasonNumber = int.tryParse(currentSeasonKey) ?? 0;
        final progressInfo = _episodeProgressMap['$seasonNumber-$episodeNumber'];

        final percent = progressInfo != null &&
                progressInfo.duration.inMilliseconds > 0
            ? ((progressInfo.progress.inMilliseconds /
                        progressInfo.duration.inMilliseconds) *
                    100)
                .round()
                .clamp(0, 99)
            : 0;

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Focus(
            focusNode: _episodeFocusNodes[i],
            onKeyEvent: _handleEpisodeKey,
            onFocusChange: (focused) {
              if (focused && _focusedEpisodeIndex != i) {
                setState(() {
                  _focusedEpisodeIndex = i;
                  _isSeasonSwitcherFocused = false;
                });
                _ensureEpisodeVisible(i);
              }
            },
            child: Builder(
              builder: (context) {
                final isFocused = Focus.of(context).hasFocus;

                return AnimatedScale(
                  scale: isFocused ? 1.01 : 1.0,
                  duration: const Duration(milliseconds: 140),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    decoration: BoxDecoration(
                      color: isFocused
                          ? const Color(0xFF1B2433)
                          : const Color(0xFF111827),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isFocused ? Colors.white : Colors.white10,
                        width: isFocused ? 2.5 : 1,
                      ),
                      boxShadow: isFocused
                          ? [
                              BoxShadow(
                                color: Colors.white.withOpacity(0.12),
                                blurRadius: 18,
                                spreadRadius: 1,
                              ),
                            ]
                          : const [],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          _openEpisodePlayer(
                            episode: episodeItem,
                            seasonEpisodes: episodeItems,
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.black26,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: Colors.white,
                                  size: 30,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: isFocused
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      longCode,
                                      style: const TextStyle(color: Colors.white70),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      shortCode,
                                      style: const TextStyle(color: Colors.white54),
                                    ),
                                    if (progressInfo != null) ...[
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.orange.withOpacity(0.18),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: Colors.orange.withOpacity(0.35),
                                              ),
                                            ),
                                            child: Text(
                                              'Kaldığın yer: ${_formatDuration(progressInfo.progress)}',
                                              style: const TextStyle(
                                                color: Colors.orangeAccent,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.lightBlue.withOpacity(0.14),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: Colors.lightBlue.withOpacity(0.25),
                                              ),
                                            ),
                                            child: Text(
                                              '%$percent izlendi',
                                              style: const TextStyle(
                                                color: Colors.lightBlueAccent,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Icon(
                                Icons.chevron_right,
                                color: Colors.white70,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.detail['info'] is Map
        ? Map<String, dynamic>.from(
            (widget.detail['info'] as Map).map(
              (key, value) => MapEntry(key.toString(), value),
            ),
          )
        : <String, dynamic>{};

    final poster =
        (info['cover'] ?? widget.series.posterUrl ?? '').toString().trim();
    final title = (info['name'] ?? widget.series.name).toString();
    final plot = (info['plot'] ?? 'Açıklama yok').toString();
    final genre = (info['genre'] ?? '').toString();
    final rating = (info['rating'] ?? '').toString();
    final seasonKeys = _getSeasonKeys();

    return PopScope(
      child: Scaffold(
        backgroundColor: const Color(0xFF020B2A),
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 180,
                  height: 260,
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: poster.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            poster,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.movie_creation_outlined,
                              color: Colors.white,
                              size: 48,
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.movie_creation_outlined,
                          color: Colors.white,
                          size: 48,
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111827),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (genre.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Tür: $genre',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                        if (rating.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Puan: $rating',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Text(
                          plot,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 15,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Bölümler',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            if (seasonKeys.isNotEmpty) ...[
              _buildSeasonSwitcher(seasonKeys),
              const SizedBox(height: 16),
            ],
            _buildEpisodeList(),
          ],
        ),
      ),
    );
  }
}

class EpisodeProgressInfo {
  final Duration progress;
  final Duration duration;

  const EpisodeProgressInfo({
    required this.progress,
    required this.duration,
  });
}