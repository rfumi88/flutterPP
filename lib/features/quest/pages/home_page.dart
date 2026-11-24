
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'qr_scanner_page.dart';

import '../../auth/cubit/auth_cubit.dart';

import '../../profile/profile_repository.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../../profile/pages/profile_page.dart';

import '../../rating/rating_repository.dart';
import '../../rating/cubit/rating_cubit.dart';
import '../../rating/pages/rating_page.dart';

import '../../admin/pages/admin_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final authCubit = context.read<AuthCubit>();
    final isAdmin = authCubit.isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Русская сказка 2.0'),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.auto_stories,
                size: 90,
                color: Color(0xFF315D50),
              ),

              const SizedBox(height: 24),

              const Text(
                'Добро пожаловать!',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Готов проверить свои знания?',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 32),

              // Кнопка запуска QR-квеста
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const QrScannerPage(),
                      ),
                    );
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      'Начать квест',
                      style: TextStyle(fontSize: 18),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Кнопка открытия профиля
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    final token = authCubit.token;

                    if (token == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Необходимо войти в аккаунт'),
                        ),
                      );
                      return;
                    }

                    Navigator.push(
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
                    );
                  },
                  icon: const Icon(Icons.person),
                  label: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Мой профиль'),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Кнопка открытия рейтинга
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    final token = authCubit.token;

                    if (token == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Необходимо войти в аккаунт'),
                        ),
                      );
                      return;
                    }

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) {
                          return BlocProvider(
                            create: (context) => RatingCubit(
                              RatingRepository(),
                              token,
                            )..loadRating(),
                            child: const RatingPage(),
                          );
                        },
                      ),
                    );
                  },
                  icon: const Icon(Icons.leaderboard),
                  label: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Рейтинг участников'),
                  ),
                ),
              ),

              // Кнопка администратора
              if (isAdmin) ...[
                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AdminPage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.admin_panel_settings),
                    label: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        'Административная панель',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF315D50),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
