import 'dart:async';

import 'package:classtrack/core/utils/attendance_rules.dart';
import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:flutter/material.dart';

/// Banner that shows whether a session is still active (P5 animation).
///
/// An [AnimatedSwitcher] cross-fades between the green "Session active"
/// state and the amber "Session expired" state. A 1-second [Timer]
/// rebuilds the banner so the countdown text stays current; the timer is
/// cancelled in [dispose].
class SessionActiveBanner extends StatefulWidget {
  const SessionActiveBanner({super.key, required this.session});

  final AttendanceSession session;

  @override
  State<SessionActiveBanner> createState() => _SessionActiveBannerState();
}

class _SessionActiveBannerState extends State<SessionActiveBanner> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final active = widget.session.isActiveAt(now);
    final remaining = remainingTime(
      expiryTime: widget.session.expiryTime,
      now: now,
    );
    final animationsDisabled = MediaQuery.disableAnimationsOf(context);

    return AnimatedSwitcher(
      duration: animationsDisabled
          ? Duration.zero
          : const Duration(milliseconds: 300),
      child: Container(
        key: ValueKey<bool>(active),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: active ? AppColors.softGreen : AppColors.softAmber,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? AppColors.success : AppColors.warning,
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              active ? Icons.timer_outlined : Icons.timer_off_outlined,
              color: active ? AppColors.success : AppColors.warning,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    active ? 'Session active' : 'Session expired',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    active
                        ? '${widget.session.className} · ends in '
                            '${formatCountdown(remaining)}'
                        : '${widget.session.className} · the 2-minute '
                            'session has closed',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
            ),
            if (active)
              Chip(
                label: Text(formatCountdown(remaining)),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ),
    );
  }
}
