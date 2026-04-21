import '../../../../core/xtream/xtream_config.dart';
import '../../domain/live_tv_models.dart';
import '../datasources/xtream_live_tv_service.dart';

class LiveTvRepository {
  final XtreamLiveTvService service;

  LiveTvRepository({
    required this.service,
  });

  Future<List<TvCategory>> getCategories() async {
    final categoryModels = await service.fetchLiveCategories();
    final channelModels = await service.fetchLiveStreams();

    final countMap = <String, int>{};

    for (final item in channelModels) {
      countMap[item.categoryId] = (countMap[item.categoryId] ?? 0) + 1;
    }

    return [
      TvCategory(
        id: 'all',
        name: 'TÜMÜ',
        count: channelModels.length,
      ),
      ...categoryModels.map(
        (e) => e.toDomain(count: countMap[e.categoryId] ?? 0),
      ),
    ];
  }

  Future<List<TvChannel>> getChannels(String categoryId) async {
    final XtreamConfig config = service.config;
    final channelModels = await service.fetchLiveStreams();

    final filtered = categoryId == 'all'
        ? channelModels
        : channelModels.where((e) => e.categoryId == categoryId).toList();

    return filtered
        .map(
          (e) => e.toDomain(
            baseUrl: config.baseUrl,
            username: config.username,
            password: config.password,
          ),
        )
        .toList();
  }
}