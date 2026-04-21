import 'package:shared_preferences/shared_preferences.dart';
import '../xtream/xtream_config.dart';

class SessionStorage {
  static const _baseUrlKey = 'xtream_base_url';
  static const _usernameKey = 'xtream_username';
  static const _passwordKey = 'xtream_password';

  Future<void> saveConfig(XtreamConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, config.baseUrl);
    await prefs.setString(_usernameKey, config.username);
    await prefs.setString(_passwordKey, config.password);
  }

  Future<XtreamConfig?> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();

    final baseUrl = prefs.getString(_baseUrlKey) ?? '';
    final username = prefs.getString(_usernameKey) ?? '';
    final password = prefs.getString(_passwordKey) ?? '';

    if (baseUrl.isEmpty || username.isEmpty || password.isEmpty) {
      return null;
    }

    return XtreamConfig(
      baseUrl: baseUrl,
      username: username,
      password: password,
    );
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_baseUrlKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_passwordKey);
  }
}