
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class StatisticsPage extends StatelessWidget {
  final String token;

  const StatisticsPage({
    super.key,
    required this.token,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AdminCubit(token: token)..loadStatistics(),
      child: const StatisticsView(),
    );
  }
}

class StatisticsView extends StatelessWidget {
  const StatisticsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Статистика'),
        actions: [
          IconButton(
            onPressed: () {
              context.read<AdminCubit>().loadStatistics();
            },
            icon: const Icon(Icons.refresh),
            tooltip: 'Обновить',
          ),
        ],
      ),
      body: BlocBuilder<AdminCubit, AdminState>(
        builder: (context, state) {
          if (state.status == AdminStatus.loading &&
              state.statistics == null) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (state.status == AdminStatus.error &&
              state.statistics == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.message ?? 'Не удалось загрузить статистику',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        context.read<AdminCubit>().loadStatistics();
                      },
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            );
          }

          final statistics = state.statistics;

          if (statistics == null) {
            return const Center(
              child: Text('Статистика пока недоступна'),
            );
          }

          final participants =
              statistics['participants_count'] ?? 0;
          final admins = statistics['admins_count'] ?? 0;
          final totalAnswers = statistics['total_answers'] ?? 0;
          final correctAnswers =
              statistics['correct_answers'] ?? 0;
          final incorrectAnswers =
              statistics['incorrect_answers'] ?? 0;
          final correctnessPercent =
              statistics['correctness_percent'] ?? 0;
          final averagePoints =
              statistics['average_points'] ?? 0;

          final categories =
              statistics['categories'] as List? ?? [];

          final topUsers =
              statistics['top_users'] as List? ?? [];

          return RefreshIndicator(
            onRefresh: () {
              return context.read<AdminCubit>().loadStatistics();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Общая статистика',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.35,
                  children: [
                    _StatCard(
                      title: 'Участники',
                      value: '$participants',
                      icon: Icons.people,
                      color: Colors.blue,
                    ),
                    _StatCard(
                      title: 'Администраторы',
                      value: '$admins',
                      icon: Icons.admin_panel_settings,
                      color: Colors.deepPurple,
                    ),
                    _StatCard(
                      title: 'Всего ответов',
                      value: '$totalAnswers',
                      icon: Icons.quiz,
                      color: Colors.orange,
                    ),
                    _StatCard(
                      title: 'Правильные ответы',
                      value: '$correctAnswers',
                      icon: Icons.check_circle,
                      color: Colors.green,
                    ),
                    _StatCard(
                      title: 'Неправильные ответы',
                      value: '$incorrectAnswers',
                      icon: Icons.cancel,
                      color: Colors.red,
                    ),
                    _StatCard(
                      title: 'Правильность',
                      value: '$correctnessPercent%',
                      icon: Icons.percent,
                      color: Colors.teal,
                    ),
                    _StatCard(
                      title: 'Средний балл',
                      value: '$averagePoints',
                      icon: Icons.star,
                      color: Colors.amber,
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                const Text(
                  'Статистика по профессиям',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),

                if (categories.isEmpty)
                  const Text('Категории пока отсутствуют'),

                ...categories.map((category) {
                  final item = Map<String, dynamic>.from(category);

                  final name = item['category_name'] ?? 'Без названия';
                  final answered = item['answered_questions'] ?? 0;
                  final correct = item['correct_answers'] ?? 0;
                  final incorrect = item['incorrect_answers'] ?? 0;
                  final users = item['participants_count'] ?? 0;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name.toString(),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text('Участников: $users'),
                          Text('Всего ответов: $answered'),
                          Text('Правильных: $correct'),
                          Text('Неправильных: $incorrect'),
                        ],
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 20),

                const Text(
                  'Топ-5 участников',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),

                if (topUsers.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Пока нет участников в рейтинге',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),

                ...topUsers.asMap().entries.map((entry) {
                  final index = entry.key;
                  final user =
                      Map<String, dynamic>.from(entry.value);

                  final name = user['name'] ?? 'Без имени';
                  final points = user['total_points'] ?? 0;

                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text('${index + 1}'),
                      ),
                      title: Text(name.toString()),
                      trailing: Text(
                        '$points баллов',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: color,
              size: 30,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
