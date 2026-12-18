import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/core/widget/app_primary_button.dart';
import 'package:classtrack/core/widget/state_card.dart';
import 'package:classtrack/feature/attendance/presentation/view_model/teacher_view_model.dart';
import 'package:classtrack/feature/quiz/presentation/view/widget/quiz_question_editor_card.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Quiz Builder for Mode 2 sessions: 5 questions with 4 options each.
class QuizBuilderScreen extends StatefulWidget {
  const QuizBuilderScreen({super.key, required this.classId});

  final String classId;

  @override
  State<QuizBuilderScreen> createState() => _QuizBuilderScreenState();
}

class _QuizBuilderScreenState extends State<QuizBuilderScreen> {
  final QuizBuilderFormState _form = QuizBuilderFormState();
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSavedQuiz();
  }

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _loadSavedQuiz() async {
    final questions =
        await context.read<TeacherViewModel>().loadQuiz(widget.classId);
    if (!mounted) return;
    setState(() {
      _form.populate(questions);
      _isLoading = false;
    });
  }

  Future<void> _saveQuiz() async {
    final result = buildValidatedQuiz(
      promptControllers: _form.promptControllers,
      optionControllers: _form.optionControllers,
      correctIndexes: _form.correctIndexes,
    );
    if (result.questions == null) {
      setState(() => _error = result.error);
      return;
    }
    final viewModel = context.read<TeacherViewModel>();
    final saved = await viewModel.saveQuiz(
      classId: widget.classId,
      questions: result.questions!,
    );
    if (!mounted) return;
    if (!saved) {
      setState(() => _error = viewModel.error);
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Quiz saved.')));
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.watch<TeacherViewModel>().isBusy;
    return Scaffold(
      appBar: AppBar(title: const Text('Quiz Builder')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                const StateCard(
                  icon: Icons.edit_note_outlined,
                  title: 'Review before saving',
                  message: 'Write or review every question yourself before '
                      'saving. The on-device AI feature in ClassTrack is QR '
                      'code scanning on the student\'s phone.',
                  color: AppColors.teal,
                ),
                const SizedBox(height: 16),
                for (var i = 0; i < _form.questionCount; i++) ...<Widget>[
                  QuizQuestionEditorCard(
                    questionNumber: i + 1,
                    totalQuestions: _form.questionCount,
                    promptController: _form.promptControllers[i],
                    optionControllers: _form.optionControllers[i],
                    correctIndex: _form.correctIndexes[i],
                    onCorrectIndexChanged: (int value) =>
                        setState(() => _form.correctIndexes[i] = value),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_error != null) ...<Widget>[
                  StateCard(
                    icon: Icons.error_outline,
                    title: 'Quiz not saved',
                    message: _error!,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 16),
                ],
                AppPrimaryButton(
                  label: 'Save quiz',
                  isLoading: isBusy,
                  onPressed: _saveQuiz,
                ),
              ],
            ),
    );
  }
}
