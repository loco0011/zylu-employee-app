import 'package:flutter/foundation.dart';

/// Where the Laravel API lives.
///
/// The app is meant to run anywhere (emulator, real phone, web, desktop)
/// without rebuilding, so the API address is resolved in this order:
///
///  1. An address the user typed in the app's "Server address" dialog
///     (saved on the device), if it still answers.
///  2. `--dart-define=API_BASE_URL=...` at build/run time (used as given).
///  3. The first of [candidates] that answers. These cover every common way
///     of reaching a dev machine from a device (see below).
class AppConfig {
  static const String fromDefine = String.fromEnvironment('API_BASE_URL');

  static const int defaultPort = 8000;

  /// Addresses tried automatically, in priority order.
  static List<String> get candidates {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return const [
        'http://10.0.2.2:$defaultPort/api', // Android Studio emulator -> host
        'http://10.0.3.2:$defaultPort/api', // Genymotion emulator -> host
        'http://127.0.0.1:$defaultPort/api', // phone with `adb reverse`
      ];
    }
    return const [
      'http://127.0.0.1:$defaultPort/api', // web, Windows, macOS, iOS sim
      'http://localhost:$defaultPort/api',
    ];
  }

  /// Turns what a person types into a full API base URL:
  /// `192.168.1.5` -> `http://192.168.1.5:8000/api`,
  /// `https://api.example.com` -> `https://api.example.com/api`.
  static String normalize(String input) {
    var s = input.trim();
    if (s.isEmpty) return s;
    if (!s.contains('://')) s = 'http://$s';
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    final uri = Uri.tryParse(s);
    if (uri == null || uri.host.isEmpty) return s;
    // Bare host over plain http: assume the `php artisan serve` port.
    final withPort = (!uri.hasPort && uri.scheme == 'http')
        ? uri.replace(port: defaultPort)
        : uri;
    var out = withPort.toString();
    if (!withPort.path.endsWith('/api')) out = '$out/api';
    return out;
  }
}
