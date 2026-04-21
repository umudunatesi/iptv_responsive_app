class VodCategory {
  final String id;
  final String name;
  final int count;

  const VodCategory({
    required this.id,
    required this.name,
    required this.count,
  });
}

class VodItem {
  final String id;
  final String categoryId;
  final String name;
  final String? posterUrl;
  final String? streamUrl;
  final String quality;

  /// Opsiyonel alanlar
  final String? plot;
  final Duration? lastPosition;
  final Duration? duration;

  const VodItem({
    required this.id,
    required this.categoryId,
    required this.name,
    this.posterUrl,
    this.streamUrl,
    required this.quality,
    this.plot,
    this.lastPosition,
    this.duration,
  });

  VodItem copyWith({
    String? id,
    String? categoryId,
    String? name,
    String? posterUrl,
    String? streamUrl,
    String? quality,
    String? plot,
    Duration? lastPosition,
    Duration? duration,
  }) {
    return VodItem(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      posterUrl: posterUrl ?? this.posterUrl,
      streamUrl: streamUrl ?? this.streamUrl,
      quality: quality ?? this.quality,
      plot: plot ?? this.plot,
      lastPosition: lastPosition ?? this.lastPosition,
      duration: duration ?? this.duration,
    );
  }
}