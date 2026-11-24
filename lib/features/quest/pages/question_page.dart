
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'result_page.dart';
import '../cubit/quest_cubit.dart';
import '../cubit/quest_state.dart';

class QuestionPage extends StatefulWidget {
  const QuestionPage({super.key});

  @override
  State<QuestionPage> createState() => _QuestionPageState();
}

class _QuestionPageState extends State<QuestionPage> {
  String? selectedOption;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Прохождение квеста'),
      ),
      body: BlocBuilder<QuestCubit, QuestState>(
        builder: (context, state) {
          if (state.status == QuestStatus.loading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (state.status == QuestStatus.error &&
              state.questions.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  state.message ?? 'Произошла ошибка',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final question = state.currentQuestion;

          if (question == null) {
            return const Center(
              child: Text('Вопросы не найдены'),
            );
          }

          final options = {
            'А': question['option_a'],
            'Б': question['option_b'],
            'В': question['option_c'],
            'Г': question['option_d'],
          };

          final answered = state.lastAnswerCorrect != null;

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  state.category ?? 'Квест',
                  style: Theme.of(context).textTheme.titleLarge,
                ),

                const SizedBox(height: 12),

                Text(
                  'Вопрос ${state.currentQuestionIndex + 1} из ${state.questions.length}',
                ),

                const SizedBox(height: 20),

                Text(
                  question['question_text'].toString(),
                  style: Theme.of(context).textTheme.titleMedium,
                ),

                const SizedBox(height: 20),

                RadioGroup<String>(
                  groupValue: selectedOption,
                  onChanged: (value) {
                    if (answered ||
                        state.status == QuestStatus.answering) {
                      return;
                    }

                    setState(() {
                      selectedOption = value;
                    });
                  },
                  child: Column(
                    children: options.entries.map((option) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: RadioListTile<String>(
                          value: option.key,
                          title: Text(option.value.toString()),
                          enabled: !answered &&
                              state.status != QuestStatus.answering,
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const Spacer(),

                if (state.status == QuestStatus.answering)
                  const Center(
                    child: CircularProgressIndicator(),
                  )
                else if (answered) ...[
                  Text(state.message ?? ''),

                  const SizedBox(height: 12),

                  ElevatedButton(
                    onPressed: () {
                      if (state.currentQuestionIndex ==
                          state.questions.length - 1) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ResultPage(
                              category: state.category ?? 'Квест',
                              totalPoints: state.totalPoints,
                              totalQuestions: state.questions.length,
                            ),
                          ),
                        );
                      } else {
                        setState(() {
                          selectedOption = null;
                        });

                        context.read<QuestCubit>().nextQuestion();
                      }
                    },
                    child: Text(
                      state.currentQuestionIndex ==
                              state.questions.length - 1
                          ? 'Посмотреть результат'
                          : 'Следующий вопрос',
                    ),
                  ),
                ] else ...[
                  if (state.status == QuestStatus.error) ...[
                    Text(
                      state.message ?? 'Не удалось отправить ответ',
                      style: const TextStyle(
                        color: Colors.red,
                      ),
                    ),

                    const SizedBox(height: 12),
                  ],

                  ElevatedButton(
                    onPressed: selectedOption == null
                        ? null
                        : () {
                            context.read<QuestCubit>().submitAnswer(
                                  selectedOption!,
                                );
                          },
                    child: const Text('Ответить'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
