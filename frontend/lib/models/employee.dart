/// One employee as returned by `GET /api/employees` (SPEC 5.1).
///
/// `isHighlighted` comes from the backend, which owns the business rule
/// "active AND more than 5 years of service". The app never recomputes it.
class Employee {
  const Employee({
    required this.id,
    required this.employeeCode,
    required this.name,
    required this.email,
    required this.designation,
    required this.department,
    required this.joiningDate,
    required this.isActive,
    required this.yearsOfService,
    required this.tenureLabel,
    required this.isHighlighted,
  });

  final int id;
  final String employeeCode;
  final String name;
  final String email;
  final String designation;
  final String department;
  final DateTime joiningDate;
  final bool isActive;
  final double yearsOfService;
  final String tenureLabel;
  final bool isHighlighted;

  /// "Aarav Mehta" -> "AM"
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: (json['id'] as num).toInt(),
      employeeCode: json['employee_code'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      designation: json['designation'] as String,
      department: json['department'] as String,
      joiningDate: DateTime.parse(json['joining_date'] as String),
      isActive: json['is_active'] as bool,
      yearsOfService: (json['years_of_service'] as num).toDouble(),
      tenureLabel: json['tenure_label'] as String,
      isHighlighted: json['is_highlighted'] as bool,
    );
  }
}

/// `GET /api/employees/stats` (SPEC 5.3).
class EmployeeStats {
  const EmployeeStats({
    required this.total,
    required this.active,
    required this.inactive,
    required this.highlighted,
    required this.departments,
  });

  final int total;
  final int active;
  final int inactive;
  final int highlighted;
  final List<String> departments;

  static const empty = EmployeeStats(
    total: 0,
    active: 0,
    inactive: 0,
    highlighted: 0,
    departments: [],
  );

  factory EmployeeStats.fromJson(Map<String, dynamic> json) {
    return EmployeeStats(
      total: (json['total'] as num).toInt(),
      active: (json['active'] as num).toInt(),
      inactive: (json['inactive'] as num).toInt(),
      highlighted: (json['highlighted'] as num).toInt(),
      departments: (json['departments'] as List).cast<String>(),
    );
  }
}
