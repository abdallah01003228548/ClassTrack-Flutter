import 'package:classtrack/core/widget/app_page_header.dart';
import 'package:classtrack/core/widget/error_cards.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/states_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/student_view_model.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/classes/presentation/view/widget/class_session_item.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Session tab for students: displays all enrolled classes and highlights
/// active 2-minute attendance sessions.
class StudentSessionTab extends StatefulWidget {
  const StudentSessionTab({super.key, required this.student});

  final AppUser student;

  @override
  State<StudentSessionTab> createState() => _StudentSessionTabState();
}

class _StudentSessionTabState extends State<StudentSessionTab> {
  late Stream<List<ClassRoom>> _classesStream;
  final Map<String, Stream<AttendanceSession?>> _sessionStreams =
      <String, Stream<AttendanceSession?>>{};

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

  Stream<AttendanceSession?> _sessionStreamFor(String classId) {
    return _sessionStreams.putIfAbsent(
      classId,
      () => context.read<StudentViewModel>().activeSessionFor(
            classId: classId,
            studentId: widget.student.uid,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Session')),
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
          final classes = snapshot.data!;
          if (classes.isEmpty) {
            return const StatesScreen();
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: <Widget>[
              const AppPageHeader(
                title: 'Attendance session',
                subtitle: 'When your teacher starts a session, it appears here '
                    'for 2 minutes.',
              ),
              const SizedBox(height: 20),
              for (final classRoom in classes) ...<Widget>[
                ClassSessionItem(
                  classRoom: classRoom,
                  sessionStream: _sessionStreamFor(classRoom.id),
                  activeSubtitle: 'Tap to record your attendance',
                  inactiveSubtitle: 'No active session right now',
                  onOpenSession: (AttendanceSession session) =>
                      openStudentAttendanceSession(
                    context,
                    session: session,
                    student: widget.student,
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ],
          );
        },
      ),
    );
  }
}
