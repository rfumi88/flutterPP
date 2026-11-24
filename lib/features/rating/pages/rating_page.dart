
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/rating_cubit.dart';
import '../cubit/rating_state.dart';

class RatingPage extends StatelessWidget {
  const RatingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Рейтинг участников'),
        centerTitle: true,
      ),
      body: BlocBuilder<RatingCubit, RatingState>(
        builder: (context, state) {
          if (state.status == RatingStatus.loading ||
              state.status == RatingStatus.initial) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (state.status == RatingStatus.error) {
            return Center(
              child: Text(
                state.message ?? 'Не удалось загрузить рейтинг',
                textAlign: TextAlign.center,
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.emoji_events,
                        size: 55,
                        color: Color(0xFF315D50),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Всего участников: ${state.participantsCount}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        state.currentUserPosition == null
                            ? 'Тебя пока нет в рейтинге'
                            : 'Твоё место: ${state.currentUserPosition}',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Топ участников',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              if (state.rating.isEmpty)
                const Text(
                  'Пока нет участников в рейтинге',
                  textAlign: TextAlign.center,
                ),
              ...state.rating.map((participant) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF315D50),
                      child: Text(
                        participant['position'].toString(),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    title: Text(
                      participant['name']?.toString() ?? 'Участник',
                    ),
                    subtitle: Text(
                      '@${participant['login']}',
                    ),
                    trailing: Text(
                      '${participant['total_points']} балл.',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
