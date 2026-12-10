import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/employee.dart';
import '../theme/app_theme.dart';
import 'glass.dart';

/// Bottom sheet with every field of one employee.
Future<void> showEmployeeDetail(BuildContext context, Employee e) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .25),
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => _EmployeeDetail(employee: e),
  );
}

class _EmployeeDetail extends StatelessWidget {
  const _EmployeeDetail({required this.employee});
  final Employee employee;

  @override
  Widget build(BuildContext context) {
    final e = employee;
    final text = Theme.of(context).textTheme;
    final date = DateFormat('EEEE, d MMMM yyyy');

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Glass(
        radius: AppRadii.panel,
        blur: Glass.overlayBlur,
        fill: const Color(0xE6FFFFFF),
        border: e.isHighlighted ? AppColors.green : AppColors.glassBorder,
        borderWidth: e.isHighlighted ? 2 : 1,
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: e.isHighlighted
                        ? AppColors.green
                        : AppColors.indigo,
                    child: Text(
                      e.initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.name, style: text.titleLarge),
                        Text(
                          e.designation,
                          style: text.bodyMedium?.copyWith(
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (e.isHighlighted)
                const Pill(
                  label: 'Active & more than 5 years — highlighted',
                  icon: Icons.verified_rounded,
                  background: AppColors.green,
                  foreground: Colors.white,
                )
              else
                Pill(
                  label: e.isActive
                      ? 'Active · under 5 years'
                      : 'Inactive — not highlighted',
                  icon: Icons.info_outline_rounded,
                ),
              const SizedBox(height: 16),
              _row(Icons.badge_outlined, 'Employee code', e.employeeCode),
              _row(Icons.alternate_email_rounded, 'Email', e.email),
              _row(Icons.apartment_rounded, 'Department', e.department),
              _row(Icons.event_rounded, 'Joined', date.format(e.joiningDate)),
              _row(
                Icons.timelapse_rounded,
                'Tenure',
                '${e.tenureLabel}  (${e.yearsOfService.toStringAsFixed(1)} years)',
              ),
              _row(
                Icons.toggle_on_outlined,
                'Status',
                e.isActive ? 'Active' : 'Inactive',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.muted),
          const SizedBox(width: 10),
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
