/// Central configuration. Change values here only.
class AppConfig {
  /// true  = use the local mock API (sample JSON from assets)
  /// false = call the real server of Person B
  static const bool useMockApi = false;

  /// Base URL of the real API. This is the ONE line to change
  /// when Person B's server is ready.
  /// (10.0.2.2 only works from an emulator; for a real phone we'll use
  /// your PC's IP on the Wi-Fi or Person B's public URL.)
  static const String apiBaseUrl = 'https://peauscan-api.onrender.com';

  /// Network timeout used later by the upload.
  static const Duration requestTimeout = Duration(seconds: 120);
}