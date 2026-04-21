import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/session/app_session.dart';
import '../../../../core/xtream/xtream_config.dart';
import '../../../live_tv/presentation/widgets/category_sidebar.dart';
import '../../data/datasources/xtream_vod_service.dart';
import '../../data/repositories/vod_repository.dart';
import '../../domain/vod_models.dart';
import '../widgets/vod_grid.dart';
import 'vod_player_page.dart';

enum _VodFocusArea {
  sidebar,
  continueRow,
  grid,
}

class VodPage extends StatefulWidget {
  const VodPage({super.key});

  @override
  State<VodPage> createState() => _VodPageState();
}

class _VodPageState extends State<VodPage> {
  bool isLoading = true;
  String? errorMessage;

  List<VodCategory> categories = [];
  List<VodItem> items = [];
  VodCategory? selectedCategory;

  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _categorySearchQuery = '';

  Map<String, VodContinueInfo> _continueMap = {};

  _VodFocusArea _focusArea = _VodFocusArea.sidebar;
  int _gridFocusedIndex = 0;
  int _continueFocusedIndex = 0;

  List<FocusNode> _continueFocusNodes = [];

  List<VodCategory> get filteredCategories {
    if (_categorySearchQuery.trim().isEmpty) return categories;

    return categories.where((e) {
      return e.name.toLowerCase().contains(_categorySearchQuery.toLowerCase());
    }).toList();
  }

  List<VodItem> get filteredItems {
    if (_searchQuery.trim().isEmpty) return items;

    return items.where((e) {
      return e.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  List<VodItem> get continueWatchingItems {
    final continued = items.where((item) => _continueMap.containsKey(item.id)).toList();
    continued.sort((a, b) {
      final aInfo = _continueMap[a.id]!;
      final bInfo = _continueMap[b.id]!;
      return bInfo.progress.inMilliseconds.compareTo(aInfo.progress.inMilliseconds);
    });
    return continued;
  }

  @override
  void initState() {
    super.initState();
    _load('all');
  }

  @override
  void dispose() {
    _searchController.dispose();
    for (final node in _continueFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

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

      final repository = VodRepository(
        service: XtreamVodService(config: config),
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
      _rebuildContinueFocusNodes();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _loadContinueProgressForItems(List<VodItem> loadedItems) async {
    final prefs = await SharedPreferences.getInstance();
    final map = <String, VodContinueInfo>{};

    for (final item in loadedItems) {
      final progressMs = prefs.getInt('vod_progress_${item.id}') ?? 0;
      final durationMs = prefs.getInt('vod_duration_${item.id}') ?? 0;

      if (progressMs > 0 && durationMs > 0 && progressMs < durationMs) {
        map[item.id] = VodContinueInfo(
          progress: Duration(milliseconds: progressMs),
          duration: Duration(milliseconds: durationMs),
        );
      }
    }

    if (!mounted) return;
    setState(() {
      _continueMap = map;
    });
    _rebuildContinueFocusNodes();
  }

  Future<void> _openPlayer(VodItem item) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VodPlayerPage(item: item),
      ),
    );

    await _loadContinueProgressForItems(items);

    if (!mounted) return;
    if (continueWatchingItems.isNotEmpty) {
      _focusContinue(_continueFocusedIndex.clamp(0, continueWatchingItems.length - 1));
    } else {
      _focusGrid();
    }
  }

  void _rebuildContinueFocusNodes() {
    for (final node in _continueFocusNodes) {
      node.dispose();
    }

    _continueFocusNodes = List.generate(
      continueWatchingItems.length,
      (index) => FocusNode(debugLabel: 'vod_continue_$index'),
    );

    if (_continueFocusNodes.isEmpty) {
      _continueFocusedIndex = 0;
    } else if (_continueFocusedIndex >= _continueFocusNodes.length) {
      _continueFocusedIndex = _continueFocusNodes.length - 1;
    }
  }

  void _focusSidebar() {
    if (!mounted) return;
    setState(() {
      _focusArea = _VodFocusArea.sidebar;
    });
  }

  void _focusContinue([int index = 0]) {
    if (continueWatchingItems.isEmpty) {
      _focusGrid();
      return;
    }

    final safeIndex = index.clamp(0, continueWatchingItems.length - 1);

    setState(() {
      _focusArea = _VodFocusArea.continueRow;
      _continueFocusedIndex = safeIndex;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _continueFocusNodes.isEmpty) return;
      _continueFocusNodes[safeIndex].requestFocus();
    });
  }

  void _focusGrid() {
    if (!mounted) return;
    if (filteredItems.isEmpty) return;

    setState(() {
      _focusArea = _VodFocusArea.grid;
      _gridFocusedIndex = _gridFocusedIndex.clamp(
        0,
        filteredItems.length - 1,
      );
    });
  }

  void _goBack() {
    switch (_focusArea) {
      case _VodFocusArea.grid:
      case _VodFocusArea.continueRow:
        _focusSidebar();
        return;
      case _VodFocusArea.sidebar:
        Navigator.of(context).maybePop();
        return;
    }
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

  KeyEventResult _handleContinueKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    final continued = continueWatchingItems;

    if (continued.isEmpty) {
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.arrowLeft) {
      if (_continueFocusedIndex == 0) {
        _focusSidebar();
      } else {
        _focusContinue(_continueFocusedIndex - 1);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      if (_continueFocusedIndex < continued.length - 1) {
        _focusContinue(_continueFocusedIndex + 1);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      _focusGrid();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.browserBack) {
      _goBack();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.gameButtonA) {
      _openPlayer(continued[_continueFocusedIndex]);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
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
          height: 205,
          child: ListView.separated(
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
                onKeyEvent: _handleContinueKey,
                onFocusChange: (focused) {
                  if (focused) {
                    setState(() {
                      _focusArea = _VodFocusArea.continueRow;
                      _continueFocusedIndex = index;
                    });
                  }
                },
                child: Builder(
                  builder: (context) {
                    final isFocused = Focus.of(context).hasFocus;

                    return AnimatedScale(
                      scale: isFocused ? 1.03 : 1.0,
                      duration: const Duration(milliseconds: 140),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: 300,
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
                                    color: Colors.white.withOpacity(0.16),
                                    blurRadius: 22,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : const [],
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _openPlayer(item),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(14),
                                ),
                                child: SizedBox(
                                  width: 120,
                                  height: double.infinity,
                                  child: item.posterUrl != null && item.posterUrl!.isNotEmpty
                                      ? Image.network(
                                          item.posterUrl!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Container(
                                            color: Colors.black26,
                                            child: const Icon(
                                              Icons.play_circle_outline,
                                              color: Colors.white,
                                              size: 40,
                                            ),
                                          ),
                                        )
                                      : Container(
                                          color: Colors.black26,
                                          child: const Icon(
                                            Icons.play_circle_outline,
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
              errorMessage ?? 'Bilinmeyen hata',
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
            autofocus: _focusArea == _VodFocusArea.sidebar,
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
            onCategorySelected: (category) async {
              await _load(category.id);
              if (!mounted) return;
              _focusSidebar();
            },
            onSearchChanged: (value) {
              setState(() {
                _categorySearchQuery = value;
                _gridFocusedIndex = 0;
                _continueFocusedIndex = 0;
              });
              _rebuildContinueFocusNodes();
            },
            onRequestMoveToContent: () {
              if (continueWatchingItems.isNotEmpty) {
                _focusContinue();
              } else {
                _focusGrid();
              }
            },
            onRequestBack: _goBack,
          ),
        ),
        Expanded(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF090F19),
                  Color(0xFF253650),
                  Color(0xFF090F19),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: _goBack,
                        borderRadius: BorderRadius.circular(20),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 280,
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value;
                              _gridFocusedIndex = 0;
                            });
                          },
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Film ara',
                            hintStyle: const TextStyle(color: Colors.white54),
                            prefixIcon:
                                const Icon(Icons.search, color: Colors.white70),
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
                        onTap: () => Navigator.of(context).maybePop(),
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
                _buildContinueWatchingSection(),
                Expanded(
                  child: VodGrid(
                    autofocus: _focusArea == _VodFocusArea.grid,
                    initialFocusedIndex: _gridFocusedIndex,
                    items: filteredItems,
                    continueMap: _continueMap,
                    onItemTap: _openPlayer,
                    onFocusedIndexChanged: (index) {
                      _gridFocusedIndex = index;
                    },
                    onRequestMoveToSidebar: _focusSidebar,
                    onRequestMoveUp: () {
                      if (continueWatchingItems.isNotEmpty) {
                        _focusContinue(
                          _continueFocusedIndex.clamp(
                            0,
                            continueWatchingItems.length - 1,
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _focusArea == _VodFocusArea.sidebar,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _goBack();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : errorMessage != null
                  ? _buildErrorView()
                  : _buildContent(),
        ),
      ),
    );
  }
}

class VodContinueInfo {
  final Duration progress;
  final Duration duration;

  const VodContinueInfo({
    required this.progress,
    required this.duration,
  });
}