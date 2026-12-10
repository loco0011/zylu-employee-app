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

  Future<void> load() async {
    final id = ++_requestId;
    _state = LoadState.loading;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _api.fetchEmployees(_query),
        _api.fetchStats(),
      ]);
      if (id != _requestId) return;
      _employees = results[0] as List<Employee>;
      _stats = results[1] as EmployeeStats;
      _state = LoadState.ready;
    } catch (e) {
      if (id != _requestId) return;
      _error = e.toString();
      _state = LoadState.error;
    }
    notifyListeners();
  }

  void toggleFilters() {
    _filtersOpen = !_filtersOpen;
    notifyListeners();
  }

  void setSearch(String value) {
    _query = _query.copyWith(search: value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), load);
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
    load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _api.dispose();
    super.dispose();
  }
}
