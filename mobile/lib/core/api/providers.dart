import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import 'http_scan_repository.dart';
import 'mock_scan_repository.dart';
import 'scan_repository.dart';

/// Tous les écrans utilisent ce provider. Le choix mock/réel se fait ici,
/// à partir du drapeau `useMockApi` de app_config.dart.
final scanRepositoryProvider = Provider<ScanRepository>((ref) {
  if (AppConfig.useMockApi) {
    return MockScanRepository();
  }
  return HttpScanRepository(
    baseUrl: AppConfig.apiBaseUrl,
    timeout: AppConfig.requestTimeout,
  );
});