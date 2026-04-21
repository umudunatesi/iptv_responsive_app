import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../core/xtream/xtream_config.dart';
import '../models/xtream_category_model.dart';
import '../models/xtream_channel_model.dart';

class XtreamLiveTvService {
  final XtreamConfig config;
  final http.Client client;

  XtreamLiveTvService({
    required this.config,
    http.Client? client,
  }) : client = client ?? http.Client();

  Uri _buildUri(String action) {
    return Uri.parse(
      '${config.baseUrl}/player_api.php?username=${config.username}&password=${config.password}&action=$action',
    );
  }

  Future<List<XtreamCategoryModel>> fetchLiveCategories() async {
    final response = await client.get(_buildUri('get_live_categories'));

    if (response.statusCode != 200) {
      throw Exception('Kategoriler alınamadı: ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! List) {
      throw Exception('Kategori cevabı geçersiz');
    }

    return decoded
        .map<XtreamCategoryModel>((e) => XtreamCategoryModel.fromJson(e))
        .toList();
  }

  Future<List<XtreamChannelModel>> fetchLiveStreams() async {
    final response = await client.get(_buildUri('get_live_streams'));

    if (response.statusCode != 200) {
      throw Exception('Kanallar alınamadı: ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! List) {
      throw Exception('Kanal cevabı geçersiz');
    }

    return decoded
        .map<XtreamChannelModel>((e) => XtreamChannelModel.fromJson(e))
        .toList();
  }

  void dispose() {
    client.close();
  }
}