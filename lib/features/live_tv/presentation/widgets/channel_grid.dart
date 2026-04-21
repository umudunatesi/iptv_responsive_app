// lib/features/live_tv/presentation/widgets/channel_grid.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/live_tv_models.dart';
import '../pages/channel_player_page.dart';
import 'channel_card.dart';

class ChannelGrid extends StatefulWidget {
  final List<TvChannel> channels;
  final bool autofocus;
  final int initialFocusedIndex;
  final int crossAxisCount;
  final VoidCallback? onRequestMoveToSidebar;
  final VoidCallback? onRequestMoveUp;
  final ValueChanged<int>? onFocusedIndexChanged;

  const ChannelGrid({
    super.key,
    required this.channels,
    this.autofocus = false,
    this.initialFocusedIndex = 0,
    this.crossAxisCount = 5,
    this.onRequestMoveToSidebar,
    this.onRequestMoveUp,
    this.onFocusedIndexChanged,
  });

  @override
  State<ChannelGrid> createState() => _ChannelGridState();
}

class _ChannelGridState extends State<ChannelGrid> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _rootFocusNode = FocusNode(debugLabel: 'channel_grid_root');

  late List<FocusNode> _itemFocusNodes;
  int _focusedIndex = 0;

  static const double _gridPadding = 16;
  static const double _mainSpacing = 14;
  static const double _itemHeight = 250;

  @override
  void initState() {
    super.initState();
    _itemFocusNodes = _createNodes(widget.channels.length);
    _focusedIndex = _safeIndex(widget.initialFocusedIndex);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.autofocus && widget.channels.isNotEmpty) {
        _requestFocus(_focusedIndex);
      }
    });
  }

  @override
  void didUpdateWidget(covariant ChannelGrid oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.channels.length != widget.channels.length) {
      for (final node in _itemFocusNodes) {
        node.dispose();
      }
      _itemFocusNodes = _createNodes(widget.channels.length);
      _focusedIndex = _safeIndex(_focusedIndex);
    }

    final safeExternalIndex = _safeIndex(widget.initialFocusedIndex);
    if (widget.autofocus &&
        widget.channels.isNotEmpty &&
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
      (index) => FocusNode(debugLabel: 'channel_grid_item_$index'),
    );
  }

  int _safeIndex(int index) {
    if (widget.channels.isEmpty) return 0;
    if (index < 0) return 0;
    if (index >= widget.channels.length) return widget.channels.length - 1;
    return index;
  }

  void _requestFocus(int index) {
    if (widget.channels.isEmpty) return;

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
        0.0,
        _scrollController.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
    );
  }

  void _openFocusedChannel() {
    if (widget.channels.isEmpty) return;

    final item = widget.channels[_focusedIndex];
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChannelPlayerPage(channel: item),
      ),
    );
  }

  void _moveLeft() {
    if (widget.channels.isEmpty) return;

    final isFirstColumn = _focusedIndex % widget.crossAxisCount == 0;
    if (isFirstColumn) {
      widget.onRequestMoveToSidebar?.call();
      return;
    }

    _requestFocus(_focusedIndex - 1);
  }

  void _moveRight() {
    if (widget.channels.isEmpty) return;

    final next = _focusedIndex + 1;
    final sameRow =
        (_focusedIndex ~/ widget.crossAxisCount) == (next ~/ widget.crossAxisCount);

    if (next < widget.channels.length && sameRow) {
      _requestFocus(next);
    }
  }

  void _moveUp() {
    if (widget.channels.isEmpty) return;

    final next = _focusedIndex - widget.crossAxisCount;
    if (next >= 0) {
      _requestFocus(next);
      return;
    }

    widget.onRequestMoveUp?.call();
  }

  void _moveDown() {
    if (widget.channels.isEmpty) return;

    final next = _focusedIndex + widget.crossAxisCount;
    if (next < widget.channels.length) {
      _requestFocus(next);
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
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.gameButtonA) {
      _openFocusedChannel();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.browserBack) {
      widget.onRequestMoveToSidebar?.call();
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

  @override
  Widget build(BuildContext context) {
    if (widget.channels.isEmpty) {
      return const Center(
        child: Text(
          'Kanal bulunamadı',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 16,
          ),
        ),
      );
    }

    return FocusScope(
      child: Focus(
        autofocus: widget.autofocus,
        focusNode: _rootFocusNode,
        onKeyEvent: _handleKey,
        child: GridView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(_gridPadding),
          itemCount: widget.channels.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: widget.crossAxisCount,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 0.78,
          ),
          itemBuilder: (context, index) {
            final item = widget.channels[index];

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
              child: Builder(
                builder: (context) {
                  final isFocused = Focus.of(context).hasFocus;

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
                          color: isFocused ? Colors.white : Colors.transparent,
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
                      child: ChannelCard(
                        channel: item,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ChannelPlayerPage(channel: item),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}