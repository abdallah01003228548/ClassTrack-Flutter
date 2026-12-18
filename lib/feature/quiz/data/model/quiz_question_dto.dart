/// One multiple-choice question of a Mode 2 (quiz) attendance session.
///
/// A quiz always has exactly five questions, each with four [options].
class QuizQuestion {
  const QuizQuestion({
    required this.prompt,
    required this.options,
    required this.correctIndex,
  });

  final String prompt;

  /// The four answer options shown to the student.
  final List<String> options;

  /// Index into [options] of the correct answer (0–3).
  final int correctIndex;

  QuizQuestion copyWith({
    String? prompt,
    List<String>? options,
    int? correctIndex,
  }) {
    return QuizQuestion(
      prompt: prompt ?? this.prompt,
      options: options ?? this.options,
      correctIndex: correctIndex ?? this.correctIndex,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'prompt': prompt,
      'options': options,
      'correctIndex': correctIndex,
    };
  }

  factory QuizQuestion.fromMap(Map<String, dynamic> map) {
    final Object? rawOptions = map['options'];
    return QuizQuestion(
      prompt: (map['prompt'] as String?) ?? '',
      options: rawOptions is List
          ? rawOptions
              .map((Object? option) => option?.toString() ?? '')
              .toList()
          : const <String>[],
      correctIndex: (map['correctIndex'] as num?)?.toInt() ?? 0,
    );
  }
}
