import 'package:classtrack/core/widget/app_page_header.dart';
import 'package:classtrack/core/widget/error_cards.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/student_history_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/student_view_model.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/classes/presentation/view/screens/qr_scanner_screen.dart';
import 'package:classtrack/feature/classes/presentation/view/widget/class_session_item.dart';
import 'package:classtrack/feature/classes/presentation/view/widget/join_class_section.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Student's class list and join-by-code / scan-QR entry (FR2).
class StudentClassesScreen extends StatefulWidget {
  const StudentClassesScreen({super.key, required this.student});

  final AppUser student;

  @override
  State<StudentClassesScreen> createState() => _StudentClassesScreenState();
}

class _StudentClassesScreenState extends State<StudentClassesScreen> {
  final TextEditingController _codeController = TextEditingController();
  late Stream<List<ClassRoom>> _classesStream;
  final Map<String, Stream<AttendanceSession?>> _sessionStreams = {};
  String? _joinError;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  void _loadClasses() {
    _classesStream = context.read<StudentViewModel>().classesFor(
          widget.student.uid,
        );
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _joinWithCode(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      setState(() => _joinError = 'Enter the join code from your teacher.');
      return;
    }
    final viewModel = context.read<StudentViewModel>();
    final joined =
        await viewModel.joinByCode(student: widget.student, code: trimmed);
    if (!mounted) return;
    if (joined == null) {
      setState(() => _joinError = viewModel.error);
      return;
    }
    _codeController.clear();
    setState(() => _joinError = null);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Joined ${joined.name}.')));
  }

  Future<void> _scanQrCode() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const QrScannerScreen()),
    );
    if (!mounted || code == null || code.trim().isEmpty) return;
    _codeController.text = code.trim();
    await _joinWithCode(code);
  }

  @override
  Widget build(BuildContext context) {
    final studentVm = context.watch<StudentViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('ClassTrack'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Attendance history',
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => StudentHistoryScreen(student: widget.student),
              ),
            ),
            icon: const Icon(Icons.history),
          ),
        ],
      ),
      body: StreamBuilder<List<ClassRoom>>(
        stream: _classesStream,
        builder: (_, AsyncSnapshot<List<ClassRoom>> snapshot) {
          if (snapshot.hasError) {
            return ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                NetworkErrorCard(
                  title: 'Could not load your classes',
                  onRetry: () => setState(_loadClasses),
                ),
              ],
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              const AppPageHeader(
                title: 'My classes',
                subtitle: 'Open a class or join a new one.',
              ),
              const SizedBox(height: 20),
              StudentClassListSection(
                classes: snapshot.data!,
                sessionStreamFor: (String id) => _sessionStreams.putIfAbsent(
                  id,
                  () => studentVm.activeSessionFor(
                    classId: id,
                    studentId: widget.student.uid,
                  ),
                ),
                inactiveSubtitleBuilder: (ClassRoom c) =>
                    '${c.teacherName} · No active session',
                emptyState: const StateCard(
                  icon: Icons.class_outlined,
                  title: 'No classes yet',
                  message: 'Join your first class with the code or QR code '
                      'from your teacher below.',
                ),
                onOpenSession: (AttendanceSession session) =>
                    openStudentAttendanceSession(
                  context,
                  session: session,
                  student: widget.student,
                ),
                onNoSession: (ClassRoom c) => ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(
                  content: Text('No active session for ${c.name} yet.'),
                )),
              ),
              const SizedBox(height: 4),
              JoinClassSection(
                codeController: _codeController,
                isBusy: studentVm.isBusy,
                errorMessage: _joinError,
                onJoinWithCode: _joinWithCode,
                onScanQrCode: _scanQrCode,
              ),
            ],
          );
        },
      ),
    );
  }
}
