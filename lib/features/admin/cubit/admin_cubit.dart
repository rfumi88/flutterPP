
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api_client.dart';
import 'admin_state.dart';

class AdminCubit extends Cubit<AdminState> {
  final ApiClient _api = ApiClient();
  final String token;

  AdminCubit({required this.token}) : super(const AdminState());

  // ВОПРОСЫ

  Future<void> loadQuestions() async {
    emit(state.copyWith(
      status: AdminStatus.loading,
      clearMessage: true,
    ));

    try {
      final response = await _api.get('/admin/questions', token);

      final dynamic data =
          response['questions'] ?? response['items'] ?? response['data'];

      if (data is! List) {
        throw Exception('Неверный формат списка вопросов');
      }

      final questions = data
          .map((question) => Map<String, dynamic>.from(question as Map))
          .toList();

      emit(state.copyWith(
        status: AdminStatus.success,
        questions: questions,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: AdminStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  Future<void> createQuestion(Map<String, dynamic> question) async {
    try {
      await _api.post('/admin/questions', question, token: token);
      await loadQuestions();
    } catch (e) {
      emit(state.copyWith(
        status: AdminStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  Future<void> updateQuestion(
    int questionId,
    Map<String, dynamic> question,
  ) async {
    try {
      await _api.put('/admin/questions/$questionId', question, token);
      await loadQuestions();
    } catch (e) {
      emit(state.copyWith(
        status: AdminStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  Future<void> deleteQuestion(int questionId) async {
    try {
      await _api.delete('/admin/questions/$questionId', token);
      await loadQuestions();
    } catch (e) {
      emit(state.copyWith(
        status: AdminStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  // QR-ТОЧКИ

  Future<void> loadQRPoints() async {
    emit(state.copyWith(
      status: AdminStatus.loading,
      clearMessage: true,
    ));

    try {
      final response = await _api.get('/admin/qr-points', token);

      final dynamic data =
          response['qr_points'] ?? response['items'] ?? response['data'];

      if (data is! List) {
        throw Exception('Неверный формат списка QR-точек');
      }

      final qrPoints = data
          .map((point) => Map<String, dynamic>.from(point as Map))
          .toList();

      emit(state.copyWith(
        status: AdminStatus.success,
        qrPoints: qrPoints,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: AdminStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  Future<void> createQRPoint(Map<String, dynamic> qrPoint) async {
    try {
      await _api.post('/admin/qr-points', qrPoint, token: token);
      await loadQRPoints();
    } catch (e) {
      emit(state.copyWith(
        status: AdminStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  Future<void> updateQRPoint(
    int qrPointId,
    Map<String, dynamic> qrPoint,
  ) async {
    try {
      await _api.put('/admin/qr-points/$qrPointId', qrPoint, token);
      await loadQRPoints();
    } catch (e) {
      emit(state.copyWith(
        status: AdminStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  Future<void> deleteQRPoint(int qrPointId) async {
    try {
      await _api.delete('/admin/qr-points/$qrPointId', token);
      await loadQRPoints();
    } catch (e) {
      emit(state.copyWith(
        status: AdminStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  // УЧАСТНИКИ

  Future<void> loadUsers() async {
    emit(state.copyWith(
      status: AdminStatus.loading,
      clearMessage: true,
    ));

    try {
      final response = await _api.get('/admin/users', token);

      final dynamic data =
          response['users'] ?? response['items'] ?? response['data'];

      if (data is! List) {
        throw Exception('Неверный формат списка участников');
      }

      final users = data
          .map((user) => Map<String, dynamic>.from(user as Map))
          .toList();

      emit(state.copyWith(
        status: AdminStatus.success,
        users: users,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: AdminStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  // ИНФОРМАЦИЯ ОБ УЧАСТНИКЕ

  Future<void> loadUserDetails(int userId) async {
    emit(state.copyWith(
      status: AdminStatus.loading,
      clearMessage: true,
      clearSelectedUser: true,
    ));

    try {
      final response = await _api.get(
        '/admin/users/$userId',
        token,
      );

      final dynamic data = response['user'] ?? response['data'] ?? response;

      if (data is! Map) {
        throw Exception('Неверный формат данных участника');
      }

      final user = Map<String, dynamic>.from(data);

      emit(state.copyWith(
        status: AdminStatus.success,
        selectedUser: user,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: AdminStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  // ИЗМЕНЕНИЕ РОЛИ

  Future<void> updateUserRole(int userId, String role) async {
    try {
      await _api.patch(
        '/admin/users/$userId/role',
        {'role': role},
        token,
      );

      await loadUsers();

      if (state.status == AdminStatus.error) {
        throw Exception(state.message ?? 'Не удалось обновить список');
      }

      await loadUserDetails(userId);
    } catch (e) {
      emit(state.copyWith(
        status: AdminStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  // УДАЛЕНИЕ УЧАСТНИКА

  Future<void> deleteUser(int userId) async {
    try {
      await _api.delete('/admin/users/$userId', token);
      await loadUsers();
    } catch (e) {
      emit(state.copyWith(
        status: AdminStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }


  // СТАТИСТИКА

  Future<void> loadStatistics() async {
    emit(state.copyWith(
      status: AdminStatus.loading,
      clearMessage: true,
    ));

    try {
      final response = await _api.get('/admin/statistics', token);

      emit(state.copyWith(
        status: AdminStatus.success,
        statistics: response,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: AdminStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

}
