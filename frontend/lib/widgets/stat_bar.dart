import 'package:flutter/material.dart';

import '../models/employee.dart';
import '../theme/app_theme.dart';
import 'glass.dart';

/// Compact row of counters (SPEC 6.1) — replaces a big hero header.
class StatBar extends StatelessWidget {
  const StatBar({super.key, required this.stats, this.onHighlightedTap});

  final EmployeeStats stats;
  final VoidCallback? onHighlightedTap;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _StatTile(
        label: 'Total',
        value: stats.total,
        icon: Icons.groups_2_rounded,
      ),
      _StatTile(
        label: 'Active',
        value: stats.active,
        icon: Icons.bolt_rounded,
        accent: AppColors.indigo,
      ),
      _StatTile(
        label: 'Inactive',
        value: stats.inactive,
        icon: Icons.pause_rounded,
        accent: AppColors.muted,
      ),
      _StatTile(
        label: 'Active 5+ yrs',
        value: stats.highlighted,
        icon: Icons.verified_rounded,
        accent: AppColors.green,
        highlighted: true,
        onTap: onHighlightedTap,
      ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        final perRow = c.maxWidth < 560 ? 2 : 4;
        const gap = 10.0;
        // Android's first frame can be 0 px wide: never go negative.
        // floor() keeps rounding from pushing the last tile to a new row.
        final w = ((c.maxWidth - gap * (perRow - 1)) / perRow)
            .floorToDouble()
            .clamp(0.0, double.infinity);
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final t in tiles) SizedBox(width: w, child: t)],
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    this.accent = AppColors.ink,
    this.highlighted = false,
    this.onTap,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color accent;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
        child: Glass(
          radius: 22,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          fill: highlighted ? AppColors.highlightFill : AppColors.glassFill,
          border: highlighted ? AppColors.green : AppColors.glassBorder,
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Counts up to the new value whenever it changes.
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: value.toDouble()),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 1100),
                      curve: Curves.easeOutExpo,
                      builder: (context, v, _) => Text(
                        '${v.round()}',
                        style: text.headlineSmall?.copyWith(
                          height: 1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.inkSoft,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
