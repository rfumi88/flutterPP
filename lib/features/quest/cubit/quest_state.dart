
enum QuestStatus {
  initial,
  loading,
  loaded,
  answering,
  error,
}

class QuestState {
  final QuestStatus status;
  final String? category;
  final List<Map<String, dynamic>> questions;
  final int currentQuestionIndex;
  final String? message;
  final bool? lastAnswerCorrect;
  final int totalPoints;

  const QuestState({
    this.status = QuestStatus.initial,
    this.category,
    this.questions = const [],
    this.currentQuestionIndex = 0,
    this.message,
    this.lastAnswerCorrect,
    this.totalPoints = 0,
  });

  Map<String, dynamic>? get currentQuestion {
    if (questions.isEmpty ||
        currentQuestionIndex >= questions.length) {
      return null;
    }

    return questions[currentQuestionIndex];
  }
}
