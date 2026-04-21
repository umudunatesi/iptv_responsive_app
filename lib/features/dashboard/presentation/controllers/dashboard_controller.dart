import 'package:flutter/foundation.dart';
import '../../../../core/session/app_session.dart';
import '../../../../core/xtream/xtream_config.dart';
import '../../data/xtream_dashboard_repository.dart';

class DashboardController extends ChangeNotifier {
  final XtreamDashboardRepository repository;

  DashboardController({
    required this.repository,
  });

  bool isLoading = false;
  String? errorMessage;
  DashboardSummary? summary;

  Future<void> load() async {
    final XtreamConfig? config = AppSession.config;

    if (config == null || !config.isValid) {
      summary = null;
      errorMessage = null;
      isLoading = false;
      notifyListeners();
      return;
    }

    try {
      isLoading = true;
      errorMessage = null;
      notifyListeners();

      summary = await repository.fetchSummary(config);

      isLoading = false;
      notifyListeners();
    } catch (e) {
      isLoading = false;
      errorMessage = e.toString();
      notifyListeners();
    }
  }
}