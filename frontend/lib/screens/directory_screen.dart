import 'package:flutter/material.dart';

import '../models/employee.dart';
import '../services/employee_api.dart';
import '../state/directory_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/employee_card.dart';
import '../widgets/employee_detail_sheet.dart';
import '../widgets/filter_bar.dart';
import '../widgets/glass.dart';
import '../widgets/motion.dart';
import '../widgets/server_dialog.dart';
import '../widgets/stat_bar.dart';
import '../widgets/states.dart';

/// The only screen (SPEC 6.1): top bar → stats → filters → count → grid.
class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({super.key, this.api});

  /// Injectable for tests; defaults to the real HTTP client.
  final EmployeeApi? api;

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  late final DirectoryController _c = DirectoryController(
    widget.api ?? EmployeeApi(),
  )..load();

  /// Rows that already played their entrance animation.
  final Set<String> _revealed = {};

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static int _columnsFor(double width) {
    if (width >= 1100) return 3;
    if (width >= 700) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackdrop(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: _c,
            builder: (context, _) => LayoutBuilder(
              builder: (context, box) {
                final hPad = box.maxWidth < 600 ? 14.0 : 28.0;
                final width = (box.maxWidth - hPad * 2).clamp(0.0, 1240.0);
                final cols = _columnsFor(width);
                return RefreshIndicator(
                  onRefresh: _c.load,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      _centered(hPad, _TopBar(controller: _c), top: 12),
                      _centered(
                        hPad,
                        StatBar(
                          stats: _c.stats,
                          onHighlightedTap: () =>
                              _c.setStatus(StatusFilter.highlighted),
                        ),
                        top: 16,
                      ),
                      _centered(
                        hPad,
                        AnimatedSize(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: _c.filtersOpen
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 14),
                                  child: FilterBar(controller: _c),
                                )
                              : const SizedBox(width: double.infinity),
                        ),
                      ),
                      _centered(hPad, _ResultHeader(controller: _c), top: 18),
                      ..._body(hPad, cols),
                      const SliverToBoxAdapter(child: SizedBox(height: 32)),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _body(double hPad, int cols) {
    switch (_c.state) {
      case LoadState.loading when _c.employees.isEmpty:
        return [_centered(hPad, LoadingSkeleton(columns: cols), top: 14)];
      case LoadState.error:
        return [
          _centered(
            hPad,
            MessagePanel(
              icon: Icons.cloud_off_rounded,
              iconColor: AppColors.red,
              title: 'Could not load employees',
              message: _c.error ?? 'Unknown error',
              actionLabel: 'Retry',
              onAction: _c.load,
              secondaryLabel: 'Server address',
              onSecondary: () => showServerDialog(context, _c),
            ),
            top: 24,
          ),
        ];
      default:
        if (_c.employees.isEmpty) {
          return [
            _centered(
              hPad,
              MessagePanel(
                icon: Icons.person_search_rounded,
                title: 'No employees match',
                message: 'Try a different search or reset the filters.',
                actionLabel: _c.hasActiveFilters ? 'Reset filters' : null,
                onAction: _c.clearFilters,
              ),
              top: 24,
            ),
          ];
        }
        return [_grid(hPad, cols, _c.employees)];
    }
  }

  /// Rows of [cols] cards; cards in one row share a height.
  Widget _grid(double hPad, int cols, List<Employee> list) {
    final rows = (list.length / cols).ceil();
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 0),
      sliver: SliverList.builder(
        itemCount: rows,
        itemBuilder: (context, r) {
          final slice = list.skip(r * cols).take(cols).toList();
          // Staggered entrance, once per row content and only for the rows
          // on screen when data arrives (scrolling back doesn't replay it).
          final rowKey = '$cols:${slice.map((e) => e.id).join(',')}';
          final animate = r < 6 && _revealed.add(rowKey);
          return Reveal(
            key: ValueKey(rowKey),
            enabled: animate,
            delay: Duration(milliseconds: 70 * r),
            child: _maxWidth(
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < cols; i++) ...[
                        if (i > 0) const SizedBox(width: 14),
                        Expanded(
                          child: i < slice.length
                              ? EmployeeCard(
                                  employee: slice[i],
                                  onTap: () =>
                                      showEmployeeDetail(context, slice[i]),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _centered(double hPad, Widget child, {double top = 0}) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(hPad, top, hPad, 0),
      sliver: SliverToBoxAdapter(child: _maxWidth(child)),
    );
  }

  Widget _maxWidth(Widget child) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1240),
      child: child,
    ),
  );
}

/// Floating frosted pill: brand, refresh, hamburger (toggles filter bar).
class _TopBar extends StatelessWidget {
  const _TopBar({required this.controller});
  final DirectoryController controller;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = controller;
    return Glass(
      radius: AppRadii.pill,
      blur: Glass.overlayBlur,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Row(
        children: [
          // Tapping the mark opens the server-address dialog.
          Tooltip(
            message: 'Server address',
            child: InkWell(
              key: const ValueKey('logo-button'),
              customBorder: const CircleBorder(),
              onTap: () => showServerDialog(context, c),
              child: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.ink,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.diversity_3_rounded,
                  color: AppColors.yellow,
                  size: 21,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Zylu People',
                  style: text.titleMedium?.copyWith(height: 1.1),
                ),
                Text(
                  'Employee directory',
                  style: text.bodySmall?.copyWith(color: AppColors.inkSoft),
                ),
              ],
            ),
          ),
          if (c.state == LoadState.loading)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              ),
            )
          else
            _RoundButton(
              tooltip: 'Refresh',
              icon: Icons.refresh_rounded,
              onTap: c.load,
            ),
          const SizedBox(width: 6),
          _RoundButton(
            key: const ValueKey('menu-button'),
            tooltip: c.filtersOpen ? 'Hide filters' : 'Search & filters',
            icon: c.filtersOpen ? Icons.close_rounded : Icons.menu_rounded,
            dark: true,
            badge: c.hasActiveFilters && !c.filtersOpen,
            onTap: c.toggleFilters,
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.dark = false,
    this.badge = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final bool dark;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: dark ? AppColors.indigo : Colors.white.withValues(alpha: .85),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: dark ? Colors.white : AppColors.ink,
                ),
                if (badge)
                  Positioned(
                    top: 9,
                    right: 9,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: AppColors.yellow,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.indigo, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "18 employees"; the count animates when it changes.
class _ResultHeader extends StatelessWidget {
  const _ResultHeader({required this.controller});
  final DirectoryController controller;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final n = controller.employees.length;
    final label =
        controller.state == LoadState.error ||
            (controller.state == LoadState.loading && n == 0)
        ? 'Employees'
        : '$n ${n == 1 ? 'employee' : 'employees'}'
              '${controller.hasActiveFilters ? ' (filtered)' : ''}';
    return SizedBox(
      width: double.infinity,
      // The count cross-fades and slides when it changes.
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.centerLeft,
          children: [...previous, ?current],
        ),
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, .35),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        ),
        child: Text(label, key: ValueKey(label), style: text.titleLarge),
      ),
    );
  }
}
