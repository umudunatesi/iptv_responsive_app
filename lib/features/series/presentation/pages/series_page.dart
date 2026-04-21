// lib/features/series/presentation/pages/series_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/session/app_session.dart';
import '../../../../core/xtream/xtream_config.dart';
import '../../../live_tv/presentation/widgets/category_sidebar.dart';
import '../../data/datasources/xtream_series_service.dart';
import '../../data/repositories/series_repository.dart';
import '../../domain/series_models.dart';
import 'series_detail_page.dart';

enum _SeriesFocusArea {
  sidebar,
  continueWatching,
  grid,
}

class SeriesPage extends StatefulWidget {
  const SeriesPage({super.key});

  @override
  State<SeriesPage> createState() => _SeriesPageState();
}

class _SeriesPageState extends State<SeriesPage> {
  bool isLoading = true;
  String? errorMessage;

  List<SeriesCategory> categories = [];
  List<SeriesItem> items = [];
  SeriesCategory? selectedCategory;

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _contentScrollController = ScrollController();
  final ScrollController _gridScrollController = ScrollController();
  final ScrollController _continueScrollController = ScrollController();

  String _searchQuery = '';
  String _categorySearchQuery = '';

  Map<String, SeriesContinueInfo> _continueMap = {};

  _SeriesFocusArea _focusArea = _SeriesFocusArea.sidebar;
  int _gridFocusedIndex = 0;
  int _continueFocusedIndex = 0;

  List<FocusNode> _gridItemFocusNodes = <FocusNode>[];
  List<FocusNode> _continueFocusNodes = <FocusNode>[];

  static const int _crossAxisCount = 5;
  static const double _gridPadding = 16;
  static const double _mainSpacing = 14;
  static const double _itemHeight = 260;
  static const double _continueCardWidth = 300;
  static const double _continueSectionHeight = 205;

  List<SeriesCategory> get filteredCategories {
    if (_categorySearchQuery.trim().isEmpty) return categories;
    return categories.where((e) {
      return e.name.toLowerCase().contains(_categorySearchQuery.toLowerCase());
    }).toList();
  }

  List<SeriesItem> get filteredItems {
    if (_searchQuery.trim().isEmpty) return items;
    return items.where((e) {
      return e.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  List<SeriesItem> get continueWatchingItems {
    final continued =
        items.where((item) => _continueMap.containsKey(item.id)).toList();
    continued.sort((a, b) {
      final aInfo = _continueMap[a.id]!;
      final bInfo = _continueMap[b.id]!;
      return bInfo.progress.inMilliseconds
          .compareTo(aInfo.progress.inMilliseconds);
    });
    return continued;
  }

  bool get _hasContinueSection => continueWatchingItems.isNotEmpty;

  Future<void> _load(String categoryId) async {
    final XtreamConfig? config = AppSession.config;

    if (config == null) {
      setState(() {
        errorMessage = 'Önce Xtream giriş bilgilerini girin.';
        isLoading = false;
      });
      return;
    }

    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final repository = SeriesRepository(
        service: XtreamSeriesService(config: config),
      );

      final loadedCategories = await repository.getCategories();
      final currentCategoryId =
          categoryId.isEmpty ? loadedCategories.first.id : categoryId;
      final loadedItems = await repository.getItems(currentCategoryId);

      if (!mounted) return;
      setState(() {
        categories = loadedCategories;
        selectedCategory = loadedCategories.firstWhere(
          (e) => e.id == currentCategoryId,
          orElse: () => loadedCategories.first,
        );
        items = loadedItems;
        isLoading = false;
        _gridFocusedIndex = 0;
        _continueFocusedIndex = 0;
      });

      await _loadContinueProgressForItems(loadedItems);
      _rebuildAllFocusNodes();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _loadContinueProgressForItems(List<SeriesItem> loadedItems) async {
    final prefs = await SharedPreferences.getInstance();
    final map = <String, SeriesContinueInfo>{};

    for (final item in loadedItems) {
      final keys = prefs.getKeys();
      final prefix = 'series_progress_${item.name}_';

      final matchingProgressKeys = keys.where((key) => key.startsWith(prefix));

      SeriesContinueInfo? bestInfo;

      for (final progressKey in matchingProgressKeys) {
        final progressMs = prefs.getInt(progressKey) ?? 0;
        if (progressMs <= 0) continue;

        final suffix = progressKey.substring(prefix.length);
        final parts = suffix.split('_');
        if (parts.length < 2) continue;

        final seasonNumber = int.tryParse(parts[0]) ?? 0;
        final episodeNumber = int.tryParse(parts[1]) ?? 0;

        final durationKey =
            'series_duration_${item.name}_${seasonNumber}_$episodeNumber';
        final durationMs = prefs.getInt(durationKey) ?? 0;

        if (durationMs <= 0 || progressMs >= durationMs) continue;

        final candidate = SeriesContinueInfo(
          seasonNumber: seasonNumber,
          episodeNumber: episodeNumber,
          progress: Duration(milliseconds: progressMs),
          duration: Duration(milliseconds: durationMs),
        );

        if (bestInfo == null ||
            candidate.progress.inMilliseconds >
                bestInfo.progress.inMilliseconds) {
          bestInfo = candidate;
        }
      }

      if (bestInfo != null) {
        map[item.id] = bestInfo;
      }
    }

    if (!mounted) return;
    setState(() {
      _continueMap = map;
    });
  }

  Future<void> _openSeriesDetail(SeriesItem item) async {
    final XtreamConfig? config = AppSession.config;

    if (config == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Önce Xtream giriş bilgilerini girin.'),
        ),
      );
      return;
    }

    try {
      final repository = SeriesRepository(
        service: XtreamSeriesService(config: config),
      );

      final detail = await repository.getSeriesDetail(item.id);

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SeriesDetailPage(
            series: item,
            detail: detail,
          ),
        ),
      );

      await _loadContinueProgressForItems(items);
      _rebuildAllFocusNodes();

      if (!mounted) return;

      if (_focusArea == _SeriesFocusArea.continueWatching && _hasContinueSection) {
        _focusContinue(_continueFocusedIndex);
      } else {
        _focusGrid(_gridFocusedIndex);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Dizi detayları alınamadı: $e'),
        ),
      );
    }
  }

  void _rebuildAllFocusNodes() {
    for (final node in _gridItemFocusNodes) {
      node.dispose();
    }
    for (final node in _continueFocusNodes) {
      node.dispose();
    }

    _gridItemFocusNodes = List.generate(
      filteredItems.length,
      (index) => FocusNode(debugLabel: 'series_grid_item_$index'),
    );

    _continueFocusNodes = List.generate(
      continueWatchingItems.length,
      (index) => FocusNode(debugLabel: 'series_continue_item_$index'),
    );

    if (_gridItemFocusNodes.isNotEmpty) {
      _gridFocusedIndex = _gridFocusedIndex.clamp(0, _gridItemFocusNodes.length - 1);
    } else {
      _gridFocusedIndex = 0;
    }

    if (_continueFocusNodes.isNotEmpty) {
      _continueFocusedIndex =
          _continueFocusedIndex.clamp(0, _continueFocusNodes.length - 1);
    } else {
      _continueFocusedIndex = 0;
    }
  }

  void _goBack() {
    if (_focusArea != _SeriesFocusArea.sidebar) {
      _focusSidebar();
      return;
    }

    Navigator.of(context).maybePop();
  }

  void _focusSidebar() {
    if (!mounted) return;
    setState(() {
      _focusArea = _SeriesFocusArea.sidebar;
    });
  }

  void _focusContinue([int index = 0]) {
    if (!_hasContinueSection || _continueFocusNodes.isEmpty) {
      _focusGrid();
      return;
    }

    final safeIndex = index.clamp(0, _continueFocusNodes.length - 1);

    setState(() {
      _focusArea = _SeriesFocusArea.continueWatching;
      _continueFocusedIndex = safeIndex;
    });

    _ensureContinueVisible(safeIndex);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _continueFocusNodes.isEmpty) return;
      _continueFocusNodes[safeIndex].requestFocus();
    });
  }

  void _focusGrid([int index = 0]) {
    if (!mounted) return;
    if (filteredItems.isEmpty) return;

    final safeIndex = _safeGridIndex(index);

    setState(() {
      _focusArea = _SeriesFocusArea.grid;
      _gridFocusedIndex = safeIndex;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _requestGridFocus(safeIndex);
    });
  }

  int _safeGridIndex(int index) {
    if (filteredItems.isEmpty) return 0;
    if (index < 0) return 0;
    if (index >= filteredItems.length) return filteredItems.length - 1;
    return index;
  }

  void _ensureGridItemVisible(int index) {
    if (!_gridScrollController.hasClients) return;

    final row = index ~/ _crossAxisCount;
    final rowExtent = _itemHeight + _mainSpacing;
    final targetOffset = (_gridPadding + (row * rowExtent)) - 40;

    _gridScrollController.animateTo(
      targetOffset.clamp(
        0.0,
        _gridScrollController.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
    );
  }

  void _ensureContinueVisible(int index) {
    if (_contentScrollController.hasClients) {
      _contentScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
      );
    }

    if (!_continueScrollController.hasClients) return;

    final targetOffset = (index * (_continueCardWidth + 14)) - 40;
    _continueScrollController.animateTo(
      targetOffset.clamp(
        0.0,
        _continueScrollController.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
    );
  }

  void _requestGridFocus(int index) {
    if (filteredItems.isEmpty || _gridItemFocusNodes.isEmpty) return;

    final safeIndex = _safeGridIndex(index);

    setState(() {
      _gridFocusedIndex = safeIndex;
    });

    _ensureGridItemVisible(safeIndex);

    final node = _gridItemFocusNodes[safeIndex];
    if (!node.hasFocus) {
      node.requestFocus();
    }
  }

  void _moveGridLeft() {
    if (filteredItems.isEmpty) return;

    final isFirstColumn = _gridFocusedIndex % _crossAxisCount == 0;
    if (isFirstColumn) {
      _focusSidebar();
      return;
    }

    _requestGridFocus(_gridFocusedIndex - 1);
  }

  void _moveGridRight() {
    if (filteredItems.isEmpty) return;

    final next = _gridFocusedIndex + 1;
    final sameRow =
        (_gridFocusedIndex ~/ _crossAxisCount) == (next ~/ _crossAxisCount);

    if (next < filteredItems.length && sameRow) {
      _requestGridFocus(next);
    }
  }

  void _moveGridUp() {
    if (filteredItems.isEmpty) return;

    final next = _gridFocusedIndex - _crossAxisCount;
    if (next >= 0) {
      _requestGridFocus(next);
      return;
    }

    if (_hasContinueSection) {
      final targetIndex = _gridFocusedIndex.clamp(
        0,
        _continueFocusNodes.isEmpty ? 0 : _continueFocusNodes.length - 1,
      );
      _focusContinue(targetIndex);
    }
  }

  void _moveGridDown() {
    if (filteredItems.isEmpty) return;

    final next = _gridFocusedIndex + _crossAxisCount;
    if (next < filteredItems.length) {
      _requestGridFocus(next);
    }
  }

  KeyEventResult _handleGridKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowLeft) {
      _moveGridLeft();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      _moveGridRight();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      _moveGridUp();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      _moveGridDown();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.gameButtonA ||
        key == LogicalKeyboardKey.space) {
      if (filteredItems.isNotEmpty) {
        _openSeriesDetail(filteredItems[_gridFocusedIndex]);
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

  KeyEventResult _handleContinueKey(int index, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    final continued = continueWatchingItems;

    if (continued.isEmpty) {
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.arrowLeft) {
      if (index == 0) {
        _focusSidebar();
      } else {
        _focusContinue(index - 1);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      if (index < continued.length - 1) {
        _focusContinue(index + 1);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      final targetIndex = index.clamp(0, filteredItems.isEmpty ? 0 : filteredItems.length - 1);
      _focusGrid(targetIndex);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.gameButtonA) {
      _openSeriesDetail(continued[index]);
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

  Widget _buildContinueWatchingSection() {
    final continued = continueWatchingItems;

    if (continued.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Text(
            'İzlemeye Devam Et',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(
          height: _continueSectionHeight,
          child: ListView.separated(
            controller: _continueScrollController,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: continued.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final item = continued[index];
              final info = _continueMap[item.id]!;
              final percent = info.duration.inMilliseconds > 0
                  ? ((info.progress.inMilliseconds / info.duration.inMilliseconds) * 100)
                      .round()
                      .clamp(0, 99)
                  : 0;

              return Focus(
                focusNode: _continueFocusNodes[index],
                onKeyEvent: (_, event) => _handleContinueKey(index, event),
                onFocusChange: (focused) {
                  if (focused && _continueFocusedIndex != index) {
                    setState(() {
                      _focusArea = _SeriesFocusArea.continueWatching;
                      _continueFocusedIndex = index;
                    });
                    _ensureContinueVisible(index);
                  }
                },
                child: Builder(
                  builder: (context) {
                    final isFocused = Focus.of(context).hasFocus;

                    return AnimatedScale(
                      scale: isFocused ? 1.03 : 1.0,
                      duration: const Duration(milliseconds: 140),
                      curve: Curves.easeOut,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: _continueCardWidth,
                        decoration: BoxDecoration(
                          color: const Color(0xFF111827),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isFocused ? Colors.white : Colors.white10,
                            width: isFocused ? 3 : 1,
                          ),
                          boxShadow: isFocused
                              ? [
                                  BoxShadow(
                                    color: Colors.white.withOpacity(0.18),
                                    blurRadius: 22,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : const [],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _openSeriesDetail(item),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: const BorderRadius.horizontal(
                                    left: Radius.circular(14),
                                  ),
                                  child: SizedBox(
                                    width: 120,
                                    height: double.infinity,
                                    child: item.posterUrl != null &&
                                            item.posterUrl!.isNotEmpty
                                        ? Image.network(
                                            item.posterUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Container(
                                              color: Colors.black26,
                                              child: const Icon(
                                                Icons.movie_creation_outlined,
                                                color: Colors.white,
                                                size: 40,
                                              ),
                                            ),
                                          )
                                        : Container(
                                            color: Colors.black26,
                                            child: const Icon(
                                              Icons.movie_creation_outlined,
                                              color: Colors.white,
                                              size: 40,
                                            ),
                                          ),
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.withOpacity(0.9),
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: const Text(
                                            'Devam ediliyor',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          item.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          'S${info.seasonNumber} E${info.episodeNumber}',
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Kaldığın yer: ${_formatDuration(info.progress)}',
                                          style: const TextStyle(
                                            color: Colors.orangeAccent,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '%$percent izlendi',
                                          style: const TextStyle(
                                            color: Colors.lightBlueAccent,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const Spacer(),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(999),
                                          child: LinearProgressIndicator(
                                            value: percent / 100,
                                            minHeight: 6,
                                            backgroundColor: Colors.white12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildSeriesGrid() {
    if (filteredItems.isEmpty) {
      return const Center(
        child: Text(
          'İçerik bulunamadı',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 16,
          ),
        ),
      );
    }

    return GridView.builder(
      controller: _gridScrollController,
      padding: const EdgeInsets.all(_gridPadding),
      itemCount: filteredItems.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _crossAxisCount,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 0.72,
      ),
      itemBuilder: (context, index) {
        final item = filteredItems[index];
        final continueInfo = _continueMap[item.id];

        return Focus(
          focusNode: _gridItemFocusNodes[index],
          onKeyEvent: _handleGridKey,
          onFocusChange: (focused) {
            if (focused && _gridFocusedIndex != index) {
              setState(() {
                _focusArea = _SeriesFocusArea.grid;
                _gridFocusedIndex = index;
              });
              _ensureGridItemVisible(index);
            }
          },
          child: Builder(
            builder: (context) {
              final isFocused = Focus.of(context).hasFocus;

              final percent = continueInfo != null &&
                      continueInfo.duration.inMilliseconds > 0
                  ? ((continueInfo.progress.inMilliseconds /
                              continueInfo.duration.inMilliseconds) *
                          100)
                      .round()
                      .clamp(0, 99)
                  : 0;

              return AnimatedScale(
                scale: isFocused ? 1.04 : 1.0,
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOut,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  curve: Curves.easeOut,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isFocused ? Colors.white : Colors.white10,
                      width: isFocused ? 3 : 1,
                    ),
                    boxShadow: isFocused
                        ? [
                            BoxShadow(
                              color: Colors.white.withOpacity(0.18),
                              blurRadius: 22,
                              spreadRadius: 2,
                            ),
                          ]
                        : const [],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _openSeriesDetail(item),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isFocused
                              ? const Color(0xFF1B2433)
                              : const Color(0xFF111827),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: item.posterUrl != null &&
                                            item.posterUrl!.isNotEmpty
                                        ? ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            child: Image.network(
                                              item.posterUrl!,
                                              width: double.infinity,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) =>
                                                  const Center(
                                                child: Icon(
                                                  Icons.movie_creation_outlined,
                                                  color: Colors.white,
                                                  size: 40,
                                                ),
                                              ),
                                            ),
                                          )
                                        : Container(
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF1F2937),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Center(
                                              child: Icon(
                                                Icons.movie_creation_outlined,
                                                color: Colors.white,
                                                size: 40,
                                              ),
                                            ),
                                          ),
                                  ),
                                  if (continueInfo != null)
                                    Positioned(
                                      top: 8,
                                      left: 8,
                                      right: 8,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  Colors.orange.withOpacity(0.92),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: const Text(
                                              'Devam ediliyor',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black87,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              _formatDuration(
                                                  continueInfo.progress),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                item.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: isFocused
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  height: 1.1,
                                ),
                              ),
                            ),
                            if (continueInfo != null) ...[
                              const SizedBox(height: 8),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: percent / 100,
                                    minHeight: 5,
                                    backgroundColor: Colors.white12,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.redAccent,
              size: 50,
            ),
            const SizedBox(height: 12),
            Text(
              errorMessage ?? 'Bir hata oluştu',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _load('all'),
              icon: const Icon(Icons.refresh),
              label: const Text('Tekrar Dene'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _goBack,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Geri'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return Row(
      children: [
        SizedBox(
          width: 330,
          child: CategorySidebar(
            autofocus: _focusArea == _SeriesFocusArea.sidebar,
            categories: filteredCategories
                .map(
                  (e) => SidebarCategoryItem(
                    id: e.id,
                    name: e.name,
                    count: e.count,
                  ),
                )
                .toList(),
            selectedCategoryId: selectedCategory?.id ?? '',
            onCategorySelected: (item) async {
              await _load(item.id);
              if (!mounted) return;

              if (_hasContinueSection) {
                _focusContinue(0);
              } else {
                _focusGrid(0);
              }
            },
            onSearchChanged: (value) {
              setState(() {
                _categorySearchQuery = value;
              });
            },
            onRequestMoveToContent: () {
              if (_hasContinueSection) {
                _focusContinue(0);
              } else {
                _focusGrid(0);
              }
            },
            onRequestBack: _goBack,
          ),
        ),
        Expanded(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value;
                            _gridFocusedIndex = 0;
                          });
                          _rebuildAllFocusNodes();
                        },
                        style: const TextStyle(
                          color: Colors.white,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Dizi ara',
                          hintStyle: const TextStyle(
                            color: Colors.white54,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Colors.white70,
                          ),
                          filled: true,
                          fillColor: const Color(0xFF111827),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Center(
                        child: Text(
                          selectedCategory?.name ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    InkWell(
                      onTap: _goBack,
                      borderRadius: BorderRadius.circular(20),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _contentScrollController,
                  child: SizedBox(
                    height: (_hasContinueSection ? _continueSectionHeight + 90 : 0) +
                        780,
                    child: Column(
                      children: [
                        _buildContinueWatchingSection(),
                        Expanded(
                          child: _buildSeriesGrid(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _load('all');
  }

  @override
  void dispose() {
    _searchController.dispose();
    _contentScrollController.dispose();
    _gridScrollController.dispose();
    _continueScrollController.dispose();

    for (final node in _gridItemFocusNodes) {
      node.dispose();
    }
    for (final node in _continueFocusNodes) {
      node.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _focusArea == _SeriesFocusArea.sidebar,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _goBack();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: isLoading
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : errorMessage != null
                  ? _buildErrorView()
                  : _buildContent(),
        ),
      ),
    );
  }
}

class SeriesContinueInfo {
  final int seasonNumber;
  final int episodeNumber;
  final Duration progress;
  final Duration duration;

  const SeriesContinueInfo({
    required this.seasonNumber,
    required this.episodeNumber,
    required this.progress,
    required this.duration,
  });
}