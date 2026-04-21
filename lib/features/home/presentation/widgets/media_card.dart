import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/responsive/scale_manager.dart';

class MediaItem {
  final String title;
  final String subtitle;
  final String rating;
  final String imageUrl;

  MediaItem({
    required this.title,
    required this.subtitle,
    required this.rating,
    required this.imageUrl,
  });
}

class MediaCard extends StatefulWidget {
  final MediaItem item;

  const MediaCard({
    super.key,
    required this.item,
  });

  @override
  State<MediaCard> createState() => _MediaCardState();
}

class _MediaCardState extends State<MediaCard> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final scale = ScaleManager.of(context);

    return FocusableActionDetector(
      onShowFocusHighlight: (value) {
        setState(() => _focused = value);
      },
      child: AnimatedScale(
        scale: _focused ? scale.focusScale : 1,
        duration: const Duration(milliseconds: 140),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            color: AppColors.panelSoft,
            borderRadius: BorderRadius.circular(scale.cardRadius),
            border: Border.all(
              color: _focused ? AppColors.primary : AppColors.border,
              width: _focused ? 2 : 1,
            ),
            boxShadow: _focused
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.30),
                      blurRadius: 18,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(scale.cardRadius),
                  ),
                  child: Container(
                    width: double.infinity,
                    color: Colors.grey.shade800,
                    child: Stack(
                      children: [
                        const Center(
                          child: Icon(
                            Icons.movie_creation_outlined,
                            size: 42,
                            color: Colors.white54,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              widget.item.rating,
                              style: TextStyle(
                                fontSize: scale.captionSize,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(scale.spacing * 0.7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: scale.bodySize,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.item.subtitle,
                      style: TextStyle(
                        fontSize: scale.captionSize,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}