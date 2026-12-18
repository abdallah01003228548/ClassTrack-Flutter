import 'package:classtrack/core/theme/app_theme.dart';
import 'package:classtrack/feature/quiz/data/model/quiz_question_dto.dart';
import 'package:flutter/material.dart';

/// Controller bundle for the 5-question Quiz Builder form.
class QuizBuilderFormState {
  QuizBuilderFormState({
    this.questionCount = 5,
    this.optionCount = 4,
  })  : promptControllers = List<TextEditingController>.generate(
          questionCount,
          (_) => TextEditingController(),
        ),
        optionControllers = List<List<TextEditingController>>.generate(
          questionCount,
          (_) => List<TextEditingController>.generate(
            optionCount,
            (_) => TextEditingController(),
          ),
        ),
        correctIndexes = List<int>.filled(questionCount, 0);

  final int questionCount;
  final int optionCount;
  final List<TextEditingController> promptControllers;
  final List<List<TextEditingController>> optionControllers;
  final List<int> correctIndexes;

  void populate(List<QuizQuestion> questions) {
    for (var i = 0; i < questions.length && i < questionCount; i++) {
      promptControllers[i].text = questions[i].prompt;
      for (var j = 0; j < questions[i].options.length && j < optionCount; j++) {
        optionControllers[i][j].text = questions[i].options[j];
      }
      correctIndexes[i] = questions[i].correctIndex.clamp(0, 3);
    }
  }

  void dispose() {
    for (final controller in promptControllers) {
      controller.dispose();
    }
    for (final options in optionControllers) {
      for (final controller in options) {
        controller.dispose();
      }
    }
  }
}

/// Builds and validates 5 [QuizQuestion] items from form controllers. Returns
/// the error message if any field is incomplete.
({List<QuizQuestion>? questions, String? error}) buildValidatedQuiz({
  required List<TextEditingController> promptControllers,
  required List<List<TextEditingController>> optionControllers,
  required List<int> correctIndexes,
}) {
  final questions = <QuizQuestion>[];
  for (var i = 0; i < promptControllers.length; i++) {
    final prompt = promptControllers[i].text.trim();
    final options = optionControllers[i]
        .map((TextEditingController c) => c.text.trim())
        .toList();
    if (prompt.isEmpty || options.any((String o) => o.isEmpty)) {
      return (
        questions: null,
        error: 'Question ${i + 1} is incomplete. Fill in the question and all 4 options.',
      );
    }
    questions.add(
      QuizQuestion(
        prompt: prompt,
        options: options,
        correctIndex: correctIndexes[i],
      ),
    );
  }
  return (questions: questions, error: null);
}

/// Card for editing one multiple-choice quiz question and its correct option.
class QuizQuestionEditorCard extends StatelessWidget {
  const QuizQuestionEditorCard({
    super.key,
    required this.questionNumber,
    required this.totalQuestions,
    required this.promptController,
    required this.optionControllers,
    required this.correctIndex,
    required this.onCorrectIndexChanged,
  });

  static const List<String> _optionLetters = <String>['A', 'B', 'C', 'D'];

  final int questionNumber;
  final int totalQuestions;
  final TextEditingController promptController;
  final List<TextEditingController> optionControllers;
  final int correctIndex;
  final ValueChanged<int> onCorrectIndexChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Question $questionNumber of $totalQuestions',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: promptController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Question',
                hintText: 'What does setState do?',
              ),
            ),
            const SizedBox(height: 12),
            for (var j = 0; j < optionControllers.length; j++) ...<Widget>[
              TextField(
                controller: optionControllers[j],
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Option ${_optionLetters[j]}',
                ),
              ),
              const SizedBox(height: 12),
            ],
            const Text(
              'Correct answer',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: <Widget>[
                for (var j = 0; j < _optionLetters.length; j++)
                  ChoiceChip(
                    label: Text(_optionLetters[j]),
                    selected: correctIndex == j,
                    onSelected: (_) => onCorrectIndexChanged(j),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
