import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'glass.dart';
import 'motion.dart';

/// Shimmering placeholder cards shaped like the real ones (avatar, name,
/// pills, date) while the first request is in flight.
class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({super.key, required this.columns});
  final int columns;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: Column(
        children: [
          for (var r = 0; r < 3; r++)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  for (var c = 0; c < columns; c++) ...[
                    if (c > 0) const SizedBox(width: 14),
                    const Expanded(child: _SkeletonCard()),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  static Widget _bar(double w, double h, {double r = 8}) => Container(
    width: w,
    height: h,
    decoration: BoxDecoration(
      color: const Color(0x1F121515),
      borderRadius: BorderRadius.circular(r),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Glass(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _bar(46, 46, r: 23),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bar(130, 13),
                    const SizedBox(height: 8),
                    _bar(90, 10),
                  ],
                ),
              ),
              _bar(62, 22, r: 11),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _bar(92, 22, r: 11),
              const SizedBox(width: 6),
              _bar(70, 22, r: 11),
            ],
          ),
          const SizedBox(height: 18),
          Row(children: [_bar(110, 10), const Spacer(), _bar(48, 12)]),
        ],
      ),
    );
  }
}

class MessagePanel extends StatelessWidget {
  const MessagePanel({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
    this.iconColor = AppColors.indigo,
  });

  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Glass(
          radius: AppRadii.panel,
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: iconColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(height: 16),
              Text(title, style: text.titleLarge, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: AppColors.inkSoft),
              ),
              if (actionLabel != null) ...[
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(actionLabel!),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    shape: const StadiumBorder(),
                  ),
                ),
              ],
              if (secondaryLabel != null) ...[
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: onSecondary,
                  icon: const Icon(Icons.dns_rounded, size: 18),
                  label: Text(secondaryLabel!),
                  style: TextButton.styleFrom(foregroundColor: AppColors.ink),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
