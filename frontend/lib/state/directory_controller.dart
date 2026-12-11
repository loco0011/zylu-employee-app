import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/employee.dart';
import '../services/employee_api.dart';

enum LoadState { loading, ready, error }

/// Holds everything the directory screen shows: filters, list, stats and
/// loading/error state. Plain ChangeNotifier, no state-management package.
class DirectoryController extends ChangeNotifier {
  DirectoryController(this._api);

  final EmployeeApi _api;

  EmployeeQuery _query = const EmployeeQuery();
  List<Employee> _employees = const [];
  EmployeeStats _stats = EmployeeStats.empty;
  bool _statsLoaded = false;
  LoadState _state = LoadState.loading;
  String? _error;
  bool _filtersOpen = false;
  Timer? _debounce;
  int _requestId = 0; // drops answers to stale requests

  EmployeeQuery get query => _query;
  List<Employee> get employees => _employees;
  EmployeeStats get stats => _stats;
  LoadState get state => _state;
  String? get error => _error;
  bool get filtersOpen => _filtersOpen;
  bool get hasActiveFilters =>
      _query.search.isNotEmpty ||
      _query.status != StatusFilter.all ||
      _query.department != null;

  /// Full reload: the list AND the company-wide stats (first load, refresh,
  /// pull-to-refresh, Retry).
  Future<void> load() => _fetch(withStats: true);

  /// The stats (total / active / inactive / 5+ yrs) are the same whatever
  /// filter is chosen, so a filter or search change refetches only the list:
  /// one request instead of two. Stats are still fetched if they never
  /// loaded (e.g. the first load failed).
  Future<void> _reloadList() => _fetch(withStats: !_statsLoaded);

  Future<void> _fetch({required bool withStats}) async {
    final id = ++_requestId;
    _state = LoadState.loading;
    _error = null;
    notifyListeners();
    try {
      // In parallel. Future.wait rethrows the original error, so the
      // friendly ApiException message reaches the error panel unchanged.
      final results = await Future.wait<Object>([
        _api.fetchEmployees(_query),
        if (withStats) _api.fetchStats(),
      ]);
      if (id != _requestId) return;
      _employees = results[0] as List<Employee>;
      if (withStats) {
        _stats = results[1] as EmployeeStats;
        _statsLoaded = true;
      }
      _state = LoadState.ready;
    } catch (e) {
      if (id != _requestId) return;
      _error = e.toString();
      _state = LoadState.error;
    }
    notifyListeners();
  }

  /// The API address in use (null until found).
  String? get serverUrl => _api.baseUrl;

  /// Switches to the address the user typed and reloads. Throws
  /// [ApiException] with a readable message if nothing answers there.
  Future<void> changeServer(String input) async {
    await _api.setServer(input);
    _statsLoaded = false;
    await load();
  }

  /// Back to automatic detection.
  Future<void> resetServer() async {
    await _api.resetServer();
    _statsLoaded = false;
    await load();
  }

  void toggleFilters() {
    _filtersOpen = !_filtersOpen;
    notifyListeners();
  }

  void setSearch(String value) {
    _query = _query.copyWith(search: value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _reloadList);
  }

  void setStatus(StatusFilter status) =>
      _apply(_query.copyWith(status: status));

  void setDepartment(String? department) => _apply(
    department == null
        ? _query.copyWith(clearDepartment: true)
        : _query.copyWith(department: department),
  );

  void setSort(SortOption sort) => _apply(_query.copyWith(sort: sort));

  void clearFilters() => _apply(EmployeeQuery(sort: _query.sort));

  void _apply(EmployeeQuery q) {
    _debounce?.cancel();
    _query = q;
    _reloadList();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _api.dispose();
    super.dispose();
  }
}
