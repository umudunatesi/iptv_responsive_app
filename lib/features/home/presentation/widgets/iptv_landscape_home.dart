import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/session/app_session.dart';
import '../../../dashboard/data/xtream_dashboard_repository.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../dashboard/presentation/pages/xtream_config_page.dart';
import '../../../live_tv/presentation/pages/live_tv_page.dart';
import '../../../series/presentation/pages/series_page.dart';
import '../../../vod/presentation/pages/vod_page.dart';

enum _HomeFocusTarget {
  profile,
  live,
  vod,
  series,
  epg,
  multi,
  records,
}

class IptvLandscapeHome extends StatefulWidget {
  const IptvLandscapeHome({super.key});

  @override
  State<IptvLandscapeHome> createState() => _IptvLandscapeHomeState();
}

class _IptvLandscapeHomeState extends State<IptvLandscapeHome> {
  late final DashboardController controller;
  late final FocusNode _keyboardFocusNode;
  late final Map<_HomeFocusTarget, FocusNode> _focusNodes;

  _HomeFocusTarget _focusedTarget = _HomeFocusTarget.live;

  @override
  void initState() {
    super.initState();

    controller = DashboardController(
      repository: XtreamDashboardRepository(),
    );

    _keyboardFocusNode = FocusNode(debugLabel: 'home_keyboard_listener');
    _focusNodes = {
      for (final target in _HomeFocusTarget.values)
        target: FocusNode(debugLabel: 'home_$target'),
    };

    AppSession.configNotifier.addListener(_onConfigChanged);
    controller.load();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _keyboardFocusNode.requestFocus();
      _requestFocus(_HomeFocusTarget.live);
    });
  }

  @override
  void dispose() {
    AppSession.configNotifier.removeListener(_onConfigChanged);
    _keyboardFocusNode.dispose();
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    controller.dispose();
    super.dispose();
  }

  void _onConfigChanged() {
    controller.load();
  }

  void _requestFocus(_HomeFocusTarget target) {
    setState(() {
      _focusedTarget = target;
    });

    final node = _focusNodes[target]!;
    if (!node.hasFocus) {
      node.requestFocus();
    }
  }

  void _onFocused(_HomeFocusTarget target) {
    if (_focusedTarget != target) {
      setState(() {
        _focusedTarget = target;
      });
    }
  }

  Future<void> _openConfigPage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const XtreamConfigPage(),
      ),
    );

    controller.load();

    if (!mounted) return;
    _keyboardFocusNode.requestFocus();
    _requestFocus(_HomeFocusTarget.profile);
  }

  Future<void> _openPage(Widget page, _HomeFocusTarget returnTarget) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );

    if (!mounted) return;
    _keyboardFocusNode.requestFocus();
    _requestFocus(returnTarget);
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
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

  void _moveLeft() {
    switch (_focusedTarget) {
      case _HomeFocusTarget.profile:
      case _HomeFocusTarget.live:
      case _HomeFocusTarget.epg:
        break;
      case _HomeFocusTarget.vod:
        _requestFocus(_HomeFocusTarget.live);
        break;
      case _HomeFocusTarget.series:
        _requestFocus(_HomeFocusTarget.vod);
        break;
      case _HomeFocusTarget.multi:
        _requestFocus(_HomeFocusTarget.epg);
        break;
      case _HomeFocusTarget.records:
        _requestFocus(_HomeFocusTarget.multi);
        break;
    }
  }

  void _moveRight() {
    switch (_focusedTarget) {
      case _HomeFocusTarget.profile:
        break;
      case _HomeFocusTarget.live:
        _requestFocus(_HomeFocusTarget.vod);
        break;
      case _HomeFocusTarget.vod:
        _requestFocus(_HomeFocusTarget.series);
        break;
      case _HomeFocusTarget.series:
        break;
      case _HomeFocusTarget.epg:
        _requestFocus(_HomeFocusTarget.multi);
        break;
      case _HomeFocusTarget.multi:
        _requestFocus(_HomeFocusTarget.records);
        break;
      case _HomeFocusTarget.records:
        break;
    }
  }

  void _moveUp() {
    switch (_focusedTarget) {
      case _HomeFocusTarget.profile:
        break;
      case _HomeFocusTarget.live:
      case _HomeFocusTarget.vod:
      case _HomeFocusTarget.series:
        _requestFocus(_HomeFocusTarget.profile);
        break;
      case _HomeFocusTarget.epg:
        _requestFocus(_HomeFocusTarget.vod);
        break;
      case _HomeFocusTarget.multi:
        _requestFocus(_HomeFocusTarget.vod);
        break;
      case _HomeFocusTarget.records:
        _requestFocus(_HomeFocusTarget.series);
        break;
    }
  }

  void _moveDown() {
    switch (_focusedTarget) {
      case _HomeFocusTarget.profile:
        _requestFocus(_HomeFocusTarget.live);
        break;
      case _HomeFocusTarget.live:
        _requestFocus(_HomeFocusTarget.epg);
        break;
      case _HomeFocusTarget.vod:
        _requestFocus(_HomeFocusTarget.multi);
        break;
      case _HomeFocusTarget.series:
        _requestFocus(_HomeFocusTarget.records);
        break;
      case _HomeFocusTarget.epg:
      case _HomeFocusTarget.multi:
      case _HomeFocusTarget.records:
        break;
    }
  }

  void _activateFocused() {
    switch (_focusedTarget) {
      case _HomeFocusTarget.profile:
        _openConfigPage();
        break;
      case _HomeFocusTarget.live:
        _openPage(const LiveTvPage(), _HomeFocusTarget.live);
        break;
      case _HomeFocusTarget.vod:
        _openPage(const VodPage(), _HomeFocusTarget.vod);
        break;
      case _HomeFocusTarget.series:
        _openPage(const SeriesPage(), _HomeFocusTarget.series);
        break;
      case _HomeFocusTarget.epg:
        _showNotReady('EPG ile canlı ekranı henüz bağlı değil.');
        break;
      case _HomeFocusTarget.multi:
        _showNotReady('Çoklu ekran henüz bağlı değil.');
        break;
      case _HomeFocusTarget.records:
        _showNotReady('Kaydedilenler ekranı henüz bağlı değil.');
        break;
    }
  }

  void _showNotReady(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final horizontal = size.width * 0.03;
    final vertical = size.height * 0.04;
    final gap = size.width * 0.014;
    final liveCount = controller.summary?.liveCount ?? 0;
    final vodCount = controller.summary?.vodCount ?? 0;
    final seriesCount = controller.summary?.seriesCount ?? 0;

    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return Container(
            width: double.infinity,
            height: double.infinity,
            color: const Color(0xFF020B2A),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontal,
                vertical: vertical,
              ),
              child: Column(
                children: [
                  _TopHeader(
                    gap: gap,
                    profileFocusNode: _focusNodes[_HomeFocusTarget.profile]!,
                    profileFocused:
                        _focusedTarget == _HomeFocusTarget.profile,
                    onProfileFocused: () => _onFocused(_HomeFocusTarget.profile),
                    onProfileTap: _openConfigPage,
                  ),
                  SizedBox(height: gap * 1.15),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 36,
                          child: _HomeFocusableCard(
                            focusNode: _focusNodes[_HomeFocusTarget.live]!,
                            isFocused: _focusedTarget == _HomeFocusTarget.live,
                            onFocused: () => _onFocused(_HomeFocusTarget.live),
                            onPressed: () =>
                                _openPage(const LiveTvPage(), _HomeFocusTarget.live),
                            child: _MainBigCard(
                              title: 'CANLI TV',
                              subtitle: controller.isLoading
                                  ? 'Yükleniyor...'
                                  : 'Toplam kanal: $liveCount',
                              icon: Icons.live_tv_outlined,
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFF36D3A7),
                                  Color(0xFF4057E2),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: gap),
                        Expanded(
                          flex: 64,
                          child: Column(
                            children: [
                              Expanded(
                                flex: 50,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _HomeFocusableCard(
                                        focusNode: _focusNodes[_HomeFocusTarget.vod]!,
                                        isFocused:
                                            _focusedTarget == _HomeFocusTarget.vod,
                                        onFocused: () =>
                                            _onFocused(_HomeFocusTarget.vod),
                                        onPressed: () => _openPage(
                                          const VodPage(),
                                          _HomeFocusTarget.vod,
                                        ),
                                        child: _MainSmallCard(
                                          title: 'SEÇ İZLE',
                                          subtitle: controller.isLoading
                                              ? 'Yükleniyor...'
                                              : 'Toplam içerik: $vodCount',
                                          icon: Icons.play_circle_outline,
                                          gradient: const LinearGradient(
                                            begin: Alignment.centerLeft,
                                            end: Alignment.centerRight,
                                            colors: [
                                              Color(0xFFE91E63),
                                              Color(0xFFF5A338),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: gap),
                                    Expanded(
                                      child: _HomeFocusableCard(
                                        focusNode:
                                            _focusNodes[_HomeFocusTarget.series]!,
                                        isFocused:
                                            _focusedTarget == _HomeFocusTarget.series,
                                        onFocused: () =>
                                            _onFocused(_HomeFocusTarget.series),
                                        onPressed: () => _openPage(
                                          const SeriesPage(),
                                          _HomeFocusTarget.series,
                                        ),
                                        child: _MainSmallCard(
                                          title: 'SERİLER',
                                          subtitle: controller.isLoading
                                              ? 'Yükleniyor...'
                                              : 'Toplam seri: $seriesCount',
                                          icon: Icons.movie_creation_outlined,
                                          gradient: const LinearGradient(
                                            begin: Alignment.centerLeft,
                                            end: Alignment.centerRight,
                                            colors: [
                                              Color(0xFFB03DD0),
                                              Color(0xFF5FA0E4),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: gap),
                              Expanded(
                                flex: 18,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _HomeFocusableCard(
                                        focusNode: _focusNodes[_HomeFocusTarget.epg]!,
                                        isFocused:
                                            _focusedTarget == _HomeFocusTarget.epg,
                                        onFocused: () =>
                                            _onFocused(_HomeFocusTarget.epg),
                                        onPressed: () => _showNotReady(
                                          'EPG ile canlı ekranı henüz bağlı değil.',
                                        ),
                                        child: const _MiniActionCard(
                                          title: 'EPG İLE CANLI',
                                          icon: Icons.menu_book_outlined,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _HomeFocusableCard(
                                        focusNode:
                                            _focusNodes[_HomeFocusTarget.multi]!,
                                        isFocused:
                                            _focusedTarget == _HomeFocusTarget.multi,
                                        onFocused: () =>
                                            _onFocused(_HomeFocusTarget.multi),
                                        onPressed: () =>
                                            _showNotReady('Çoklu ekran henüz bağlı değil.'),
                                        child: const _MiniActionCard(
                                          title: 'ÇOKLU EKRAN',
                                          icon: Icons.grid_view,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _HomeFocusableCard(
                                        focusNode:
                                            _focusNodes[_HomeFocusTarget.records]!,
                                        isFocused:
                                            _focusedTarget == _HomeFocusTarget.records,
                                        onFocused: () =>
                                            _onFocused(_HomeFocusTarget.records),
                                        onPressed: () => _showNotReady(
                                          'Kaydedilenler ekranı henüz bağlı değil.',
                                        ),
                                        child: const _MiniActionCard(
                                          title: 'KAYDEDİLENLER',
                                          icon: Icons.history,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: gap),
                              Expanded(
                                flex: 20,
                                child: _BottomInfoRow(
                                  hasConfig: AppSession.hasConfig,
                                  username: AppSession.config?.username ?? '-',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HomeFocusableCard extends StatelessWidget {
  final FocusNode focusNode;
  final bool isFocused;
  final VoidCallback onFocused;
  final VoidCallback onPressed;
  final Widget child;

  const _HomeFocusableCard({
    required this.focusNode,
    required this.isFocused,
    required this.onFocused,
    required this.onPressed,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: focusNode,
      onFocusChange: (focused) {
        if (focused) {
          onFocused();
        }
      },
      child: AnimatedScale(
        scale: isFocused ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 140),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isFocused ? Colors.white : Colors.transparent,
              width: isFocused ? 3 : 1,
            ),
            boxShadow: isFocused
                ? [
                    BoxShadow(
                      color: Colors.white.withOpacity(0.20),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ]
                : const [],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onPressed,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _TopHeader extends StatelessWidget {
  final double gap;
  final FocusNode profileFocusNode;
  final bool profileFocused;
  final VoidCallback onProfileFocused;
  final VoidCallback onProfileTap;

  const _TopHeader({
    required this.gap,
    required this.profileFocusNode,
    required this.profileFocused,
    required this.onProfileFocused,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isSmall = width < 900;

    return SizedBox(
      height: isSmall ? 50 : 60,
      child: Row(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: isSmall ? 34 : 40,
                height: isSmall ? 34 : 40,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF5A5BFF), width: 2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.tv,
                  color: Color(0xFF5A5BFF),
                  size: 20,
                ),
              ),
              SizedBox(width: gap * 0.55),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'IPTV ',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isSmall ? 20 : 24,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    TextSpan(
                      text: 'SMARTERS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isSmall ? 20 : 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(width: gap),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'IPTV Dashboard',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isSmall ? 14 : 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const _HeaderAction(icon: Icons.search, label: 'Ana Arama', boxed: false),
          SizedBox(width: gap * 0.9),
          const _HeaderAction(icon: Icons.radio_outlined),
          SizedBox(width: isSmall ? 6 : 10),
          const _HeaderAction(icon: Icons.notifications_none),
          SizedBox(width: isSmall ? 6 : 10),
          Focus(
            focusNode: profileFocusNode,
            onFocusChange: (focused) {
              if (focused) {
                onProfileFocused();
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: profileFocused ? Colors.white : Colors.transparent,
                  width: 2,
                ),
              ),
              child: InkWell(
                onTap: onProfileTap,
                borderRadius: BorderRadius.circular(20),
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: _HeaderAction(icon: Icons.person_outline),
                ),
              ),
            ),
          ),
          SizedBox(width: isSmall ? 6 : 10),
          const _HeaderAction(icon: Icons.videocam_outlined),
          SizedBox(width: isSmall ? 6 : 10),
          const _HeaderAction(icon: Icons.settings),
        ],
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  final IconData icon;
  final String? label;
  final bool boxed;

  const _HeaderAction({
    required this.icon,
    this.label,
    this.boxed = true,
  });

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 900;

    final iconWidget = Icon(
      icon,
      color: Colors.white,
      size: isSmall ? 20 : 25,
    );

    final content = label != null
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              iconWidget,
              const SizedBox(width: 8),
              Text(
                label!,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isSmall ? 14 : 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          )
        : iconWidget;

    if (!boxed) return content;

    return SizedBox(
      width: isSmall ? 34 : 40,
      height: isSmall ? 34 : 40,
      child: Center(child: content),
    );
  }
}

class _MainBigCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Gradient gradient;

  const _MainBigCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 900;

    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    color: Colors.white,
                    size: isSmall ? 64 : 92,
                  ),
                  SizedBox(height: isSmall ? 8 : 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isSmall ? 24 : 36,
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            height: isSmall ? 50 : 68,
            padding: EdgeInsets.symmetric(horizontal: isSmall ? 12 : 18),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.22),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isSmall ? 12 : 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                SizedBox(width: isSmall ? 8 : 12),
                Container(
                  width: isSmall ? 42 : 54,
                  height: isSmall ? 34 : 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.reply,
                    color: Colors.black,
                    size: isSmall ? 20 : 28,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MainSmallCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Gradient gradient;

  const _MainSmallCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final isSmall = MediaQuery.of(context).size.width < 900;

    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: EdgeInsets.all(isSmall ? 16 : 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: isSmall ? 40 : 54,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: isSmall ? 20 : 26,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.92),
                fontSize: isSmall ? 12 : 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniActionCard extends StatelessWidget {
  final String title;
  final IconData icon;

  const _MiniActionCard({
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomInfoRow extends StatelessWidget {
  final bool hasConfig;
  final String username;

  const _BottomInfoRow({
    required this.hasConfig,
    required this.username,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Colors.white70),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              hasConfig
                  ? 'Aktif kullanıcı: $username'
                  : 'Kullanıcı girişi yapılmadı',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}