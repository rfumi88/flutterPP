
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';
import 'user_details_page.dart';

class UsersPage extends StatelessWidget {
  final String token;

  const UsersPage({
    super.key,
    required this.token,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AdminCubit(token: token)..loadUsers(),
      child: const UsersView(),
    );
  }
}

class UsersView extends StatelessWidget {
  const UsersView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Участники'),
      ),
      body: BlocConsumer<AdminCubit, AdminState>(
        listener: (context, state) {
          if (state.status == AdminStatus.error &&
              state.message != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message!),
              ),
            );
          }
        },
        builder: (context, state) {
          if (state.status == AdminStatus.loading &&
              state.users.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (state.status == AdminStatus.error &&
              state.users.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      state.message ??
                          'Не удалось загрузить участников',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        context.read<AdminCubit>().loadUsers();
                      },
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state.users.isEmpty) {
            return const Center(
              child: Text('Участников пока нет'),
            );
          }

          return RefreshIndicator(
            onRefresh: () {
              return context.read<AdminCubit>().loadUsers();
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: state.users.length,
              itemBuilder: (context, index) {
                final user = state.users[index];

                final id = int.tryParse(
                  user['id'].toString(),
                );

                final name =
                    user['name']?.toString() ?? 'Без имени';

                final login =
                    user['login']?.toString() ?? '';

                final role =
                    user['role']?.toString() ?? 'participant';

                final points = user['total_points'] ?? 0;
                final answered = user['answered_count'] ?? 0;
                final correct = user['correct_count'] ?? 0;
                final incorrect = user['incorrect_count'] ?? 0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(14),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF315D50),
                      child: Text(
                        name.isNotEmpty
                            ? name[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: Colors.white,
                        ),
                      ),
                    ),
                    title: Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Логин: $login'),
                          Text(
                            'Роль: ${role == 'admin' ? 'Администратор' : 'Участник'}',
                          ),
                          const SizedBox(height: 6),
                          Text('Баллы: $points'),
                          Text('Отвечено вопросов: $answered'),
                          Text('Правильных: $correct'),
                          Text('Неправильных: $incorrect'),
                        ],
                      ),
                    ),
                    trailing: id == null
                        ? null
                        : const Icon(
                            Icons.arrow_forward_ios,
                            size: 18,
                          ),
                    onTap: id == null
                        ? null
                        : () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => UserDetailsPage(
                                  token: context
                                      .read<AdminCubit>()
                                      .token,
                                  userId: id,
                                ),
                              ),
                            );

                            if (!context.mounted) return;

                            context.read<AdminCubit>().loadUsers();
                          },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
