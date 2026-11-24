
import 'package:flutter_bloc/flutter_bloc.dart';

import '../quest_repository.dart';
import 'quest_state.dart';

class QuestCubit extends Cubit<QuestState> {
  final QuestRepository _repository;

  QuestCubit(
    this._repository,
  ) : super(const QuestState());

  Future<void> loadQuestions(String code) async {
    emit(const QuestState(
      status: QuestStatus.loading,
    ));

    try {
      final result = await _repository.getQuestions(code);

      final allQuestions = (result['questions'] as List)
          .map((question) => Map<String, dynamic>.from(question))
          .toList();

      // Оставляем только вопросы, на которые ещё не отвечали.
      final unansweredQuestions = allQuestions
          .where((question) => question['is_answered'] == false)
          .toList();

      // Проверяем, есть ли вопросы в этой категории.
      if (allQuestions.isEmpty) {
        emit(const QuestState(
          status: QuestStatus.error,
          message: 'В этой категории пока нет вопросов.',
        ));
        return;
      }

      // Проверяем, не пройдена ли категория полностью.
      if (unansweredQuestions.isEmpty) {
        emit(QuestState(
          status: QuestStatus.error,
          category: result['category'],
          message: 'Ты уже прошёл все вопросы этой профессии!',
        ));
        return;
      }

      emit(QuestState(
        status: QuestStatus.loaded,
        category: result['category'],
        questions: unansweredQuestions,
      ));
    } catch (e) {
      emit(QuestState(
        status: QuestStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  Future<void> submitAnswer(String selectedOption) async {
    final question = state.currentQuestion;

    if (question == null ||
        state.status == QuestStatus.answering ||
        state.lastAnswerCorrect != null) {
      return;
    }

    emit(QuestState(
      status: QuestStatus.answering,
      category: state.category,
      questions: state.questions,
      currentQuestionIndex: state.currentQuestionIndex,
      totalPoints: state.totalPoints,
    ));

    try {
      final result = await _repository.sendAnswer(
        question['id'] as int,
        selectedOption,
      );

      emit(QuestState(
        status: QuestStatus.loaded,
        category: state.category,
        questions: state.questions,
        currentQuestionIndex: state.currentQuestionIndex,
        lastAnswerCorrect: result['is_correct'] as bool,
        totalPoints: result['total_points'] as int,
        message: result['is_correct']
            ? 'Правильно! Ты получил балл.'
            : 'К сожалению, ответ неверный.',
      ));
    } catch (e) {
      emit(QuestState(
        status: QuestStatus.error,
        category: state.category,
        questions: state.questions,
        currentQuestionIndex: state.currentQuestionIndex,
        totalPoints: state.totalPoints,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  void nextQuestion() {
    if (state.currentQuestionIndex < state.questions.length - 1) {
      emit(QuestState(
        status: QuestStatus.loaded,
        category: state.category,
        questions: state.questions,
        currentQuestionIndex: state.currentQuestionIndex + 1,
        totalPoints: state.totalPoints,
        lastAnswerCorrect: null,
        message: null,
      ));
    }
  }
}
