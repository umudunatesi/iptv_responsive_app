import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/vod_models.dart';
import '../pages/vod_page.dart';
import 'vod_card.dart';

class VodGrid extends StatefulWidget {
  final List<VodItem> items;
  final Map<String, VodContinueInfo> continueMap;
  final ValueChanged<VodItem>? onItemTap;

  final bool autofocus;
  final int crossAxisCount;
  final VoidCallback? onRequestMoveToSidebar;
  final VoidCallback? onRequestMoveUp;
  final ValueChanged<int>? onFocusedIndexChanged;
  final int initialFocusedIndex;

  const VodGrid({
    super.key,
    required this.items,
    required this.continueMap,
    this.onItemTap,
    this.autofocus = false,
    this.crossAxisCount = 5,
    this.onRequestMoveToSidebar,
    this.onRequestMoveUp,
    this.onFocusedIndexChanged,
    this.initialFocusedIndex = 0,
  });

  @override
  State<VodGrid> createState() => _VodGridState();
}

class _VodGridState extends State<VodGrid> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _rootFocusNode = FocusNode(debugLabel: 'vod_grid_root');

  late List<FocusNode> _itemFocusNodes;
  int _focusedIndex = 0;

  static const double _itemHeight = 260;
  static const double _crossSpacing = 14;
  static const double _mainSpacing = 14;
  static const double _gridPadding = 16;

  @override
  void initState() {
    super.initState();
    _itemFocusNodes = _createNodes(widget.items.length);
    _focusedIndex = _safeIndex(widget.initialFocusedIndex);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.autofocus && widget.items.isNotEmpty) {
        _requestFocus(_focusedIndex);
      }
    });
  }

  @override
  void didUpdateWidget(covariant VodGrid oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.items.length != widget.items.length) {
      for (final node in _itemFocusNodes) {
        node.dispose();
      }
      _itemFocusNodes = _createNodes(widget.items.length);
      _focusedIndex = _safeIndex(_focusedIndex);
    }

    final safeExternalIndex = _safeIndex(widget.initialFocusedIndex);
    if (widget.autofocus &&
        widget.items.isNotEmpty &&
        safeExternalIndex != _focusedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _requestFocus(safeExternalIndex);
      });
    }
  }

  List<FocusNode> _createNodes(int count) {
    return List.generate(
      count,
      (index) => FocusNode(debugLabel: 'vod_grid_item_$index'),
    );
  }

  int _safeIndex(int index) {
    if (widget.items.isEmpty) return 0;
    if (index < 0) return 0;
    if (index >= widget.items.length) return widget.items.length - 1;
    return index;
  }

  void _requestFocus(int index) {
    if (widget.items.isEmpty) return;
    final safeIndex = _safeIndex(index);

    setState(() {
      _focusedIndex = safeIndex;
    });

    widget.onFocusedIndexChanged?.call(safeIndex);
    _ensureVisible(safeIndex);

    final node = _itemFocusNodes[safeIndex];
    if (!node.hasFocus) {
      node.requestFocus();
    }
  }

  void _ensureVisible(int index) {
    if (!_scrollController.hasClients) return;

    final row = index ~/ widget.crossAxisCount;
    final rowExtent = _itemHeight + _mainSpacing;
    final targetOffset = (_gridPadding + (row * rowExtent)) - 40;

    _scrollController.animateTo(
      targetOffset.clamp(
        0,
        _scrollController.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
    );
  }

  void _activateFocused() {
    if (widget.items.isEmpty) return;
    final item = widget.items[_focusedIndex];
    widget.onItemTap?.call(item);
  }

  void _moveLeft() {
    if (widget.items.isEmpty) return;

    final isFirstColumn = _focusedIndex % widget.crossAxisCount == 0;
    if (isFirstColumn) {
      widget.onRequestMoveToSidebar?.call();
      return;
    }

    _requestFocus(_focusedIndex - 1);
  }

  void _moveRight() {
    if (widget.items.isEmpty) return;

    final next = _focusedIndex + 1;
    final sameRow =
        (_focusedIndex ~/ widget.crossAxisCount) == (next ~/ widget.crossAxisCount);

    if (next < widget.items.length && sameRow) {
      _requestFocus(next);
    }
  }

  void _moveUp() {
    if (widget.items.isEmpty) return;

    final next = _focusedIndex - widget.crossAxisCount;
    if (next >= 0) {
      _requestFocus(next);
      return;
    }

    widget.onRequestMoveUp?.call();
  }

  void _moveDown() {
    if (widget.items.isEmpty) return;

    final next = _focusedIndex + widget.crossAxisCount;
    if (next < widget.items.length) {
      _requestFocus(next);
      return;
    }

    final rowStart =
        ((_focusedIndex ~/ widget.crossAxisCount) + 1) * widget.crossAxisCount;
    if (rowStart < widget.items.length) {
      _requestFocus(widget.items.length - 1);
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowLeft) {
      _moveLeft();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      _moveRight();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      _moveUp();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      _moveDown();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.gameButtonA ||
        key == LogicalKeyboardKey.space) {
      _activateFocused();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _rootFocusNode.dispose();
    _scrollController.dispose();
    for (final node in _itemFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  Widget _buildItem(BuildContext context, int index) {
    final item = widget.items[index];

    return Focus(
      focusNode: _itemFocusNodes[index],
      onKeyEvent: _handleKey,
      onFocusChange: (focused) {
        if (focused && _focusedIndex != index) {
          setState(() {
            _focusedIndex = index;
          });
          widget.onFocusedIndexChanged?.call(index);
          _ensureVisible(index);
        }
      },
      child: VodCard(
        item: item,
        continueInfo: widget.continueMap[item.id],
        isFocused: _focusedIndex == index,
        onTap: widget.onItemTap == null ? null : () => widget.onItemTap!(item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FocusScope(
      child: Focus(
        autofocus: widget.autofocus,
        focusNode: _rootFocusNode,
        onKeyEvent: _handleKey,
        child: widget.items.isEmpty
            ? const Center(
                child: Text(
                  'İçerik bulunamadı',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                  ),
                ),
              )
            : GridView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(_gridPadding),
                itemCount: widget.items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: widget.crossAxisCount,
                  crossAxisSpacing: _crossSpacing,
                  mainAxisSpacing: _mainSpacing,
                  childAspectRatio: 0.72,
                ),
                itemBuilder: _buildItem,
              ),
      ),
    );
  }
}