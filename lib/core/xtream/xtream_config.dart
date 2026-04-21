class XtreamConfig {
  final String baseUrl;
  final String username;
  final String password;

  const XtreamConfig({
    required this.baseUrl,
    required this.username,
    required this.password,
  });

  bool get isValid =>
      baseUrl.trim().isNotEmpty &&
      username.trim().isNotEmpty &&
      password.trim().isNotEmpty;

  XtreamConfig copyWith({
    String? baseUrl,
    String? username,
    String? password,
  }) {
    return XtreamConfig(
      baseUrl: baseUrl ?? this.baseUrl,
      username: username ?? this.username,
      password: password ?? this.password,
    );
  }
}