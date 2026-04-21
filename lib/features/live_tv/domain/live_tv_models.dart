class TvCategory {
  final String id;
  final String name;
  final int count;

  const TvCategory({
    required this.id,
    required this.name,
    required this.count,
  });
}

class TvChannel {
  final String id;
  final String categoryId;
  final String name;
  final String quality;
  final String? logoUrl;
  final String? streamUrl;
  final String? epgChannelId;

  const TvChannel({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.quality,
    this.logoUrl,
    this.streamUrl,
    this.epgChannelId,
  });
}