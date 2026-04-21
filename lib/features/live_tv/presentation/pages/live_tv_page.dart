// lib/features/live_tv/presentation/pages/live_tv_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/session/app_session.dart';
import '../../../../core/xtream/xtream_config.dart';
import '../../data/datasources/xtream_live_tv_service.dart';
import '../../data/repositories/live_tv_repository.dart';
import '../../domain/live_tv_models.dart';
import '../widgets/category_sidebar.dart';
import '../widgets/channel_grid.dart';

enum _LiveTvFocusArea {
  sidebar,
  topBar,
  content,
}

enum _TopBarItem {
  back,
  search,
  close,
}

class LiveTvPage extends StatefulWidget {
  const LiveTvPage({super.key});

  @override
  State<LiveTvPage> createState() => _LiveTvPageState();
}

class _LiveTvPageState extends State<LiveTvPage> {
  bool isLoading = true;
  String? errorMessage;

  List<TvCategory> categories = [];
  List<TvChannel> channels = [];
  TvCategory? selectedCategory;

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _topBarFocusNode = FocusNode(debugLabel: 'live_tv_topbar');
  final FocusNode _searchFieldFocusNode =
      FocusNode(debugLabel: 'live_tv_search_field');

  String _searchQuery = '';
  String _categorySearchQuery = '';

  _LiveTvFocusArea _focusArea = _LiveTvFocusArea.sidebar;
  _TopBarItem _topBarItem = _TopBarItem.search;
  int _channelGridFocusedIndex = 0;

  List<TvCategory> get filteredCategories {
    if (_categorySearchQuery.trim().isEmpty) return categories;

    return categories.where((e) {
      return e.name.toLowerCase().contains(_categorySearchQuery.toLowerCase());
    }).toList();
  }

  List<TvChannel> get filteredChannels {
    if (_searchQuery.trim().isEmpty) return channels;

    return channels.where((e) {
      return e.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  Future<void> _load(String categoryId) async {
    final XtreamConfig? config = AppSession.config;

    if (config == null) {
      setState(() {
        errorMessage = 'Önce kullanıcı ikonundan Xtream giriş bilgilerini girin.';
        isLoading = false;
      });
      return;
    }

    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final repository = LiveTvRepository(
        service: XtreamLiveTvService(config: config),
      );

      final loadedCategories = await repository.getCategories();
      final currentCategoryId =
          categoryId.isEmpty ? loadedCategories.first.id : categoryId;
      final loadedChannels = await repository.getChannels(currentCategoryId);

      if (!mounted) return;
      setState(() {
        categories = loadedCategories;
        selectedCategory = loadedCategories.firstWhere(
          (e) => e.id == currentCategoryId,
          orElse: () => loadedCategories.first,
        );
        channels = loadedChannels;
        isLoading = false;
        _channelGridFocusedIndex = 0;
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  void _goBack() {
    if (_focusArea == _LiveTvFocusArea.content) {
      _focusSidebar();
      return;
    }

    if (_focusArea == _LiveTvFocusArea.topBar) {
      _focusSidebar();
      return;
    }

    Navigator.of(context).maybePop();
  }

  void _focusSidebar() {
    if (!mounted) return;
    setState(() {
      _focusArea = _LiveTvFocusArea.sidebar;
    });
  }

  void _focusTopBar({_TopBarItem item = _TopBarItem.search}) {
    if (!mounted) return;

    setState(() {
      _focusArea = _LiveTvFocusArea.topBar;
      _topBarItem = item;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _topBarFocusNode.requestFocus();
      if (_topBarItem == _TopBarItem.search) {
        _searchFieldFocusNode.requestFocus();
      }
    });
  }

  void _focusContent() {
    if (filteredChannels.isEmpty) return;

    setState(() {
      _focusArea = _LiveTvFocusArea.content;
      _channelGridFocusedIndex = _channelGridFocusedIndex.clamp(
        0,
        filteredChannels.length - 1,
      );
    });
  }

  KeyEventResult _handleTopBarKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowLeft) {
      switch (_topBarItem) {
        case _TopBarItem.back:
          _focusSidebar();
          break;
        case _TopBarItem.search:
          setState(() {
            _topBarItem = _TopBarItem.back;
          });
          break;
        case _TopBarItem.close:
          setState(() {
            _topBarItem = _TopBarItem.search;
          });
          _searchFieldFocusNode.requestFocus();
          break;
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      switch (_topBarItem) {
        case _TopBarItem.back:
          setState(() {
            _topBarItem = _TopBarItem.search;
          });
          _searchFieldFocusNode.requestFocus();
          break;
        case _TopBarItem.search:
          setState(() {
            _topBarItem = _TopBarItem.close;
          });
          break;
        case _TopBarItem.close:
          break;
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      _focusContent();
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
      switch (_topBarItem) {
        case _TopBarItem.back:
          _goBack();
          break;
        case _TopBarItem.search:
          _searchFieldFocusNode.requestFocus();
          break;
        case _TopBarItem.close:
          _goBack();
          break;
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  void initState() {
    super.initState();
    _load('all');
  }

  @override
  void dispose() {
    _searchController.dispose();
    _topBarFocusNode.dispose();
    _searchFieldFocusNode.dispose();
    super.dispose();
  }

  Widget _buildTopButton({
    required IconData icon,
    required bool focused,
    required VoidCallback onTap,
    double size = 28,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: focused ? Colors.white : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            color: Colors.white,
            size: size,
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final backFocused =
        _focusArea == _LiveTvFocusArea.topBar && _topBarItem == _TopBarItem.back;
    final searchFocused =
        _focusArea == _LiveTvFocusArea.topBar && _topBarItem == _TopBarItem.search;
    final closeFocused =
        _focusArea == _LiveTvFocusArea.topBar && _topBarItem == _TopBarItem.close;

    return Focus(
      focusNode: _topBarFocusNode,
      onKeyEvent: _handleTopBarKey,
      child: Row(
        children: [
          _buildTopButton(
            icon: Icons.arrow_back,
            focused: backFocused,
            onTap: _goBack,
          ),
          const SizedBox(width: 10),
          AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 280,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: searchFocused ? Colors.white : Colors.transparent,
                width: 2,
              ),
            ),
            child: TextField(
              focusNode: _searchFieldFocusNode,
              controller: _searchController,
              onTap: () {
                setState(() {
                  _focusArea = _LiveTvFocusArea.topBar;
                  _topBarItem = _TopBarItem.search;
                });
              },
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                  _channelGridFocusedIndex = 0;
                });
              },
              style: const TextStyle(
                color: Colors.white,
              ),
              decoration: InputDecoration(
                hintText: 'Kanal ara',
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
          _buildTopButton(
            icon: Icons.close,
            focused: closeFocused,
            onTap: _goBack,
            size: 30,
          ),
        ],
      ),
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
              errorMessage!,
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
            autofocus: _focusArea == _LiveTvFocusArea.sidebar,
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
              });
            },
            onRequestMoveToContent: _focusContent,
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
                  child: _buildTopBar(),
                ),
                Expanded(
                  child: ChannelGrid(
                    channels: filteredChannels,
                    autofocus: _focusArea == _LiveTvFocusArea.content,
                    initialFocusedIndex: _channelGridFocusedIndex,
                    onFocusedIndexChanged: (index) {
                      _channelGridFocusedIndex = index;
                      _focusArea = _LiveTvFocusArea.content;
                    },
                    onRequestMoveToSidebar: _focusSidebar,
                    onRequestMoveUp: () {
                      _focusTopBar(item: _TopBarItem.search);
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
      canPop: _focusArea == _LiveTvFocusArea.sidebar,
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