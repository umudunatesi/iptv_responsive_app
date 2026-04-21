import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/responsive/scale_manager.dart';

class SideMenu extends StatelessWidget {
  const SideMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final scale = ScaleManager.of(context);

    final items = [
      ('TÜMÜ', 15008, true),
      ('FAVORİLER', 0, false),
      ('CHANNELS HISTORY', 10, false),
      ('TR BEIN SPORTS', 26, false),
      ('TR ULUSAL', 43, false),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(scale.cardRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(scale.spacing),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Kategorilerde ara',
                filled: true,
                fillColor: AppColors.panelSoft,
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => Divider(
                color: AppColors.border,
                height: 1,
              ),
              itemBuilder: (context, index) {
                final item = items[index];
                final selected = item.$3;

                return Container(
                  color: selected ? AppColors.primary.withValues(alpha: 0.25) : null,
                  child: ListTile(
                    title: Text(
                      item.$1,
                      style: TextStyle(
                        fontSize: scale.bodySize,
                        color: Colors.white,
                        fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                    trailing: Text(
                      '${item.$2}',
                      style: TextStyle(
                        fontSize: scale.bodySize,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}