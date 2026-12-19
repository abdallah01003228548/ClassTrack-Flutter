import 'dart:async';

import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/error_cards.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/attendance_record_tile.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/countdown_ring.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/live_dashboard_summary.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/teacher_view_model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Teacher live dashboard (FR6 + FR8): countdown ring, counts, and live stream.
class LiveDashboardScreen extends StatefulWidget {
  const LiveDashboardScreen({super.key, required this.session});

  final AttendanceSession session;

  @override
  State<LiveDashboardScreen> createState() => _LiveDashboardScreenState();
}

class _LiveDashboardScreenState extends State<LiveDashboardScreen> {
  late Stream<AttendanceSession> _sessionStream;
  late Stream<List<AttendanceRecord>> _recordsStream;
  Map<String, String> _studentNames = const <String, String>{};
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _subscribe();
    _loadStudentNames();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _subscribe() {
    final viewModel = context.read<TeacherViewModel>();
    _sessionStream = viewModel.watchSession(widget.session.id);
    _recordsStream = viewModel.recordsFor(
      sessionId: widget.session.id,
      teacherId: widget.session.teacherId,
    );
  }

  Future<void> _loadStudentNames() async {
    final names = await context
        .read<TeacherViewModel>()
        .fetchStudentNames(widget.session.classId);
    if (mounted && names.isNotEmpty) {
      setState(() => _studentNames = names);
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _endSession(
    AttendanceSession session,
    List<AttendanceRecord> records,
  ) async {
    if (!await showEndSessionConfirmDialog(context) || !mounted) {
      return;
    }
    final viewModel = context.read<TeacherViewModel>();
    await viewModel.endSession(session.id);
    if (!mounted) return;
    if (viewModel.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(viewModel.error!)));
      return;
    }
    await viewModel.recordAbsentStudents(
      session: session,
      studentNames: _studentNames,
      recordedStudentIds: records.map((AttendanceRecord r) => r.studentId),
    );
  }

  Future<void> _saveAbsences(
    AttendanceSession session,
    List<AttendanceRecord> records,
  ) async {
    final viewModel = context.read<TeacherViewModel>();
    final saved = await viewModel.recordAbsentStudents(
      session: session,
      studentNames: _studentNames,
      recordedStudentIds: records.map((AttendanceRecord r) => r.studentId),
    );
    if (!mounted) return;
    if (viewModel.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(viewModel.error!)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Recorded $saved absent student(s).')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.watch<TeacherViewModel>().isBusy;
    return Scaffold(
      appBar: AppBar(title: const Text('Live session')),
      body: StreamBuilder<AttendanceSession>(
        stream: _sessionStream,
        builder: (_, AsyncSnapshot<AttendanceSession> sessionSnapshot) {
          final session = sessionSnapshot.data ?? widget.session;
          final isActive = session.isActiveAt(DateTime.now());
          return StreamBuilder<List<AttendanceRecord>>(
            stream: _recordsStream,
            builder: (_, AsyncSnapshot<List<AttendanceRecord>> recordsSnapshot) {
              if (recordsSnapshot.hasError) {
                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: <Widget>[
                    NetworkErrorCard(
                      title: 'Could not load attendance',
                      onRetry: () => setState(_subscribe),
                    ),
                  ],
                );
              }
              final records =
                  recordsSnapshot.data ?? const <AttendanceRecord>[];
              return ListView(
                padding: const EdgeInsets.all(20),
                children: <Widget>[
                  LiveDashboardHeader(session: session, isActive: isActive),
                  const SizedBox(height: 20),
                  Center(child: CountdownRing(expiryTime: session.expiryTime)),
                  const SizedBox(height: 20),
                  LiveDashboardSummary(
                    session: session,
                    records: records,
                    isActive: isActive,
                    studentNames: _studentNames,
                    isBusy: isBusy,
                    onSaveAbsences: () => _saveAbsences(session, records),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Attendance now',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AttendanceRecordsSection(
                    hasData: recordsSnapshot.hasData,
                    records: records,
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton(
                    onPressed: isActive && !isBusy
                        ? () => _endSession(session, records)
                        : null,
                    child: const Text('End session'),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
