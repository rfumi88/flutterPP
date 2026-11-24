
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../auth/cubit/auth_cubit.dart';
import 'questions_page.dart';
import 'qr_points_page.dart';
import 'users_page.dart';
import 'statistics_page.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  void _openQuestions(BuildContext context) {
    final token = context.read<AuthCubit>().token;

    if (token == null) {
      _showTokenError(context);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QuestionsPage(token: token),
      ),
    );
  }

  void _openQRPoints(BuildContext context) {
    final token = context.read<AuthCubit>().token;

    if (token == null) {
      _showTokenError(context);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QRPointsPage(token: token),
      ),
    );
  }

  void _openUsers(BuildContext context) {
    final token = context.read<AuthCubit>().token;

    if (token == null) {
      _showTokenError(context);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UsersPage(token: token),
      ),
    );
  }

  void _openStatistics(BuildContext context) {
    final token = context.read<AuthCubit>().token;

    if (token == null) {
      _showTokenError(context);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StatisticsPage(token: token),
      ),
    );
  }

  void _showTokenError(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Не найден токен авторизации'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Административная панель'),
        centerTitle: true,
        backgroundColor: const Color(0xFF315D50),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Панель управления',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Выберите раздел для управления приложением.',
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 25),

            _buildAdminCard(
              title: 'Управление вопросами',
              description:
                  'Добавление, редактирование и удаление вопросов',
              icon: Icons.quiz,
              onTap: () => _openQuestions(context),
            ),

            const SizedBox(height: 16),

            _buildAdminCard(
              title: 'Управление QR-точками',
              description: 'Создание и изменение QR-точек квеста',
              icon: Icons.qr_code,
              onTap: () => _openQRPoints(context),
            ),

            const SizedBox(height: 16),

            _buildAdminCard(
              title: 'Участники',
              description: 'Просмотр пользователей и их результатов',
              icon: Icons.people,
              onTap: () => _openUsers(context),
            ),

            const SizedBox(height: 16),

            _buildAdminCard(
              title: 'Статистика',
              description:
                  'Общие показатели, результаты и рейтинг участников',
              icon: Icons.analytics,
              onTap: () => _openStatistics(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminCard({
    required String title,
    required String description,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 55,
                height: 55,
                decoration: BoxDecoration(
                  color: const Color(0xFF315D50)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 30,
                  color: const Color(0xFF315D50),
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.arrow_forward_ios,
                size: 18,
                color: Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
