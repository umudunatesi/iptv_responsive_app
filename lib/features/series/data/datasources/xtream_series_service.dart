import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/xtream/xtream_config.dart';

class XtreamSeriesService {
  final XtreamConfig config;
  final http.Client client;

  XtreamSeriesService({
    required this.config,
    http.Client? client,
  }) : client = client ?? http.Client();

  Uri _buildUri(String action, [Map<String, String>? extraParams]) {
    return Uri.parse('${config.baseUrl}/player_api.php').replace(
      queryParameters: {
        'username': config.username,
        'password': config.password,
        'action': action,
        ...?extraParams,
      },
    );
  }

  Future<List<dynamic>> fetchSeriesCategories() async {
    final response = await client.get(_buildUri('get_series_categories'));

    if (response.statusCode != 200) {
      throw Exception('Series kategorileri alınamadı');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw Exception('Geçersiz series kategori cevabı');
    }

    return decoded;
  }

  Future<List<dynamic>> fetchSeriesItems() async {
    final response = await client.get(_buildUri('get_series'));

    if (response.statusCode != 200) {
      throw Exception('Series listesi alınamadı');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw Exception('Geçersiz series cevabı');
    }

    return decoded;
  }

  Future<Map<String, dynamic>> fetchSeriesInfo(String seriesId) async {
    final response = await client.get(
      _buildUri(
        'get_series_info',
        {
          'series_id': seriesId,
        },
      ),
    );

    if (response.statusCode != 200) {
      throw Exception('Series detayları alınamadı');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Geçersiz series detay cevabı');
    }

    return decoded;
  }
}