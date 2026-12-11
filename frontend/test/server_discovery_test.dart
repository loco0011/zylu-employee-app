import 'dart:async';
import 'dart:convert';

import 'package:employee_app/config.dart';
import 'package:employee_app/services/employee_api.dart';
import 'package:employee_app/services/server_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _MemoryStore implements ServerStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String? url) async => value = url;
}

const _stats = {
  'data': {
    'total': 1,
    'active': 1,
    'inactive': 0,
    'highlighted': 0,
    'departments': <String>[],
  },
};

/// A fake network where only [up] hosts have the API running.
MockClient _network(Set<String> up) => MockClient((req) async {
  if (!up.contains(req.url.host)) throw http.ClientException('unreachable');
  if (req.url.path.endsWith('/employees/stats')) {
    return http.Response(jsonEncode(_stats), 200);
  }
  return http.Response(jsonEncode({'data': []}), 200);
});

void main() {
  group('AppConfig.normalize', () {
    test('bare IP gets scheme, port 8000 and /api', () {
      expect(
        AppConfig.normalize(' 192.168.1.5 '),
        'http://192.168.1.5:8000/api',
      );
    });
    test('keeps an explicit port and path', () {
      expect(
        AppConfig.normalize('http://10.0.0.7:9000/api/'),
        'http://10.0.0.7:9000/api',
      );
    });
    test('https host gets /api, no port added', () {
      expect(
        AppConfig.normalize('https://api.example.com'),
        'https://api.example.com/api',
      );
    });
  });

  group('server discovery (Android)', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('emulator: uses 10.0.2.2', () async {
      final api = EmployeeApi(
        client: _network({'10.0.2.2'}),
        store: _MemoryStore(),
      );
      await api.fetchStats();
      expect(api.baseUrl, 'http://10.0.2.2:8000/api');
    });

    test('phone with adb reverse: falls through to 127.0.0.1', () async {
      final api = EmployeeApi(
        client: _network({'127.0.0.1'}),
        store: _MemoryStore(),
      );
      await api.fetchEmployees();
      expect(api.baseUrl, 'http://127.0.0.1:8000/api');
    });

    test('nothing reachable: readable error naming the fix', () async {
      final api = EmployeeApi(client: _network({}), store: _MemoryStore());
      await expectLater(
        api.fetchStats(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('Server address'),
          ),
        ),
      );
    });

    test('typed address is checked, used and remembered', () async {
      final store = _MemoryStore();
      final api = EmployeeApi(client: _network({'192.168.1.5'}), store: store);
      expect(() => api.setServer('192.168.1.9'), throwsA(isA<ApiException>()));
      await api.setServer('192.168.1.5');
      expect(store.value, 'http://192.168.1.5:8000/api');

      // A fresh start on the same device goes straight to the saved address.
      final again = EmployeeApi(
        client: _network({'192.168.1.5'}),
        store: store,
      );
      await again.fetchStats();
      expect(again.baseUrl, 'http://192.168.1.5:8000/api');
    });

    test(
      "real phone: does not wait for emulator addresses that hang",
      () async {
        final hang = Completer<http.Response>(); // never completes
        final client = MockClient((req) {
          if (req.url.host != "127.0.0.1") return hang.future;
          return _network({
            "127.0.0.1",
          }).send(http.Request("GET", req.url)).then(http.Response.fromStream);
        });
        final store = _MemoryStore();
        final sw = Stopwatch()..start();
        await EmployeeApi(client: client, store: store).fetchStats();
        expect(sw.elapsed, lessThan(const Duration(seconds: 1)));
        // Remembered, so the next launch goes straight there.
        expect(store.value, "http://127.0.0.1:8000/api");
      },
    );
  });
}
