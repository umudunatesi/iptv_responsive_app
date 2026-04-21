import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/xtream/xtream_config.dart';

class DashboardSummary {
  final int liveCount;
  final int vodCount;
  final int seriesCount;

  const DashboardSummary({
    required this.liveCount,
    required this.vodCount,
    required this.seriesCount,
  });
}

class XtreamDashboardRepository {
  final http.Client client;

  XtreamDashboardRepository({http.Client? client})
      : client = client ?? http.Client();

  Uri _buildUri(XtreamConfig config, String action) {
    return Uri.parse(
      '${config.baseUrl}/player_api.php?username=${config.username}&password=${config.password}&action=$action',
    );
  }

  Future<int> _fetchCount(XtreamConfig config, String action) async {
    final response = await client.get(_buildUri(config, action));

    if (response.statusCode != 200) {
      throw Exception('İstek başarısız: $action (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body);

    if (decoded is List) return decoded.length;
    return 0;
  }

  Future<DashboardSummary> fetchSummary(XtreamConfig config) async {
    final results = await Future.wait([
      _fetchCount(config, 'get_live_streams'),
      _fetchCount(config, 'get_vod_streams'),
      _fetchCount(config, 'get_series'),
    ]);

    return DashboardSummary(
      liveCount: results[0],
      vodCount: results[1],
      seriesCount: results[2],
    );
  }

  void dispose() {
    client.close();
  }
}