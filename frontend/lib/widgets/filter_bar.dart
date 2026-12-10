import 'package:flutter/material.dart';

import '../services/employee_api.dart';
import '../state/directory_controller.dart';
import '../theme/app_theme.dart';
import 'glass.dart';

/// Search + status chips + department + sort. Shown/hidden by the hamburger
/// button in the top bar (SPEC 6.1).
class FilterBar extends StatefulWidget {
  const FilterBar({super.key, required this.controller});
  final DirectoryController controller;

  @override
  State<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends State<FilterBar> {
  late final TextEditingController _search = TextEditingController(
    text: widget.controller.query.search,
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final q = c.query;

    return Glass(
      radius: AppRadii.panel,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _search,
            onChanged: (v) {
              c.setSearch(v);
              setState(() {}); // show/hide clear button
            },
            decoration: InputDecoration(
              hintText: 'Search name, email, code or role',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _search.clear();
                        c.setSearch('');
                        setState(() {});
                      },
                    ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: .8),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.pill),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final s in StatusFilter.values)
                _StatusChip(
                  status: s,
                  selected: q.status == s,
                  onTap: () => c.setStatus(s),
                ),
              _Dropdown<String?>(
                icon: Icons.apartment_rounded,
                value: q.department,
                items: {
                  null: 'All departments',
                  for (final d in c.stats.departments) d: d,
                },
                onChanged: c.setDepartment,
              ),
              _Dropdown<SortOption>(
                icon: Icons.swap_vert_rounded,
                value: q.sort,
                items: {for (final s in SortOption.values) s: s.label},
                onChanged: (s) => c.setSort(s!),
              ),
              if (c.hasActiveFilters)
                TextButton.icon(
                  onPressed: () {
                    _search.clear();
                    c.clearFilters();
                  },
                  icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                  label: const Text('Reset'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.indigo,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.status,
    required this.selected,
    required this.onTap,
  });

  final StatusFilter status;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isVeteran = status == StatusFilter.highlighted;
    final label = switch (status) {
      StatusFilter.all => 'All',
      StatusFilter.active => 'Active',
      StatusFilter.inactive => 'Inactive',
      StatusFilter.highlighted => '5+ yrs ★',
    };
    final selectedColor = isVeteran ? AppColors.green : AppColors.ink;

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? selectedColor : Colors.white.withValues(alpha: .7),
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: isVeteran ? AppColors.green : Colors.white),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: selected
                ? Colors.white
                : (isVeteran ? AppColors.greenDeep : AppColors.ink),
          ),
        ),
      ),
    );
  }
}

class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final IconData icon;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 12, right: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .7),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: Colors.white),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.inkSoft),
          const SizedBox(width: 6),
          DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isDense: true,
              borderRadius: BorderRadius.circular(18),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppColors.ink,
              ),
              items: [
                for (final e in items.entries)
                  DropdownMenuItem<T>(value: e.key, child: Text(e.value)),
              ],
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
