import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/error_cards.dart';
import 'package:classtrack/core/widget/metric_stat_card.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_record_dto.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/live_dashboard_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/teacher_view_model.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    final vm = context.read<TeacherViewModel>();
    _sessionsStream = vm.classSessionsFor(
      classId: widget.classRoom.id,
      teacherId: widget.classRoom.teacherId,
    );
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() => _loadingReport = true);
    final vm = context.read<TeacherViewModel>();
    final records = await vm.loadClassRecords(
      classId: widget.classRoom.id,
      teacherId: widget.classRoom.teacherId,
    );
    final names = await vm.fetchStudentNames(widget.classRoom.id);
    if (!mounted) return;
    setState(() {
      _records = records;
      _studentNames = names;
      _loadingReport = false;
    });
  }

  Future<void> _copyCsvReport() async {
    final buffer = StringBuffer(
      'SessionId,StudentId,StudentName,Status,DistanceMeters,QuizScore,RecordedAt\n',
    );
    for (final r in _records) {
      final safeName = r.studentName.replaceAll(',', ' ');
      buffer.writeln(
        '${r.sessionId},${r.studentId},$safeName,${r.status.name},'
        '${r.distanceMeters.toStringAsFixed(1)},${r.quizScore ?? ''},'
        '${r.recordedAt.toIso8601String()}',
      );
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('CSV attendance report copied.')),
    );
  }

  String _formatDate(DateTime dt) {
    final d = '${dt.year}-${dt.month.toString().padLeft(2, '0')}-'
        '${dt.day.toString().padLeft(2, '0')}';
    final t = '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
    return '$d · $t';
  }

  @override
  Widget build(BuildContext context) {
    final present =
        _records.where((r) => r.status == AttendanceStatus.present).length;
    final rejected =
        _records.where((r) => r.status == AttendanceStatus.rejected).length;
    final absent =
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
          final sessions = snapshot.data!;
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
                    : _copyCsvReport,
                icon: const Icon(Icons.download_outlined),
                label: Text(
                  _loadingReport
                      ? 'Loading report...'
                      : 'Copy CSV report (${_records.length} records)',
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
                _StudentReportCard(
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
                for (final session in sessions) ...<Widget>[
                  _SessionHistoryTile(
                    session: session,
                    dateLabel: _formatDate(session.startTime),
                    onTap: () async {
                      await Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => LiveDashboardScreen(session: session),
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

class _SessionHistoryTile extends StatelessWidget {
  const _SessionHistoryTile({
    required this.session,
    required this.dateLabel,
    required this.onTap,
  });

  final AttendanceSession session;
  final String dateLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = session.isActiveAt(DateTime.now());
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Icon(
                session.mode == SessionMode.quiz
                    ? Icons.quiz_outlined
                    : Icons.location_on_outlined,
                color: active ? AppColors.success : AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      session.mode == SessionMode.quiz
                          ? 'Mode 2 · Location quiz'
                          : 'Mode 1 · Location punch-in',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$dateLabel · ${session.radiusMeters.round()} m',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Chip(
                label: Text(active ? 'Active' : 'Ended'),
                backgroundColor:
                    active ? AppColors.softGreen : AppColors.softAmber,
                visualDensity: VisualDensity.compact,
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentReportCard extends StatelessWidget {
  const _StudentReportCard({
    required this.studentNames,
    required this.records,
  });

  final Map<String, String> studentNames;
  final List<AttendanceRecord> records;

  @override
  Widget build(BuildContext context) {
    final entries = studentNames.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: <Widget>[
            for (var i = 0; i < entries.length; i++) ...<Widget>[
              if (i > 0) const Divider(height: 1),
              _buildRow(entries[i].key, entries[i].value),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String studentId, String name) {
    final studentRecords =
        records.where((r) => r.studentId == studentId).toList();
    final p =
        studentRecords.where((r) => r.status == AttendanceStatus.present).length;
    final rej =
        studentRecords.where((r) => r.status == AttendanceStatus.rejected).length;
    final abs =
        studentRecords.where((r) => r.status == AttendanceStatus.absent).length;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.navy,
              ),
            ),
          ),
          Text(
            '$p P · $rej R · $abs A',
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
