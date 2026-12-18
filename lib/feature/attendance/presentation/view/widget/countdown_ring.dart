import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/utils/attendance_rules.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/countdown_ring_painter.dart';
import 'package:flutter/material.dart';

/// Circular countdown for a 2-minute attendance session (P5 explicit animation).
class CountdownRing extends StatefulWidget {
  const CountdownRing({
    super.key,
    required this.expiryTime,
    this.total = const Duration(minutes: 2),
    this.size = 150,
  });

  final DateTime expiryTime;
  final Duration total;
  final double size;

  @override
  State<CountdownRing> createState() => _CountdownRingState();
}

class _CountdownRingState extends State<CountdownRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;
  bool _animationsDisabled = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.total);
    _progress = Tween<double>(begin: 1, end: 0).animate(_controller);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animationsDisabled = MediaQuery.disableAnimationsOf(context);
    _syncAnimation();
  }

  @override
  void didUpdateWidget(CountdownRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expiryTime != widget.expiryTime ||
        oldWidget.total != widget.total) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final remaining = remainingTime(
      expiryTime: widget.expiryTime,
      now: DateTime.now(),
    );
    final totalMs = widget.total.inMilliseconds;
    final elapsedFraction = totalMs <= 0
        ? 1.0
        : (1 - remaining.inMilliseconds / totalMs).clamp(0.0, 1.0);
    _controller.stop();
    _controller.value = elapsedFraction;
    if (!_animationsDisabled && remaining > Duration.zero) {
      _controller.animateTo(1, duration: remaining, curve: Curves.linear);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _progress,
      builder: (BuildContext context, Widget? child) {
        final remaining = remainingTime(
          expiryTime: widget.expiryTime,
          now: DateTime.now(),
        );
        final fraction = _animationsDisabled
            ? (widget.total.inMilliseconds <= 0
                ? 0.0
                : (remaining.inMilliseconds / widget.total.inMilliseconds)
                    .clamp(0.0, 1.0))
            : _progress.value.clamp(0.0, 1.0);
        final ringColor = remaining <= const Duration(seconds: 15)
            ? AppColors.error
            : AppColors.primary;

        return Semantics(
          label: 'Time remaining ${formatCountdown(remaining)}',
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                CustomPaint(
                  size: Size.square(widget.size),
                  painter: CountdownRingPainter(
                    fraction: fraction,
                    color: ringColor,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      formatCountdown(remaining),
                      style: TextStyle(
                        fontSize: widget.size * 0.24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const Text(
                      'remaining',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
