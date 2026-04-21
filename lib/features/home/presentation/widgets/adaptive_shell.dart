import 'package:flutter/material.dart';
import '../../../../core/responsive/scale_manager.dart';
import '../../../../core/responsive/responsive_helper.dart';
import 'top_bar.dart';
import 'side_menu.dart';
import 'hero_menu_section.dart';
import 'content_grid.dart';

class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({super.key});

  @override
  Widget build(BuildContext context) {
    final scale = ScaleManager.of(context);
    final isMobile = ResponsiveHelper.isMobile(context);

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: scale.horizontalPadding,
        vertical: scale.verticalPadding,
      ),
      child: Column(
        children: [
          const TopBar(),
          SizedBox(height: scale.spacing),
          Expanded(
            child: isMobile ? const _MobileLayout() : const _WideLayout(),
          ),
        ],
      ),
    );
  }
}

class _MobileLayout extends StatelessWidget {
  const _MobileLayout();

  @override
  Widget build(BuildContext context) {
    final scale = ScaleManager.of(context);

    return SingleChildScrollView(
      child: Column(
        children: [
          const HeroMenuSection(),
          SizedBox(height: scale.spacing),
          const ContentGrid(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
          ),
        ],
      ),
    );
  }
}

class _WideLayout extends StatelessWidget {
  const _WideLayout();

  @override
  Widget build(BuildContext context) {
    final scale = ScaleManager.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: scale.sidebarWidth,
          child: const SideMenu(),
        ),
        SizedBox(width: scale.spacing),
        Expanded(
          child: Column(
            children: [
              const HeroMenuSection(),
              SizedBox(height: scale.spacing),
              const Expanded(
                child: ContentGrid(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}