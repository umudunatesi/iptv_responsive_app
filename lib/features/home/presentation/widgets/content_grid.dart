import 'package:flutter/material.dart';
import '../../../../core/responsive/scale_manager.dart';
import 'media_card.dart';

class ContentGrid extends StatelessWidget {
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const ContentGrid({
    super.key,
    this.shrinkWrap = false,
    this.physics,
  });

  @override
  Widget build(BuildContext context) {
    final scale = ScaleManager.of(context);

    final items = List.generate(
      18,
      (index) => MediaItem(
        title: 'İçerik ${index + 1}',
        subtitle: '2025',
        rating: '${(5 + (index % 5))}.${index % 10}',
        imageUrl: '',
      ),
    );

    return GridView.builder(
      shrinkWrap: shrinkWrap,
      physics: physics,
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: scale.contentGridCount(context),
        crossAxisSpacing: scale.spacing,
        mainAxisSpacing: scale.spacing,
        childAspectRatio: scale.contentAspectRatio,
      ),
      itemBuilder: (context, index) {
        return MediaCard(item: items[index]);
      },
    );
  }
}