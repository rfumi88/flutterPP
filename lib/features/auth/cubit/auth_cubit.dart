
import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth_state.dart';
import '../auth_repository.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _repository;

  AuthCubit(this._repository) : super(const AuthState());

  // Получаем токен пользователя
  String? get token => _repository.token;

  // Получаем роль пользователя
  String? get role => _repository.role;

  // Проверяем, является ли пользователь администратором
  bool get isAdmin => _repository.isAdmin;

  Future<void> login(String login, String password) async {
    emit(
      const AuthState(
        status: AuthStatus.loading,
        action: AuthAction.login,
      ),
    );

    final error = await _repository.login(login, password);

    if (error != null) {
      emit(
        AuthState(
          status: AuthStatus.error,
          action: AuthAction.login,
          message: error,
        ),
      );
      return;
    }

    emit(
      const AuthState(
        status: AuthStatus.success,
        action: AuthAction.login,
      ),
    );
  }

  Future<void> register(
    String name,
    String login,
    String password,
    String confirmPassword,
  ) async {
    emit(
      const AuthState(
        status: AuthStatus.loading,
        action: AuthAction.register,
      ),
    );

    final error = await _repository.register(
      name,
      login,
      password,
      confirmPassword,
    );

    if (error != null) {
      emit(
        AuthState(
          status: AuthStatus.error,
          action: AuthAction.register,
          message: error,
        ),
      );
      return;
    }

    emit(
      const AuthState(
        status: AuthStatus.success,
        action: AuthAction.register,
        message: 'Регистрация прошла успешно!',
      ),
    );
  }

  // Выход из аккаунта
  void logout() {
    _repository.logout();
    emit(const AuthState());
  }

  
}
