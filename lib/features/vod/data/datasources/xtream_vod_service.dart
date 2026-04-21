import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../core/xtream/xtream_config.dart';

class XtreamVodService {
  final XtreamConfig config;
  final http.Client client;

  XtreamVodService({
    required this.config,
    http.Client? client,
  }) : client = client ?? http.Client();

  Uri _buildUri(String action) {
    return Uri.parse(
      '${config.baseUrl}/player_api.php?username=${config.username}&password=${config.password}&action=$action',
    );
  }

  Future<List<dynamic>> fetchVodCategories() async {
    final response = await client.get(_buildUri('get_vod_categories'));

    if (response.statusCode != 200) {
      throw Exception('VOD kategorileri alınamadı: ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw Exception('Geçersiz VOD kategori cevabı');
    }

    return decoded;
  }

  Future<List<dynamic>> fetchVodStreams() async {
    final response = await client.get(_buildUri('get_vod_streams'));

    if (response.statusCode != 200) {
      throw Exception('VOD içerikleri alınamadı: ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw Exception('Geçersiz VOD cevabı');
    }

    return decoded;
  }
}