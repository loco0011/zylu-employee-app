import 'package:flutter/foundation.dart';

/// Where the Laravel API lives.
///
/// Override at build/run time:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api
///
/// Defaults (SPEC 6.4): the Android emulator reaches the host machine through
/// 10.0.2.2; web, Windows and iOS simulators use 127.0.0.1.
class AppConfig {
  static const String _fromEnv = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_fromEnv.isNotEmpty) return _fromEnv;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://127.0.0.1:8000/api';
  }
}
