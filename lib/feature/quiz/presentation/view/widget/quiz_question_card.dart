import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/data/model/attendance_session_dto.dart';
import 'package:classtrack/feature/attendance/presentation/view/widget/session_active_banner.dart';
import 'package:classtrack/feature/quiz/data/model/quiz_question_dto.dart';
import 'package:flutter/material.dart';

/// Fallback screen when a Mode 2 session contains no quiz questions.
class EmptyQuizSessionView extends StatelessWidget {
  const EmptyQuizSessionView({super.key, required this.session});

  final AttendanceSession session;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance quiz')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          SessionActiveBanner(session: session),
          const SizedBox(height: 16),
          const StateCard(
            icon: Icons.quiz_outlined,
            title: 'No questions in this session',
            message: 'Ask your teacher to save a quiz and start a new '
                'Mode 2 session.',
            color: AppColors.warning,
          ),
        ],
      ),
    );
  }
}

/// Displays quiz progress, the active question prompt, four selectable
/// options, and Back/Next navigation controls (FR5).
class QuizQuestionCard extends StatelessWidget {
  const QuizQuestionCard({
    super.key,
    required this.question,
    required this.questionIndex,
    required this.totalQuestions,
    required this.answeredCount,
    required this.selectedOptionIndex,
    required this.onOptionSelected,
    required this.onBack,
    required this.onNext,
  });

  final QuizQuestion question;
  final int questionIndex;
  final int totalQuestions;
  final int answeredCount;
  final int? selectedOptionIndex;
  final ValueChanged<int> onOptionSelected;
  final VoidCallback? onBack;
  final VoidCallback? onNext;

  Widget _optionTile(BuildContext context, int optionIndex, String text) {
    final selected = selectedOptionIndex == optionIndex;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selected ? AppColors.softBlue : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onOptionSelected(optionIndex),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: <Widget>[
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selected ? AppColors.primary : AppColors.muted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      text,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Question ${questionIndex + 1} of $totalQuestions',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
            ),
            Text(
              '$answeredCount of $totalQuestions answered',
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LinearProgressIndicator(
          value: totalQuestions == 0 ? 0 : answeredCount / totalQuestions,
          minHeight: 8,
          borderRadius: BorderRadius.circular(99),
          backgroundColor: AppColors.softBlue,
        ),
        const SizedBox(height: 20),
        Text(
          question.prompt,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Choose one answer.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < question.options.length; i++)
          _optionTile(context, i, question.options[i]),
        const SizedBox(height: 4),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                onPressed: onBack,
                child: const Text('Back'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: onNext,
                child: const Text('Next question'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
