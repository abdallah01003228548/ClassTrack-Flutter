import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/app_primary_button.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/class_history_report_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view/screens/live_dashboard_screen.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/session_mode_selector.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/session_setup_cards.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/teacher_view_model.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/classes/data/model/class_room_dto.dart';
import 'package:classtrack/feature/quiz/data/model/quiz_question_dto.dart';
import 'package:classtrack/feature/quiz/presentation/view/screens/quiz_builder_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Start a 2-minute attendance session for a class (FR3).
class StartSessionScreen extends StatefulWidget {
  const StartSessionScreen({
    super.key,
    required this.teacher,
    required this.classRoom,
  });

  final AppUser teacher;
  final ClassRoom classRoom;

  @override
  State<StartSessionScreen> createState() => _StartSessionScreenState();
}

class _StartSessionScreenState extends State<StartSessionScreen> {
  SessionMode _mode = SessionMode.punchIn;
  double _radiusMeters = 25;
  List<QuizQuestion> _questions = const <QuizQuestion>[];
  late Stream<List<AttendanceSession>> _sessionsStream;
  bool _loadingQuiz = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _sessionsStream = context.read<TeacherViewModel>().classSessionsFor(
          classId: widget.classRoom.id,
          teacherId: widget.teacher.uid,
        );
    _loadQuiz();
  }

  Future<void> _loadQuiz() async {
    final questions =
        await context.read<TeacherViewModel>().loadQuiz(widget.classRoom.id);
    if (!mounted) return;
    setState(() {
      _questions = questions;
      _loadingQuiz = false;
    });
  }

  Future<void> _openQuizBuilder() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => QuizBuilderScreen(classId: widget.classRoom.id),
      ),
    );
    if (mounted) await _loadQuiz();
  }

  Future<void> _startSession() async {
    if (_mode == SessionMode.quiz && _questions.length != 5) {
      setState(() {
        _error = 'Mode 2 needs 5 saved questions. Open the Quiz Builder first.';
      });
      return;
    }
    setState(() => _error = null);
    final viewModel = context.read<TeacherViewModel>();
    final session = await viewModel.startSession(
      classRoom: widget.classRoom,
      teacher: widget.teacher,
      mode: _mode,
      radiusMeters: _radiusMeters,
      questions: _mode == SessionMode.quiz ? _questions : const [],
    );
    if (!mounted) return;
    if (session == null) {
      setState(() => _error = viewModel.error);
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => LiveDashboardScreen(session: session),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.watch<TeacherViewModel>().isBusy;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Start session'),
        actions: <Widget>[
          IconButton(
            tooltip: 'History & reports',
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) =>
                    ClassHistoryReportScreen(classRoom: widget.classRoom),
              ),
            ),
            icon: const Icon(Icons.assessment_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          SessionClassHeaderCard(classRoom: widget.classRoom),
          StreamBuilder<List<AttendanceSession>>(
            stream: _sessionsStream,
            builder: (_, AsyncSnapshot<List<AttendanceSession>> snap) {
              final sessions = snap.data ?? const <AttendanceSession>[];
              final active = sessions.where(
                (AttendanceSession s) => s.isActiveAt(DateTime.now()),
              );
              if (active.isEmpty) return const SizedBox.shrink();
              final current = active.first;
              return Padding(
                padding: const EdgeInsets.only(top: 16),
                child: StateCard(
                  icon: Icons.sensors,
                  title: 'Session active right now',
                  message: 'Return to the live attendance dashboard anytime.',
                  actionLabel: 'Open Live Dashboard',
                  onAction: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => LiveDashboardScreen(session: current),
                    ),
                  ),
                  color: AppColors.success,
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          const Text(
            'Attendance mode',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 12),
          SessionModeSelector(
            selectedMode: _mode,
            onModeSelected: (SessionMode value) => setState(() {
              _mode = value;
              _error = null;
            }),
          ),
          if (_mode == SessionMode.quiz) ...<Widget>[
            const SizedBox(height: 16),
            QuizTemplateStatusCard(
              isLoading: _loadingQuiz,
              savedCount: _questions.length,
              onOpenQuizBuilder: _openQuizBuilder,
            ),
          ],
          const SizedBox(height: 20),
          SessionRadiusSelector(
            radiusMeters: _radiusMeters,
            onChanged: (double value) => setState(() => _radiusMeters = value),
          ),
          const SizedBox(height: 16),
          const SessionRulesOverviewCards(),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 16),
            StateCard(
              icon: Icons.error_outline,
              title: 'Could not start the session',
              message: _error!,
              color: AppColors.error,
            ),
          ],
          const SizedBox(height: 20),
          AppPrimaryButton(
            label: 'Start session',
            isLoading: isBusy,
            onPressed: _startSession,
          ),
        ],
      ),
    );
  }
}
