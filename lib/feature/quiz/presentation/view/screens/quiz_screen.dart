import 'package:classtrack/core/error/app_exception.dart';
import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/utils/attendance_rules.dart';
import 'package:classtrack/core/widget/app_primary_button.dart';
import 'package:classtrack/core/widget/error_cards.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/session_active_banner.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/student_view_model.dart';
import 'package:classtrack/feature/auth/data/model/app_user_dto.dart';
import 'package:classtrack/feature/profile/presentation/view/screens/result_profile_screen.dart';
import 'package:classtrack/feature/quiz/presentation/view/widget/quiz_question_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Mode 2 student quiz screen (FR5): 5 questions with session countdown.
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.session, required this.student});

  final AttendanceSession session;
  final AppUser student;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final List<int?> _selectedAnswers;
  int _questionIndex = 0;
  String? _statusMessage;
  LocationException? _locationError;

  @override
  void initState() {
    super.initState();
    _selectedAnswers = List<int?>.filled(widget.session.questions.length, null);
  }

  Future<void> _submitQuiz() async {
    final viewModel = context.read<StudentViewModel>();
    setState(() {
      _statusMessage = null;
      _locationError = null;
    });
    try {
      final outcome = await viewModel.submitQuiz(
        session: widget.session,
        student: widget.student,
        answers: _selectedAnswers,
      );
      if (!mounted) return;
      if (outcome.decision == PunchDecision.expired) {
        setState(() {
          _statusMessage = 'Session expired. The 2-minute session closed before '
              'your quiz was submitted, so attendance was not recorded. '
              'Your score would have been ${outcome.score}/5.';
        });
        return;
      }
      await Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          builder: (_) => ResultProfileScreen(
            user: widget.student,
            record: outcome.record,
            quizScore: outcome.score,
          ),
        ),
      );
    } on LocationException catch (e) {
      if (!mounted) return;
      setState(() {
        _locationError = e;
        _statusMessage = e.message;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _statusMessage = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<StudentViewModel>();
    final questions = widget.session.questions;
    if (questions.isEmpty) {
      return EmptyQuizSessionView(session: widget.session);
    }
    final answeredCount = _selectedAnswers.where((int? a) => a != null).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance quiz')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          SessionActiveBanner(session: widget.session),
          const SizedBox(height: 20),
          QuizQuestionCard(
            question: questions[_questionIndex],
            questionIndex: _questionIndex,
            totalQuestions: questions.length,
            answeredCount: answeredCount,
            selectedOptionIndex: _selectedAnswers[_questionIndex],
            onOptionSelected: (int option) =>
                setState(() => _selectedAnswers[_questionIndex] = option),
            onBack: _questionIndex == 0
                ? null
                : () => setState(() => _questionIndex -= 1),
            onNext: _questionIndex >= questions.length - 1
                ? null
                : () => setState(() => _questionIndex += 1),
          ),
          if (_locationError != null) ...<Widget>[
            const SizedBox(height: 16),
            LocationErrorCard(
              error: _locationError!,
              onOpenLocationSettings: viewModel.openLocationSettings,
              onOpenAppSettings: viewModel.openAppSettings,
              onRetry: _submitQuiz,
              retryLabel: 'Allow location and submit',
            ),
          ] else if (_statusMessage != null) ...<Widget>[
            const SizedBox(height: 16),
            StateCard(
              icon: Icons.info_outline,
              title: 'Quiz not recorded',
              message: _statusMessage!,
              color: AppColors.warning,
            ),
          ],
          const SizedBox(height: 16),
          AppPrimaryButton(
            buttonKey: const Key('submitQuizButton'),
            label: 'Submit quiz',
            isLoading: viewModel.isBusy,
            onPressed: canSubmitQuiz(_selectedAnswers) ? _submitQuiz : null,
          ),
          const SizedBox(height: 12),
          const Text(
            'Submit unlocks after all 5 answers.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
