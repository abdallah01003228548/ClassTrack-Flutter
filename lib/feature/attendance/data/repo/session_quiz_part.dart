part of 'session_repo_imp.dart';

Future<void> _saveQuizTemplateImpl(
  FirebaseSessionRepository repo,
  String classId,
  List<QuizQuestion> questions,
) async {
  if (questions.length != quizQuestionCount) {
    throw const AppException('A quiz must have exactly 5 questions.');
  }
  for (final QuizQuestion question in questions) {
    final bool complete = question.prompt.trim().isNotEmpty &&
        question.options.length == 4 &&
        question.options.every((String option) => option.trim().isNotEmpty) &&
        question.correctIndex >= 0 &&
        question.correctIndex < question.options.length;
    if (!complete) {
      throw const AppException(
        'Complete every question, all four options, '
        'and mark the correct answer.',
      );
    }
  }
  try {
    await repo._quizTemplate(classId).set(<String, dynamic>{
      'questions':
          questions.map((QuizQuestion question) => question.toMap()).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  } on FirebaseException catch (error) {
    throw AppException(FirebaseSessionRepository._message(error));
  }
}

Future<List<QuizQuestion>> _loadQuizTemplateImpl(
  FirebaseSessionRepository repo,
  String classId,
) async {
  try {
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await repo._quizTemplate(classId).get();
    final Object? rawQuestions = snapshot.data()?['questions'];
    if (!snapshot.exists || rawQuestions is! List) {
      return const <QuizQuestion>[];
    }
    return rawQuestions
        .whereType<Map<dynamic, dynamic>>()
        .map(
          (Map<dynamic, dynamic> question) =>
              QuizQuestion.fromMap(question.cast<String, dynamic>()),
        )
        .toList();
  } on FirebaseException catch (error) {
    throw AppException(FirebaseSessionRepository._message(error));
  }
}
