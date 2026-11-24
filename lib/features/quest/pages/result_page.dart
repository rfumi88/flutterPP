
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/cubit/auth_cubit.dart';
import '../../profile/profile_repository.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../../profile/pages/profile_page.dart';

class ResultPage extends StatelessWidget {
  final String category;
  final int totalPoints;
  final int totalQuestions;

  const ResultPage({
    super.key,
    required this.category,
    required this.totalPoints,
    required this.totalQuestions,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.emoji_events,
                size: 100,
                color: Color(0xFF315D50),
              ),
              const SizedBox(height: 24),
              const Text(
                'Квест завершён!',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Профессия: $category',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 12),
              Text(
                'Пройдено вопросов: $totalQuestions',
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 12),
              Text(
                'Всего баллов: $totalPoints',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final token = context.read<AuthCubit>().token;

                    if (token == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Необходимо войти в аккаунт'),
                        ),
                      );
                      return;
                    }

                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (context) {
                          return BlocProvider(
                            create: (context) => ProfileCubit(
                              ProfileRepository(),
                              token,
                            )..loadProfile(),
                            child: const ProfilePage(),
                          );
                        },
                      ),
                      (route) => route.isFirst,
                    );
                  },
                  child: const Text('Вернуться в профиль'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
