import 'dart:typed_data';

import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/utils/attendance_formatters.dart';
import 'package:classtrack/core/utils/attendance_pdf_report.dart';
import 'package:classtrack/core/widget/error_cards.dart';
import 'package:classtrack/core/widget/metric_stat_card.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/live_dashboard_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/history_report_widgets.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/teacher_view_model.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

/// Teacher Session History & Attendance Reports screen (Week 4).
class ClassHistoryReportScreen extends StatefulWidget {
  const ClassHistoryReportScreen({super.key, required this.classRoom});

  final ClassRoom classRoom;

  @override
  State<ClassHistoryReportScreen> createState() =>
      _ClassHistoryReportScreenState();
}

class _ClassHistoryReportScreenState extends State<ClassHistoryReportScreen> {
  late Stream<List<AttendanceSession>> _sessionsStream;
  List<AttendanceRecord> _records = const <AttendanceRecord>[];
  Map<String, String> _studentNames = const <String, String>{};
  bool _loadingReport = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final TeacherViewModel vm = context.read<TeacherViewModel>();
    _sessionsStream = vm.classSessionsFor(
      classId: widget.classRoom.id,
      teacherId: widget.classRoom.teacherId,
    );
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() => _loadingReport = true);
    final TeacherViewModel vm = context.read<TeacherViewModel>();
    final List<AttendanceRecord> records = await vm.loadClassRecords(
      classId: widget.classRoom.id,
      teacherId: widget.classRoom.teacherId,
    );
    final Map<String, String> names =
        await vm.fetchStudentNames(widget.classRoom.id);
    if (!mounted) return;
    setState(() {
      _records = records;
      _studentNames = names;
      _loadingReport = false;
    });
  }

  Future<void> _downloadPdfReport(List<AttendanceSession> sessions) async {
    final Uint8List bytes = await buildClassAttendancePdf(
      classRoom: widget.classRoom,
      sessions: sessions,
      records: _records,
    );
    final String safeName =
        widget.classRoom.name.toLowerCase().replaceAll(RegExp(r'\s+'), '_');
    await Printing.sharePdf(
      bytes: bytes,
      filename: '${safeName}_attendance_report.pdf',
    );
  }

  @override
  Widget build(BuildContext context) {
    final int present =
        _records.where((r) => r.status == AttendanceStatus.present).length;
    final int rejected =
        _records.where((r) => r.status == AttendanceStatus.rejected).length;
    final int absent =
        _records.where((r) => r.status == AttendanceStatus.absent).length;

    return Scaffold(
      appBar: AppBar(title: Text('${widget.classRoom.name} · Reports')),
      body: StreamBuilder<List<AttendanceSession>>(
        stream: _sessionsStream,
        builder: (_, AsyncSnapshot<List<AttendanceSession>> snapshot) {
          if (snapshot.hasError) {
            return ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                NetworkErrorCard(
                  title: 'Could not load session history',
                  onRetry: () => setState(_loadData),
                ),
              ],
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final List<AttendanceSession> sessions = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: MetricStatCard(
                      value: '${sessions.length}',
                      label: 'Sessions',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MetricStatCard(
                      value: '$present',
                      label: 'Present',
                      valueColor: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MetricStatCard(
                      value: '${rejected + absent}',
                      label: 'Rej / Abs',
                      valueColor: AppColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _loadingReport || _records.isEmpty
                    ? null
                    : () => _downloadPdfReport(sessions),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(
                  _loadingReport
                      ? 'Loading report...'
                      : 'Download PDF report (${_records.length} records)',
                ),
              ),
              if (_studentNames.isNotEmpty) ...<Widget>[
                const SizedBox(height: 20),
                const Text(
                  'Student summary',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                StudentReportCard(
                  studentNames: _studentNames,
                  records: _records,
                ),
              ],
              const SizedBox(height: 20),
              const Text(
                'Session history',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 10),
              if (sessions.isEmpty)
                const StateCard(
                  icon: Icons.history,
                  title: 'No sessions yet',
                  message: 'Start your first attendance session to see history.',
                )
              else
                for (int i = 0; i < sessions.length; i++) ...<Widget>[
                  SessionHistoryTile(
                    session: sessions[i],
                    sessionNumber: sessions.length - i,
                    dateLabel: formatSessionDateTime(sessions[i].startTime),
                    onTap: () async {
                      await Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              LiveDashboardScreen(session: sessions[i]),
                        ),
                      );
                      if (mounted) _loadReport();
                    },
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          );
        },
      ),
    );
  }
}
