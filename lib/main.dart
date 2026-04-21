import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player_media_kit/video_player_media_kit.dart';
import 'core/cast/cast_service.dart';
import 'app.dart';
import 'core/session/app_session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows) {
    VideoPlayerMediaKit.ensureInitialized(windows: true);
  }

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await CastService.init();
  await AppSession.init();

  runApp(const MyApp());
}