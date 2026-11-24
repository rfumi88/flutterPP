
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/admin_cubit.dart';
import '../cubit/admin_state.dart';

class QRPointsPage extends StatelessWidget {
  final String token;

  const QRPointsPage({
    super.key,
    required this.token,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AdminCubit(token: token)..loadQRPoints(),
      child: const QRPointsView(),
    );
  }
}

class QRPointsView extends StatelessWidget {
  const QRPointsView({super.key});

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
        title: const Text('Управление QR-точками'),
      ),
      body: BlocConsumer<AdminCubit, AdminState>(
        listener: (context, state) {
          if (state.status == AdminStatus.error &&
              state.message != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message!)),
            );
          }
        },
        builder: (context, state) {
          if (state.status == AdminStatus.loading &&
              state.qrPoints.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (state.status == AdminStatus.error &&
              state.qrPoints.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.message ?? 'Не удалось загрузить QR-точки',
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      context.read<AdminCubit>().loadQRPoints();
                    },
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            );
          }

          if (state.qrPoints.isEmpty) {
            return const Center(
              child: Text('QR-точек пока нет'),
            );
          }

          return RefreshIndicator(
            onRefresh: () {
              return context.read<AdminCubit>().loadQRPoints();
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: state.qrPoints.length,
              itemBuilder: (context, index) {
                final point = state.qrPoints[index];

                final id = point['id'] as int?;
                final categoryId = point['category_id'] as int?;

                final title = point['title']?.toString() ?? '';
                final code = point['code']?.toString() ?? '';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text(title),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Категория: ${categories[categoryId] ?? 'Неизвестная'}',
                          ),
                          const SizedBox(height: 4),
                          Text('QR-код: $code'),
                        ],
                      ),
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') {
                          _showForm(context, point: point);
                        } else if (value == 'delete' && id != null) {
                          _confirmDelete(context, id);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text('Редактировать'),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Удалить'),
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
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showForm(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showForm(
    BuildContext context, {
    Map<String, dynamic>? point,
  }) {
    showDialog(
      context: context,
      builder: (_) => QRPointFormDialog(point: point),
    );
  }

  void _confirmDelete(BuildContext context, int id) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить QR-точку?'),
        content: const Text(
          'Вы действительно хотите удалить эту QR-точку?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<AdminCubit>().deleteQRPoint(id);
            },
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }
}

class QRPointFormDialog extends StatefulWidget {
  final Map<String, dynamic>? point;

  const QRPointFormDialog({
    super.key,
    this.point,
  });

  @override
  State<QRPointFormDialog> createState() =>
      _QRPointFormDialogState();
}

class _QRPointFormDialogState extends State<QRPointFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _codeController;

  int? _selectedCategory;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _titleController = TextEditingController(
      text: widget.point?['title']?.toString() ?? '',
    );

    _codeController = TextEditingController(
      text: widget.point?['code']?.toString() ?? '',
    );

    _selectedCategory = widget.point?['category_id'] as int?;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _codeController.dispose();
    super.dispose();
  }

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
    return AlertDialog(
      title: Text(
        widget.point == null
            ? 'Добавить QR-точку'
            : 'Редактировать QR-точку',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                value: _selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Категория',
                ),
                items: categories.entries.map((entry) {
                  return DropdownMenuItem<int>(
                    value: entry.key,
                    child: Text(entry.value),
                  );
                }).toList(),
                onChanged: _isSaving
                    ? null
                    : (value) {
                        setState(() {
                          _selectedCategory = value;
                        });
                      },
                validator: (value) {
                  if (value == null) {
                    return 'Выберите категорию';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _titleController,
                enabled: !_isSaving,
                decoration: const InputDecoration(
                  labelText: 'Название точки',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Введите название';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _codeController,
                enabled: !_isSaving,
                decoration: const InputDecoration(
                  labelText: 'QR-код',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Введите QR-код';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving
              ? null
              : () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : const Text('Сохранить'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedCategory == null) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final cubit = context.read<AdminCubit>();

    final data = {
      'category_id': _selectedCategory,
      'title': _titleController.text.trim(),
      'code': _codeController.text.trim(),
    };

    try {
      if (widget.point == null) {
        await cubit.createQRPoint(data);
      } else {
        await cubit.updateQRPoint(
          widget.point!['id'],
          data,
        );
      }

      if (!mounted) return;

      if (cubit.state.status == AdminStatus.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              cubit.state.message ?? 'Не удалось сохранить QR-точку',
            ),
          ),
        );

        setState(() {
          _isSaving = false;
        });
        return;
      }

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка сохранения: $e'),
        ),
      );

      setState(() {
        _isSaving = false;
      });
    }
  }
}
