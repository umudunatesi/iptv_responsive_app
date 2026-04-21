import '../../domain/series_models.dart';
import '../datasources/xtream_series_service.dart';

class SeriesRepository {
  final XtreamSeriesService service;

  SeriesRepository({
    required this.service,
  });

  Future<List<SeriesCategory>> getCategories() async {
    final categoriesJson = await service.fetchSeriesCategories();
    final itemsJson = await service.fetchSeriesItems();

    final countMap = <String, int>{};
    for (final item in itemsJson) {
      final categoryId = (item['category_id'] ?? '').toString();
      countMap[categoryId] = (countMap[categoryId] ?? 0) + 1;
    }

    return [
      SeriesCategory(id: 'all', name: 'TÜMÜ', count: itemsJson.length),
      ...categoriesJson.map<SeriesCategory>((e) {
        final id = (e['category_id'] ?? '').toString();
        return SeriesCategory(
          id: id,
          name: (e['category_name'] ?? '').toString(),
          count: countMap[id] ?? 0,
        );
      }),
    ];
  }

  Future<List<SeriesItem>> getItems(String categoryId) async {
    final itemsJson = await service.fetchSeriesItems();

    final filtered = categoryId == 'all'
        ? itemsJson
        : itemsJson
            .where(
              (e) => (e['category_id'] ?? '').toString() == categoryId,
            )
            .toList();

    return filtered.map<SeriesItem>((e) {
      return SeriesItem(
        id: (e['series_id'] ?? '').toString(),
        categoryId: (e['category_id'] ?? '').toString(),
        name: (e['name'] ?? '').toString(),
        posterUrl: e['cover']?.toString(),
      );
    }).toList();
  }

  Future<Map<String, dynamic>> getSeriesDetail(String seriesId) async {
    return service.fetchSeriesInfo(seriesId);
  }
}