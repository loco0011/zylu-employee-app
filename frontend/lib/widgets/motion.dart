import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Small motion kit used across the screen. Every animation here respects
/// the system "remove animations" setting (MediaQuery.disableAnimations).

bool _reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Starts [c] repeating, phase-locked to the wall clock, so every copy of a
/// looping widget (one per card) pulses in sync instead of at random.
void _repeatInSync(AnimationController c) {
  final ms = c.duration!.inMilliseconds;
  c.value = (DateTime.now().millisecondsSinceEpoch % ms) / ms;
  c.repeat();
}

/// A "live" status dot: the core blinks and a soft ring ripples outwards.
class LiveDot extends StatefulWidget {
  const LiveDot({
    super.key,
    this.color = const Color(0xFF3DDC84),
    this.size = 8,
  });

  final Color color;
  final double size;

  @override
  State<LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<LiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      _c.stop();
      _c.value = 0;
    } else if (!_c.isAnimating) {
      _repeatInSync(_c);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final box = s * 2.4;
    return RepaintBoundary(
      child: SizedBox(
        width: box,
        height: box,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            // Ripple grows and fades; core dips to 35% and back (blink).
            final ring = Curves.easeOutCubic.transform(t);
            final blink = .35 + .65 * (0.5 + 0.5 * math.cos(t * 2 * math.pi));
            return Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: s + (box - s) * ring,
                  height: s + (box - s) * ring,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color.withValues(alpha: .55 * (1 - ring)),
                  ),
                ),
                Container(
                  width: s,
                  height: s,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color.withValues(alpha: blink),
                    boxShadow: [
                      BoxShadow(
                        color: widget.color.withValues(alpha: .7 * blink),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Fades and slides its child up into place after [delay]. Used for the
/// staggered entrance of the employee cards.
class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.enabled = true,
  });

  final Widget child;
  final Duration delay;
  final bool enabled;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );
  Timer? _timer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.enabled || _reduceMotion(context)) {
      _c.value = 1;
    } else if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: AnimatedBuilder(
        animation: _curve,
        child: widget.child,
        builder: (context, child) {
          final v = _curve.value;
          return Transform.translate(
            offset: Offset(0, 28 * (1 - v)),
            child: Transform.scale(scale: .97 + .03 * v, child: child),
          );
        },
      ),
    );
  }
}

/// Shrinks slightly while pressed, then springs back: tactile feedback.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.builder});

  /// Gets a callback to report press state (wire it to
  /// `InkWell.onHighlightChanged`).
  final Widget Function(ValueChanged<bool> onPressed) builder;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _down ? .975 : 1,
      duration: Duration(milliseconds: _down ? 90 : 260),
      curve: _down ? Curves.easeOut : Curves.easeOutBack,
      child: widget.builder((v) {
        if (v != _down) setState(() => _down = v);
      }),
    );
  }
}

/// A light sheen that sweeps across [child] every few seconds.
class Sheen extends StatefulWidget {
  const Sheen({super.key, required this.child, this.borderRadius});

  final Widget child;
  final BorderRadius? borderRadius;

  @override
  State<Sheen> createState() => _SheenState();
}

class _SheenState extends State<Sheen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      _c.stop();
      _c.value = 1;
    } else if (!_c.isAnimating) {
      _repeatInSync(_c);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: widget.borderRadius ?? BorderRadius.zero,
        child: Stack(
          children: [
            widget.child,
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    // Sweep during the first 35% of each cycle, rest idle.
                    final p = (_c.value / .35).clamp(0.0, 1.0);
                    if (p >= 1) return const SizedBox.shrink();
                    final x = -1.6 + 3.2 * Curves.easeInOut.transform(p);
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(x - .5, -1),
                          end: Alignment(x + .5, 1),
                          colors: const [
                            Color(0x00FFFFFF),
                            Color(0x55FFFFFF),
                            Color(0x00FFFFFF),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shimmering placeholder: a highlight band glides across [child]'s shapes.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final x = -2 + 4 * _c.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment(x - 1, -.3),
            end: Alignment(x + 1, .3),
            colors: const [
              Color(0x00FFFFFF),
              Color(0xAAFFFFFF),
              Color(0x00FFFFFF),
            ],
          ).createShader(rect),
          child: child,
        );
      },
    );
  }
}
