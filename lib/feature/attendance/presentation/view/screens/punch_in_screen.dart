import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/core/utils/attendance_rules.dart';
import 'package:classtrack/core/widget/error_cards.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/animated_punch_button.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/punch_status_widgets.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/session_active_banner.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/student_view_model.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Mode 1 student punch-in screen (FR4 + P5 animation).
class PunchInScreen extends StatefulWidget {
  const PunchInScreen({
    super.key,
    required this.session,
    required this.student,
  });

  final AttendanceSession session;
  final AppUser student;

  @override
  State<PunchInScreen> createState() => _PunchInScreenState();
}

class _PunchInScreenState extends State<PunchInScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;

  String _statusMessage = 'Tap PUNCH IN to verify your location.';
  double? _distanceMeters;
  bool? _accepted;
  bool _attemptFinished = false;
  LocationException? _locationError;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 1).animate(_shakeController);
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void _playShake() {
    if (!MediaQuery.disableAnimationsOf(context)) {
      _shakeController.forward(from: 0);
    }
  }

  Future<void> _punchIn() async {
    final viewModel = context.read<StudentViewModel>();
    setState(() {
      _locationError = null;
      _statusMessage = 'Checking your location...';
    });
    try {
      final outcome = await viewModel.punchIn(
        session: widget.session,
        student: widget.student,
      );
      if (!mounted) return;
      _applyOutcome(outcome);
    } on LocationException catch (e) {
      _showFailure(e.message, locationError: e);
    } on AppException catch (e) {
      _showFailure(e.message);
    }
  }

  void _showFailure(String message, {LocationException? locationError}) {
    if (!mounted) return;
    setState(() {
      _locationError = locationError;
      _accepted = false;
      _statusMessage = message;
    });
    _playShake();
  }

  void _applyOutcome(PunchOutcome outcome) {
    setState(() {
      _distanceMeters = outcome.distanceMeters;
      _accepted = outcome.decision == PunchDecision.accepted ||
          (outcome.decision == PunchDecision.alreadyRecorded &&
              outcome.record?.status == AttendanceStatus.present);
      _attemptFinished = outcome.decision != PunchDecision.expired;
      _statusMessage = punchDecisionMessage(
        decision: outcome.decision,
        distanceMeters: outcome.distanceMeters,
        radiusMeters: widget.session.radiusMeters,
      );
    });
    if (outcome.decision == PunchDecision.outsideArea ||
        outcome.decision == PunchDecision.expired) {
      _playShake();
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<StudentViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          SessionActiveBanner(session: widget.session),
          const SizedBox(height: 16),
          PunchDistanceMetrics(
            distanceMeters: _distanceMeters,
            radiusMeters: widget.session.radiusMeters,
          ),
          const SizedBox(height: 16),
          if (_locationError != null) ...<Widget>[
            LocationErrorCard(
              error: _locationError!,
              onOpenLocationSettings: viewModel.openLocationSettings,
              onOpenAppSettings: viewModel.openAppSettings,
              onRetry: _punchIn,
            ),
            const SizedBox(height: 16),
          ],
          AnimatedPunchButton(
            shakeAnimation: _shakeAnimation,
            accepted: _accepted,
            isBusy: viewModel.isBusy,
            isDisabled: viewModel.isBusy || _attemptFinished,
            onTap: _punchIn,
          ),
          const SizedBox(height: 16),
          PunchStatusText(message: _statusMessage, accepted: _accepted),
        ],
      ),
    );
  }
}
