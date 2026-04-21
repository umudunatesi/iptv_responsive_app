import 'package:flutter/material.dart';
import '../../../../core/responsive/scale_manager.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/responsive/responsive_helper.dart';

class HeroMenuSection extends StatelessWidget {
  const HeroMenuSection({super.key});

  @override
  Widget build(BuildContext context) {
    final scale = ScaleManager.of(context);
    final isMobile = ResponsiveHelper.isMobile(context);

    final cards = [
      (
        'TV',
        const LinearGradient(
          colors: [Color(0xFF3CD6A6), Color(0xFF3750D8)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        Icons.live_tv,
      ),
      (
        'VOD',
        const LinearGradient(
          colors: [Color(0xFFE91E63), Color(0xFFFFA726)],
        ),
        Icons.play_circle_outline,
      ),
      (
        'SERİ',
        const LinearGradient(
          colors: [Color(0xFFAB47BC), Color(0xFF64B5F6)],
        ),
        Icons.movie_filter_outlined,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final spacing = scale.spacing;

            if (isMobile) {
              final itemWidth = (constraints.maxWidth - (spacing * 2)) / 3;

              return Row(
                children: List.generate(cards.length, (index) {
                  final card = cards[index];

                  return Padding(
                    padding: EdgeInsets.only(
                      right: index == cards.length - 1 ? 0 : spacing,
                    ),
                    child: SizedBox(
                      width: itemWidth,
                      child: _HeroCard(
                        title: card.$1,
                        gradient: card.$2,
                        icon: card.$3,
                      ),
                    ),
                  );
                }),
              );
            }

            return Row(
              children: List.generate(cards.length, (index) {
                final card = cards[index];

                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: index == cards.length - 1 ? 0 : spacing,
                    ),
                    child: _HeroCard(
                      title: card.$1,
                      gradient: card.$2,
                      icon: card.$3,
                    ),
                  ),
                );
              }),
            );
          },
        ),
        SizedBox(height: scale.spacing),
        const _MiniActionsSection(),
      ],
    );
  }
}

class _MiniActionsSection extends StatelessWidget {
  const _MiniActionsSection();

  @override
  Widget build(BuildContext context) {
    final scale = ScaleManager.of(context);

    final items = const [
      ('EPG', Icons.menu_book_outlined),
      ('ÇOKLU', Icons.grid_view),
      ('KAYIT', Icons.history),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = scale.spacing;
        final itemWidth = (constraints.maxWidth - (spacing * 2)) / 3;

        return Row(
          children: List.generate(items.length, (index) {
            final item = items[index];

            return Padding(
              padding: EdgeInsets.only(
                right: index == items.length - 1 ? 0 : spacing,
              ),
              child: SizedBox(
                width: itemWidth,
                child: _MiniActionCard(
                  title: item.$1,
                  icon: item.$2,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _HeroCard extends StatelessWidget {
  final String title;
  final Gradient gradient;
  final IconData icon;

  const _HeroCard({
    required this.title,
    required this.gradient,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final scale = ScaleManager.of(context);
    final isMobile = ResponsiveHelper.isMobile(context);

    return Container(
      height: isMobile ? 82 : scale.heroCardHeight,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(scale.cardRadius),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 4 : 10,
          vertical: isMobile ? 6 : 10,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: isMobile ? 20 : scale.iconSize * 2.0,
              color: Colors.white,
            ),
            SizedBox(height: isMobile ? 4 : scale.spacing * 0.5),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isMobile ? 10 : scale.titleSize,
                fontWeight: FontWeight.w800,
                color: Colors.white,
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
    final isMobile = ResponsiveHelper.isMobile(context);

    return Container(
      height: isMobile ? 58 : 92,
      decoration: BoxDecoration(
        color: AppColors.success,
        borderRadius: BorderRadius.circular(isMobile ? 10 : 18),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: isMobile ? 14 : 22,
          ),
          const SizedBox(height: 2),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isMobile ? 9 : 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}