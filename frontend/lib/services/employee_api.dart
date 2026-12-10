import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/employee.dart';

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
class EmployeeApi {
  EmployeeApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const _timeout = Duration(seconds: 10);

  Future<List<Employee>> fetchEmployees([
    EmployeeQuery query = const EmployeeQuery(),
  ]) async {
    final uri = Uri.parse(
      '$_baseUrl/employees',
    ).replace(queryParameters: query.toQueryParameters());
    final body = await _get(uri);
    return (body['data'] as List)
        .map((e) => Employee.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<EmployeeStats> fetchStats() async {
    final body = await _get(Uri.parse('$_baseUrl/employees/stats'));
    return EmployeeStats.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> _get(Uri uri) async {
    final http.Response res;
    try {
      res = await _client
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(_timeout);
    } on TimeoutException {
      throw ApiException('The server took too long to answer ($uri).');
    } catch (_) {
      throw ApiException(
        'Cannot reach the API at $_baseUrl.\n'
        'Is the Laravel server running (php artisan serve)?',
      );
    }
    if (res.statusCode != 200) {
      throw ApiException('API error ${res.statusCode} for ${uri.path}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  void dispose() => _client.close();
}
