import 'package:flutter/foundation.dart';
import '../xtream/xtream_config.dart';
import 'session_storage.dart';

class AppSession {
  AppSession._();

  static final ValueNotifier<XtreamConfig?> configNotifier =
      ValueNotifier<XtreamConfig?>(null);

  static final SessionStorage _storage = SessionStorage();

  static XtreamConfig? get config => configNotifier.value;
  static bool get hasConfig => configNotifier.value != null;

  static Future<void> init() async {
    configNotifier.value = await _storage.loadConfig();
  }

  static Future<void> setConfig(XtreamConfig config) async {
    configNotifier.value = config;
    await _storage.saveConfig(config);
  }

  static Future<void> clear() async {
    configNotifier.value = null;
    await _storage.clear();
  }
}