import 'dart:async';

class CastService {
  static Future<void> init() async {
    // Windows-safe placeholder
  }

  static Stream<List<CastDeviceInfo>> get devicesStream =>
      Stream<List<CastDeviceInfo>>.value(const []);

  static Future<void> startDiscovery() async {
    // Placeholder
  }

  static Future<void> stopDiscovery() async {
    // Placeholder
  }

  static Future<void> connectToDevice(CastDeviceInfo device) async {
    // Placeholder
  }

  static Future<void> disconnect() async {
    // Placeholder
  }

  static bool get isConnected => false;

  static Future<void> castMedia({
    required String url,
    required String title,
    String? imageUrl,
    String contentType = 'video/mp4',
    bool autoPlay = true,
  }) async {
    // Placeholder
  }
}

class CastDeviceInfo {
  final String friendlyName;
  final String? modelName;

  const CastDeviceInfo({
    required this.friendlyName,
    this.modelName,
  });
}