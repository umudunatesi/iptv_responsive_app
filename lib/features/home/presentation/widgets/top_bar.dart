import 'package:flutter/material.dart';
import '../../../../core/responsive/scale_manager.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/responsive/responsive_helper.dart';

class TopBar extends StatelessWidget {
  const TopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final scale = ScaleManager.of(context);
    final isMobile = ResponsiveHelper.isMobile(context);

    return SizedBox(
      height: isMobile ? 40 : scale.topBarHeight,
      child: Row(
        children: [
          Text(
            'IPTV',
            style: TextStyle(
              fontSize: isMobile ? 12 : scale.titleSize,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          _buildIcon(context, Icons.search),
          SizedBox(width: isMobile ? 4 : scale.spacing),
          _buildIcon(context, Icons.notifications_none),
          SizedBox(width: isMobile ? 4 : scale.spacing),
          _buildIcon(context, Icons.person_outline),
        ],
      ),
    );
  }

  Widget _buildIcon(BuildContext context, IconData icon) {
    final isMobile = ResponsiveHelper.isMobile(context);

    return Container(
      width: isMobile ? 28 : 44,
      height: isMobile ? 28 : 44,
      decoration: BoxDecoration(
        color: AppColors.panelSoft,
        borderRadius: BorderRadius.circular(isMobile ? 8 : 12),
      ),
      child: Icon(
        icon,
        size: isMobile ? 15 : 20,
        color: Colors.white,
      ),
    );
  }
}