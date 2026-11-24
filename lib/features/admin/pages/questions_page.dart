
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class QuestionsPage extends StatelessWidget {
  final String token;

  const QuestionsPage({
    super.key,
    required this.token,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AdminCubit(token: token)..loadQuestions(),
      child: const QuestionsView(),
    );
  }
}

class QuestionsView extends StatelessWidget {
  const QuestionsView({super.key});

  static const Map<int, String> categories = {
    1: 'Токарь',
    2: 'Фрезеровщик',
    3: 'Шлифовщик',
    4: 'Технолог роботизированного производства',
    5: 'Метрология',
    6: 'Чертежник',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Управление вопросами'),
        backgroundColor: const Color(0xFF315D50),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF315D50),
        foregroundColor: Colors.white,
        onPressed: () => _showQuestionDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Добавить'),
      ),
      body: BlocConsumer<AdminCubit, AdminState>(
        listener: (context, state) {
          if (state.status == AdminStatus.error &&
              state.message != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message!),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state.status == AdminStatus.loading &&
              state.questions.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (state.status == AdminStatus.error &&
              state.questions.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 55,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.message ?? 'Не удалось загрузить вопросы',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        context.read<AdminCubit>().loadQuestions();
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state.questions.isEmpty) {
            return RefreshIndicator(
              onRefresh: () {
                return context.read<AdminCubit>().loadQuestions();
              },
              child: ListView(
                children: const [
                  SizedBox(height: 180),
                  Center(child: Text('Вопросов пока нет')),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () {
              return context.read<AdminCubit>().loadQuestions();
            },
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: state.questions.length,
              itemBuilder: (context, index) {
                final question = state.questions[index];

                final questionId = int.tryParse(
                  question['id'].toString(),
                );

                final categoryId = int.tryParse(
                  question['category_id'].toString(),
                );

                final categoryName =
                    categories[categoryId] ?? 'Неизвестная категория';

                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '$categoryName • Вопрос ${question['question_number'] ?? '—'}',
                                style: const TextStyle(
                                  color: Color(0xFF315D50),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') {
                                  _showQuestionDialog(
                                    context,
                                    question: question,
                                  );
                                } else if (value == 'delete' &&
                                    questionId != null) {
                                  _confirmDelete(context, questionId);
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit),
                                      SizedBox(width: 8),
                                      Text('Редактировать'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                      SizedBox(width: 8),
                                      Text('Удалить'),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          question['question_text']?.toString() ?? '',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text('А: ${question['option_a'] ?? ''}'),
                        Text('Б: ${question['option_b'] ?? ''}'),
                        Text('В: ${question['option_c'] ?? ''}'),
                        Text('Г: ${question['option_d'] ?? ''}'),
                        const SizedBox(height: 10),
                        Text(
                          'Правильный ответ: ${question['correct_option'] ?? '—'}',
                          style: const TextStyle(
                            color: Color(0xFF315D50),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _showQuestionDialog(
    BuildContext context, {
    Map<String, dynamic>? question,
  }) async {
    final isEditing = question != null;

    int selectedCategory =
        int.tryParse(question?['category_id'].toString() ?? '') ?? 1;

    final numberController = TextEditingController(
      text: question?['question_number']?.toString() ?? '',
    );

    final textController = TextEditingController(
      text: question?['question_text']?.toString() ?? '',
    );

    final optionAController = TextEditingController(
      text: question?['option_a']?.toString() ?? '',
    );

    final optionBController = TextEditingController(
      text: question?['option_b']?.toString() ?? '',
    );

    final optionCController = TextEditingController(
      text: question?['option_c']?.toString() ?? '',
    );

    final optionDController = TextEditingController(
      text: question?['option_d']?.toString() ?? '',
    );

    String correctOption =
        question?['correct_option']?.toString() ?? 'А';

    final formKey = GlobalKey<FormState>();

    bool isSaving = false;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                isEditing ? 'Редактировать вопрос' : 'Новый вопрос',
              ),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DropdownButtonFormField<int>(
                          value: selectedCategory,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Категория',
                            border: OutlineInputBorder(),
                          ),
                          items: categories.entries.map((entry) {
                            return DropdownMenuItem<int>(
                              value: entry.key,
                              child: Text(
                                entry.value,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: isSaving
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setDialogState(() {
                                      selectedCategory = value;
                                    });
                                  }
                                },
                        ),
                        const SizedBox(height: 12),
                        _buildInput(
                          numberController,
                          'Номер вопроса (1–5)',
                          number: true,
                          enabled: !isSaving,
                        ),
                        _buildInput(
                          textController,
                          'Текст вопроса',
                          maxLines: 3,
                          enabled: !isSaving,
                        ),
                        _buildInput(
                          optionAController,
                          'Вариант А',
                          enabled: !isSaving,
                        ),
                        _buildInput(
                          optionBController,
                          'Вариант Б',
                          enabled: !isSaving,
                        ),
                        _buildInput(
                          optionCController,
                          'Вариант В',
                          enabled: !isSaving,
                        ),
                        _buildInput(
                          optionDController,
                          'Вариант Г',
                          enabled: !isSaving,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: correctOption,
                          decoration: const InputDecoration(
                            labelText: 'Правильный ответ',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'А',
                              child: Text('А'),
                            ),
                            DropdownMenuItem(
                              value: 'Б',
                              child: Text('Б'),
                            ),
                            DropdownMenuItem(
                              value: 'В',
                              child: Text('В'),
                            ),
                            DropdownMenuItem(
                              value: 'Г',
                              child: Text('Г'),
                            ),
                          ],
                          onChanged: isSaving
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setDialogState(() {
                                      correctOption = value;
                                    });
                                  }
                                },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Отмена'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          if (!formKey.currentState!.validate()) {
                            return;
                          }

                          setDialogState(() {
                            isSaving = true;
                          });

                          Navigator.pop(dialogContext, {
                            'category_id': selectedCategory,
                            'question_number':
                                int.parse(numberController.text.trim()),
                            'question_text': textController.text.trim(),
                            'option_a': optionAController.text.trim(),
                            'option_b': optionBController.text.trim(),
                            'option_c': optionCController.text.trim(),
                            'option_d': optionDController.text.trim(),
                            'correct_option': correctOption,
                          });
                        },
                  child: const Text('Сохранить'),
                ),
              ],
            );
          },
        );
      },
    );

    numberController.dispose();
    textController.dispose();
    optionAController.dispose();
    optionBController.dispose();
    optionCController.dispose();
    optionDController.dispose();

    if (result == null || !context.mounted) {
      return;
    }

    final cubit = context.read<AdminCubit>();

    if (isEditing) {
      final id = int.tryParse(question['id'].toString());

      if (id == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось определить ID вопроса'),
          ),
        );
        return;
      }

      await cubit.updateQuestion(id, result);
    } else {
      await cubit.createQuestion(result);
    }

    if (!context.mounted) return;

    if (cubit.state.status == AdminStatus.error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cubit.state.message ?? 'Не удалось сохранить вопрос',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildInput(
    TextEditingController controller,
    String label, {
    bool number = false,
    int maxLines = 1,
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        maxLines: maxLines,
        keyboardType:
            number ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Заполните поле';
          }

          if (number && int.tryParse(value.trim()) == null) {
            return 'Введите целое число';
          }

          if (label == 'Номер вопроса (1–5)') {
            final numberValue = int.tryParse(value.trim());

            if (numberValue == null ||
                numberValue < 1 ||
                numberValue > 5) {
              return 'Допустимы значения от 1 до 5';
            }
          }

          return null;
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    int questionId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Удалить вопрос?'),
          content: const Text(
            'Вы действительно хотите удалить этот вопрос?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text(
                'Удалить',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await context.read<AdminCubit>().deleteQuestion(questionId);
    }
  }
}
