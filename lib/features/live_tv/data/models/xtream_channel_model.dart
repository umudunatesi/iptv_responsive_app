import '../../domain/live_tv_models.dart';

class XtreamChannelModel {
  final String streamId;
  final String name;
  final String? streamIcon;
  final String categoryId;
  final String? epgChannelId;
  final String? containerExtension;

  const XtreamChannelModel({
    required this.streamId,
    required this.name,
    required this.categoryId,
    this.streamIcon,
    this.epgChannelId,
    this.containerExtension,
  });

  factory XtreamChannelModel.fromJson(Map<String, dynamic> json) {
    return XtreamChannelModel(
      streamId: (json['stream_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      streamIcon: json['stream_icon']?.toString(),
      categoryId: (json['category_id'] ?? '').toString(),
      epgChannelId: json['epg_channel_id']?.toString(),
      containerExtension: json['container_extension']?.toString(),
    );
  }

  TvChannel toDomain({
  required String baseUrl,
  required String username,
  required String password,
}) {
  final normalizedBaseUrl = baseUrl.endsWith('/')
      ? baseUrl.substring(0, baseUrl.length - 1)
      : baseUrl;

  final ext = (containerExtension != null && containerExtension!.trim().isNotEmpty)
      ? containerExtension!.trim()
      : 'ts';

  return TvChannel(
    id: streamId,
    categoryId: categoryId,
    name: name,
    quality: _extractQuality(name),
    logoUrl: streamIcon,
    epgChannelId: epgChannelId,
    streamUrl: '$normalizedBaseUrl/live/$username/$password/$streamId.$ext',
  );
}

  static String _extractQuality(String rawName) {
    final upper = rawName.toUpperCase();

    if (upper.contains('4K')) return '[4K]';
    if (upper.contains('FHD')) return '[FHD]';
    if (upper.contains('VIP')) return '[VIP]';
    if (upper.contains('HD')) return '[HD]';
    if (upper.contains('SD')) return '[SD]';
    if (upper.contains('MOBILE')) return '[Mobile]';

    return '[LIVE]';
  }
}