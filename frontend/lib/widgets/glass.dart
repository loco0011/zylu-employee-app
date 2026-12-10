import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Frosted-glass panel: blur behind, translucent white fill, hairline border.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = AppRadii.card,
    this.padding = const EdgeInsets.all(16),
    this.fill = AppColors.glassFill,
    this.border = AppColors.glassBorder,
    this.borderWidth = 1,
    this.blur = 18,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color fill;
  final Color border;
  final double borderWidth;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: shape,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: padding,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: shape,
            border: Border.all(color: border, width: borderWidth),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Gradient backdrop with soft colour blobs, drawn behind every screen.
class GradientBackdrop extends StatelessWidget {
  const GradientBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.peach,
                  AppColors.coral,
                  AppColors.lavender,
                  AppColors.lilac,
                ],
                stops: [0, .32, .72, 1],
              ),
            ),
          ),
        ),
        _blob(top: -120, left: -80, size: 340, color: const Color(0xFFFFD6A5)),
        _blob(top: 220, right: -140, size: 420, color: const Color(0xFFB9A6FF)),
        _blob(
          bottom: -160,
          left: 80,
          size: 380,
          color: const Color(0xFFFFB4C6),
        ),
        Positioned.fill(child: child),
      ],
    );
  }

  Widget _blob({
    double? top,
    double? left,
    double? right,
    double? bottom,
    required double size,
    required Color color,
  }) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      bottom: bottom,
      child: IgnorePointer(
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: .75),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small rounded label, e.g. status or department.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    this.icon,
    this.background = const Color(0x99FFFFFF),
    this.foreground = AppColors.inkSoft,
  });

  final String label;
  final IconData? icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: foreground,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
