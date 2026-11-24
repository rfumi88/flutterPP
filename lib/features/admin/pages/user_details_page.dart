
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class UserDetailsPage extends StatelessWidget {
  final String token;
  final int userId;

  const UserDetailsPage({
    super.key,
    required this.token,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AdminCubit(token: token)..loadUserDetails(userId),
      child: UserDetailsView(userId: userId),
    );
  }
}

class UserDetailsView extends StatefulWidget {
  final int userId;

  const UserDetailsView({
    super.key,
    required this.userId,
  });

  @override
  State<UserDetailsView> createState() => _UserDetailsViewState();
}

class _UserDetailsViewState extends State<UserDetailsView> {
  bool _isDeleting = false;
  bool _isChangingRole = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Информация об участнике'),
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

            setState(() {
              _isDeleting = false;
              _isChangingRole = false;
            });
          }

          if (state.status == AdminStatus.success) {
            setState(() {
              _isDeleting = false;
              _isChangingRole = false;
            });
          }
        },
        builder: (context, state) {
          if (state.status == AdminStatus.loading &&
              state.selectedUser == null) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (state.status == AdminStatus.error &&
              state.selectedUser == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.message ??
                        'Не удалось загрузить участника',
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      context
                          .read<AdminCubit>()
                          .loadUserDetails(widget.userId);
                    },
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            );
          }

          final user = state.selectedUser;

          if (user == null) {
            return const Center(
              child: Text('Информация не найдена'),
            );
          }

          final name = user['name']?.toString() ?? 'Без имени';
          final login = user['login']?.toString() ?? '';
          final role = user['role']?.toString() ?? 'participant';
          final points = user['total_points'] ?? 0;

          final answers = user['answers'] is List
              ? user['answers'] as List
              : [];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text('Логин: $login'),
                      Text(
                        'Роль: ${role == 'admin' ? 'Администратор' : 'Участник'}',
                      ),
                      Text('Баллы: $points'),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                'История ответов',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              if (answers.isNotEmpty)
                ...answers.map((answer) {
                  if (answer is! Map) {
                    return const SizedBox.shrink();
                  }

                  final question =
                      answer['question_text']?.toString() ??
                          'Вопрос не найден';

                  final selected =
                      answer['selected_option']?.toString() ?? '-';

                  final correct = answer['is_correct'] == true;

                  final answerPoints = answer['points'] ?? 0;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(question),
                      subtitle: Text(
                        'Ответ: $selected\nБаллы: $answerPoints',
                      ),
                      trailing: Icon(
                        correct
                            ? Icons.check_circle
                            : Icons.cancel,
                        color: correct ? Colors.green : Colors.red,
                      ),
                    ),
                  );
                })
              else
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Участник пока не отвечал на вопросы',
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              const Text(
                'Управление участником',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              DropdownButtonFormField<String>(
                key: ValueKey(role),
                value: role,
                decoration: const InputDecoration(
                  labelText: 'Роль пользователя',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'participant',
                    child: Text('Участник'),
                  ),
                  DropdownMenuItem(
                    value: 'admin',
                    child: Text('Администратор'),
                  ),
                ],
                onChanged: _isChangingRole || _isDeleting
                    ? null
                    : (newRole) {
                        if (newRole == null || newRole == role) {
                          return;
                        }

                        _confirmRoleChange(
                          context,
                          newRole,
                        );
                      },
              ),

              const SizedBox(height: 20),

              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(14),
                ),
                onPressed: _isDeleting || _isChangingRole
                    ? null
                    : _confirmDelete,
                icon: _isDeleting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.delete),
                label: Text(
                  _isDeleting
                      ? 'Удаление...'
                      : 'Удалить участника',
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmRoleChange(
    BuildContext context,
    String newRole,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Изменить роль?'),
        content: Text(
          'Назначить пользователю роль '
          '"${newRole == 'admin' ? 'Администратор' : 'Участник'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Изменить'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isChangingRole = true;
    });

    await context
        .read<AdminCubit>()
        .updateUserRole(widget.userId, newRole);

    if (!mounted) return;

    if (context.read<AdminCubit>().state.status ==
        AdminStatus.error) {
      setState(() {
        _isChangingRole = false;
      });
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить участника?'),
        content: const Text(
          'Вы действительно хотите удалить этого участника? '
          'Если у него есть история ответов, сервер может запретить удаление.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text(
              'Удалить',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isDeleting = true;
    });

    await context
        .read<AdminCubit>()
        .deleteUser(widget.userId);

    if (!mounted) return;

    if (context.read<AdminCubit>().state.status ==
        AdminStatus.success) {
      Navigator.pop(context);
    } else {
      setState(() {
        _isDeleting = false;
      });
    }
  }
}
