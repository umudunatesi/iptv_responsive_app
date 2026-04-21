import '../../../../core/xtream/xtream_config.dart';
import '../../domain/vod_models.dart';
import '../datasources/xtream_vod_service.dart';

class VodRepository {
  final XtreamVodService service;

  VodRepository({
    required this.service,
  });

  Future<List<VodCategory>> getCategories() async {
    final categoriesJson = await service.fetchVodCategories();
    final itemsJson = await service.fetchVodStreams();

    final countMap = <String, int>{};

    for (final item in itemsJson) {
      final categoryId = (item['category_id'] ?? '').toString();
      countMap[categoryId] = (countMap[categoryId] ?? 0) + 1;
    }

    return [
      VodCategory(
        id: 'all',
        name: 'TÜMÜ',
        count: itemsJson.length,
      ),
      ...categoriesJson.map<VodCategory>((e) {
        final id = (e['category_id'] ?? '').toString();
        return VodCategory(
          id: id,
          name: (e['category_name'] ?? '').toString(),
          count: countMap[id] ?? 0,
        );
      }),
    ];
  }

  Future<List<VodItem>> getItems(String categoryId) async {
    final XtreamConfig config = service.config;
    final itemsJson = await service.fetchVodStreams();

    final filtered = categoryId == 'all'
        ? itemsJson
        : itemsJson
            .where((e) => (e['category_id'] ?? '').toString() == categoryId)
            .toList();

    return filtered.map<VodItem>((e) {
      final streamId = (e['stream_id'] ?? '').toString();
      final ext = (e['container_extension'] ?? 'mp4').toString();
      final name = (e['name'] ?? '').toString();

      return VodItem(
        id: streamId,
        categoryId: (e['category_id'] ?? '').toString(),
        name: name,
        posterUrl: e['stream_icon']?.toString(),
        streamUrl:
            '${config.baseUrl}/movie/${config.username}/${config.password}/$streamId.$ext',
        quality: _extractQuality(name),
      );
    }).toList();
  }

  String _extractQuality(String raw) {
    final upper = raw.toUpperCase();
    if (upper.contains('4K')) return '[4K]';
    if (upper.contains('FHD')) return '[FHD]';
    if (upper.contains('HD')) return '[HD]';
    return '[VOD]';
  }
}