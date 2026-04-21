import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SidebarCategoryItem {
  final String id;
  final String name;
  final int count;

  const SidebarCategoryItem({
    required this.id,
    required this.name,
    required this.count,
  });
}

class CategorySidebar extends StatefulWidget {
  final List<SidebarCategoryItem> categories;
  final String selectedCategoryId;
  final ValueChanged<SidebarCategoryItem> onCategorySelected;
  final ValueChanged<String> onSearchChanged;

  final VoidCallback? onRequestMoveToContent;
  final VoidCallback? onRequestBack;
  final bool autofocus;

  const CategorySidebar({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.onCategorySelected,
    required this.onSearchChanged,
    this.onRequestMoveToContent,
    this.onRequestBack,
    this.autofocus = false,
  });

  @override
  State<CategorySidebar> createState() => _CategorySidebarState();
}

class _CategorySidebarState extends State<CategorySidebar> {
  final FocusNode _rootFocusNode =
      FocusNode(debugLabel: 'category_sidebar_root');
  final FocusNode _searchFocusNode =
      FocusNode(debugLabel: 'category_sidebar_search');
  final ScrollController _scrollController = ScrollController();

  late List<FocusNode> _itemFocusNodes;
  int _focusedIndex = 0;

  @override
  void initState() {
    super.initState();
    _itemFocusNodes = _createItemNodes(widget.categories.length);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncFocusWithSelection(requestFocus: widget.autofocus);
    });
  }

  @override
  void didUpdateWidget(covariant CategorySidebar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.categories.length != widget.categories.length) {
      for (final node in _itemFocusNodes) {
        node.dispose();
      }
      _itemFocusNodes = _createItemNodes(widget.categories.length);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncFocusWithSelection();
    });
  }

  List<FocusNode> _createItemNodes(int count) {
    return List.generate(
      count,
      (index) => FocusNode(debugLabel: 'category_item_$index'),
    );
  }

  void _syncFocusWithSelection({bool requestFocus = false}) {
    if (widget.categories.isEmpty) return;

    final selectedIndex = widget.categories.indexWhere(
      (e) => e.id == widget.selectedCategoryId,
    );

    final safeIndex = selectedIndex >= 0 ? selectedIndex : 0;

    if (_focusedIndex != safeIndex) {
      setState(() {
        _focusedIndex = safeIndex;
      });
    }

    _ensureVisible(safeIndex);

    if (requestFocus && _itemFocusNodes.isNotEmpty) {
      _itemFocusNodes[safeIndex].requestFocus();
    }
  }

  void _goBack() {
    if (widget.onRequestBack != null) {
      widget.onRequestBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _moveToIndex(int index, {bool requestFocus = true}) {
    if (widget.categories.isEmpty) return;
    if (index < 0 || index >= widget.categories.length) return;

    setState(() {
      _focusedIndex = index;
    });

    _ensureVisible(index);

    if (requestFocus) {
      _itemFocusNodes[index].requestFocus();
    }
  }

  void _ensureVisible(int index) {
    if (!_scrollController.hasClients) return;

    const itemExtent = 73.0;
    final targetOffset = (index * itemExtent) - 120.0;

    _scrollController.animateTo(
      targetOffset.clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  void _selectFocused() {
    if (widget.categories.isEmpty) return;
    final item = widget.categories[_focusedIndex];
    widget.onCategorySelected(item);
  }

  KeyEventResult _handleRootKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    if (_searchFocusNode.hasFocus) {
      if (key == LogicalKeyboardKey.arrowDown) {
        if (widget.categories.isNotEmpty) {
          _moveToIndex(_focusedIndex, requestFocus: true);
        }
        return KeyEventResult.handled;
      }

      if (key == LogicalKeyboardKey.arrowRight) {
        widget.onRequestMoveToContent?.call();
        return KeyEventResult.handled;
      }

      if (key == LogicalKeyboardKey.arrowLeft ||
          key == LogicalKeyboardKey.escape ||
          key == LogicalKeyboardKey.goBack ||
          key == LogicalKeyboardKey.browserBack) {
        _goBack();
        return KeyEventResult.handled;
      }

      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.browserBack) {
      _goBack();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      widget.onRequestMoveToContent?.call();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  KeyEventResult _handleItemKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowUp) {
      if (_focusedIndex == 0) {
        _searchFocusNode.requestFocus();
      } else {
        _moveToIndex(_focusedIndex - 1);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      if (_focusedIndex < widget.categories.length - 1) {
        _moveToIndex(_focusedIndex + 1);
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      widget.onRequestMoveToContent?.call();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.browserBack) {
      _goBack();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.gameButtonA ||
        key == LogicalKeyboardKey.space) {
      _selectFocused();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _rootFocusNode.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();

    for (final node in _itemFocusNodes) {
      node.dispose();
    }

    super.dispose();
  }

  Widget _buildBackButton() {
    return InkWell(
      onTap: _goBack,
      borderRadius: BorderRadius.circular(20),
      child: const Padding(
        padding: EdgeInsets.all(4),
        child: Icon(Icons.arrow_back, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _buildCloseButton() {
    return InkWell(
      onTap: _goBack,
      borderRadius: BorderRadius.circular(20),
      child: const Padding(
        padding: EdgeInsets.all(4),
        child: Icon(Icons.close, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _buildSearchBox() {
    return ListenableBuilder(
      listenable: _searchFocusNode,
      builder: (context, _) {
        final isFocused = _searchFocusNode.hasFocus;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isFocused ? Colors.white : Colors.transparent,
              width: 2,
            ),
          ),
          child: TextField(
            focusNode: _searchFocusNode,
            onChanged: widget.onSearchChanged,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Kategorilerde ara',
              hintStyle: const TextStyle(color: Colors.white54),
              prefixIcon: const Icon(Icons.search, color: Colors.white70),
              filled: true,
              fillColor: const Color(0xFF171717),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildItem(BuildContext context, int index) {
    final item = widget.categories[index];
    final selected = item.id == widget.selectedCategoryId;

    return Focus(
      focusNode: _itemFocusNodes[index],
      onFocusChange: (focused) {
        if (focused && _focusedIndex != index) {
          setState(() {
            _focusedIndex = index;
          });
          _ensureVisible(index);
        }
      },
      onKeyEvent: _handleItemKey,
      child: Builder(
        builder: (context) {
          final isFocused = Focus.of(context).hasFocus;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFF0B6A80)
                  : isFocused
                      ? const Color(0xFF1F2937)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isFocused ? Colors.white : Colors.transparent,
                width: 2,
              ),
            ),
            child: InkWell(
              onTap: () => widget.onCategorySelected(item),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: selected || isFocused
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${item.count}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: selected || isFocused
                            ? FontWeight.w700
                            : FontWeight.w500,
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
  }

  @override
  Widget build(BuildContext context) {
    return FocusScope(
      child: Focus(
        autofocus: widget.autofocus,
        focusNode: _rootFocusNode,
        onKeyEvent: _handleRootKey,
        child: Container(
          color: Colors.black,
          child: Column(
            children: [
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    _buildBackButton(),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Text(
                        'IPTV SMARTERS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _buildCloseButton(),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: _buildSearchBox(),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: widget.categories.isEmpty
                    ? const Center(
                        child: Text(
                          'Kategori bulunamadı',
                          style: TextStyle(color: Colors.white70),
                        ),
                      )
                    : ListView.separated(
                        controller: _scrollController,
                        itemCount: widget.categories.length,
                        separatorBuilder: (_, __) => Divider(
                          color: Colors.white.withOpacity(0.08),
                          height: 1,
                        ),
                        itemBuilder: _buildItem,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}