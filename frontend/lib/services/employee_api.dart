import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/employee.dart';
import 'server_store.dart';

/// Filters the list endpoint understands (SPEC 5.1).
enum StatusFilter { all, active, inactive, highlighted }

enum SortOption {
  name('name', 'Name A–Z'),
  tenure('tenure', 'Longest serving'),
  newest('-joining_date', 'Newest joiners'),
  oldest('joining_date', 'Earliest joiners');

  const SortOption(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

class EmployeeQuery {
  const EmployeeQuery({
    this.search = '',
    this.status = StatusFilter.all,
    this.department,
    this.sort = SortOption.name,
  });

  final String search;
  final StatusFilter status;
  final String? department;
  final SortOption sort;

  Map<String, String> toQueryParameters() {
    return {
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (status == StatusFilter.active) 'status': 'active',
      if (status == StatusFilter.inactive) 'status': 'inactive',
      if (status == StatusFilter.highlighted) 'highlighted': '1',
      'department': ?department, // null-aware element: omitted when null
      'sort': sort.apiValue,
    };
  }

  EmployeeQuery copyWith({
    String? search,
    StatusFilter? status,
    String? department,
    bool clearDepartment = false,
    SortOption? sort,
  }) {
    return EmployeeQuery(
      search: search ?? this.search,
      status: status ?? this.status,
      department: clearDepartment ? null : (department ?? this.department),
      sort: sort ?? this.sort,
    );
  }
}

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Thin HTTP client. `http.Client` is injectable so tests can use MockClient.
///
/// The API address is found at runtime (see [AppConfig]) so the same build
/// works on an emulator, a real phone, web or desktop.
class EmployeeApi {
  EmployeeApi({http.Client? client, String? baseUrl, ServerStore? store})
    : _client = client ?? http.Client(),
      _fixed =
          baseUrl ??
          (AppConfig.fromDefine.isNotEmpty ? AppConfig.fromDefine : null),
      // An explicit baseUrl (tests) never touches device storage.
      _store = store ?? (baseUrl != null ? null : PrefsServerStore());

  final http.Client _client;
  final String? _fixed;
  final ServerStore? _store;

  String? _baseUrl; // the address in use, once resolved
  Future<String>? _resolving; // shared by requests that start together

  static const _timeout = Duration(seconds: 10);
  static const _probeTimeout = Duration(seconds: 3);

  /// The address in use, or null while it is still being looked for.
  String? get baseUrl => _baseUrl;

  Future<List<Employee>> fetchEmployees([
    EmployeeQuery query = const EmployeeQuery(),
  ]) async {
    final base = await _base();
    final uri = Uri.parse(
      '$base/employees',
    ).replace(queryParameters: query.toQueryParameters());
    final body = await _get(uri, base);
    return (body['data'] as List)
        .map((e) => Employee.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<EmployeeStats> fetchStats() async {
    final base = await _base();
    final body = await _get(Uri.parse('$base/employees/stats'), base);
    return EmployeeStats.fromJson(body['data'] as Map<String, dynamic>);
  }

  /// Uses [input] (an IP, host, or full URL) as the API address if a Zylu
  /// API answers there, and remembers it. Returns the normalized address.
  Future<String> setServer(String input) async {
    final url = AppConfig.normalize(input);
    if (url.isEmpty) throw ApiException('Enter the server address.');
    if (!await _probe(url)) {
      throw ApiException(
        'No employee API answered at $url.\n'
        'Check the address, that the server was started with '
        '--host=0.0.0.0, and that the device is on the same network.',
      );
    }
    _baseUrl = url;
    await _store?.write(url);
    return url;
  }

  /// Forgets a typed address and goes back to automatic detection.
  Future<void> resetServer() async {
    _baseUrl = null;
    await _store?.write(null);
  }

  Future<String> _base() {
    final known = _baseUrl;
    if (known != null) return Future.value(known);
    return _resolving ??= _discover().whenComplete(() => _resolving = null);
  }

  Future<String> _discover() async {
    final saved = await _store?.read();
    if (_fixed != null) {
      // A build-time address (or a test's) is used as given, unless the
      // user picked another one in the app that still answers.
      if (saved != null && await _probe(saved)) return _baseUrl = saved;
      return _baseUrl = _fixed;
    }

    // The last address that worked is tried together with the defaults,
    // so a moved server never costs a timeout before the fallbacks.
    final found = await _firstAnswering([
      ?saved,
      ...AppConfig.candidates.where((u) => u != saved),
    ]);
    if (found != null) {
      // Remember it: next launch goes straight there.
      if (found != saved) await _store?.write(found);
      return _baseUrl = found;
    }
    throw ApiException(
      'Cannot find the employee API.\n'
      'Tried: ${[?saved, ...AppConfig.candidates].join(', ')}\n\n'
      'Start the server with: php artisan serve --host=0.0.0.0 --port=8000\n'
      'then tap "Server address" and enter the computer\'s IP '
      '(e.g. 192.168.1.5).',
    );
  }

  /// Probes all [urls] at once and returns the FIRST one that answers,
  /// without waiting for the others. (On a real phone the emulator-only
  /// addresses never answer; waiting for them added a 4 s timeout to every
  /// cold start.)
  Future<String?> _firstAnswering(List<String> urls) {
    if (urls.isEmpty) return Future.value(null);
    final winner = Completer<String?>();
    var pending = urls.length;
    for (final url in urls) {
      _probe(url).then((ok) {
        if (winner.isCompleted) return;
        if (ok) {
          winner.complete(url);
        } else if (--pending == 0) {
          winner.complete(null);
        }
      });
    }
    return winner.future;
  }

  Future<bool> _probe(String base) async {
    try {
      final res = await _client
          .get(
            Uri.parse('$base/employees/stats'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(_probeTimeout);
      if (res.statusCode != 200) return false;
      final body = jsonDecode(res.body);
      return body is Map && body['data'] is Map;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> _get(Uri uri, String base) async {
    final http.Response res;
    try {
      res = await _client
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(_timeout);
    } on TimeoutException {
      _forgetIfAuto();
      throw ApiException('The server took too long to answer ($uri).');
    } catch (_) {
      _forgetIfAuto();
      throw ApiException(
        'Cannot reach the API at $base.\n'
        'Is the Laravel server running (php artisan serve)?',
      );
    }
    if (res.statusCode != 200) {
      throw ApiException('API error ${res.statusCode} for ${uri.path}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  /// After a network failure, look for the server again on the next request
  /// (e.g. the emulator was swapped for a phone). A fixed address stays.
  void _forgetIfAuto() {
    if (_fixed == null) _baseUrl = null;
  }

  void dispose() => _client.close();
}
