import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the API address a person typed in, so it survives restarts.
abstract class ServerStore {
  Future<String?> read();
  Future<void> write(String? url);
}

class PrefsServerStore implements ServerStore {
  static const _key = 'api_base_url';

  @override
  Future<String?> read() async {
    try {
      return (await SharedPreferences.getInstance()).getString(_key);
    } catch (_) {
      return null; // storage unavailable: behave as if nothing was saved
    }
  }

  @override
  Future<void> write(String? url) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      url == null ? await prefs.remove(_key) : await prefs.setString(_key, url);
    } catch (_) {
      // Not fatal: the address still works for this session.
    }
  }
}
