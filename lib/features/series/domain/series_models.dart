class SeriesCategory {
  final String id;
  final String name;
  final int count;

  const SeriesCategory({
    required this.id,
    required this.name,
    required this.count,
  });
}

class SeriesItem {
  final String id;
  final String categoryId;
  final String name;
  final String? posterUrl;

  const SeriesItem({
    required this.id,
    required this.categoryId,
    required this.name,
    this.posterUrl,
  });
}