import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/employee.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'motion.dart';

/// One employee tile. When `employee.isHighlighted` (active AND more than
/// 5 years, decided by the API) the card turns green: green-tinted fill,
/// solid green border and a "5+ yrs · Active" badge (SPEC 6.2).
class EmployeeCard extends StatelessWidget {
  const EmployeeCard({super.key, required this.employee, this.onTap});

  final Employee employee;
  final VoidCallback? onTap;

  static final _date = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context) {
    final e = employee;
    final text = Theme.of(context).textTheme;
    final highlighted = e.isHighlighted;

    return Opacity(
      opacity: e.isActive ? 1 : .72,
      child: PressScale(
        builder: (onPressed) => Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.card),
            onTap: onTap,
            onHighlightChanged: onPressed,
            child: Glass(
              key: ValueKey('card-glass-${e.id}'),
              fill: highlighted ? AppColors.highlightFill : AppColors.glassFill,
              border: highlighted
                  ? AppColors.highlightBorder
                  : AppColors.glassBorder,
              borderWidth: highlighted ? 2 : 1,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Avatar(initials: e.initials, highlighted: highlighted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium?.copyWith(height: 1.15),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              e.designation,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: AppColors.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _StatusPill(active: e.isActive),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Pill(label: e.department, icon: Icons.apartment_rounded),
                      Pill(label: e.employeeCode, icon: Icons.badge_outlined),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Spacer(), // rows share a height; keep dates aligned
                  Row(
                    children: [
                      const Icon(
                        Icons.event_rounded,
                        size: 15,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Joined ${_date.format(e.joiningDate)}',
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        e.tenureLabel,
                        style: text.labelLarge?.copyWith(
                          color: highlighted
                              ? AppColors.greenDeep
                              : AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                  if (highlighted) ...[
                    const SizedBox(height: 12),
                    const _VeteranBadge(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials, required this.highlighted});
  final String initials;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: highlighted
              ? const [Color(0xFF3DDC84), AppColors.green]
              : const [AppColors.indigo, Color(0xFF7C6CF2)],
        ),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Pill(
      label: active ? 'Active' : 'Inactive',
      // Active: a blinking green "live" dot. Inactive: a static pause icon.
      leading: active ? const LiveDot(key: ValueKey('live-dot')) : null,
      icon: active ? null : Icons.pause_circle_outline_rounded,
      background: active ? AppColors.ink : const Color(0x33121515),
      foreground: active ? Colors.white : AppColors.inkSoft,
    );
  }
}

class _VeteranBadge extends StatelessWidget {
  const _VeteranBadge();

  @override
  Widget build(BuildContext context) {
    return Sheen(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: Container(
        key: const ValueKey('veteran-badge'),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.green, Color(0xFF22C55E)],
          ),
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.pill)),
        ),
        child: const Row(
          children: [
            Icon(Icons.verified_rounded, size: 16, color: Colors.white),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                '5+ yrs · Active',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
            Icon(Icons.star_rounded, size: 16, color: AppColors.yellow),
          ],
        ),
      ),
    );
  }
}
