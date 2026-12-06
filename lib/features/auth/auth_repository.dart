
import '../../core/api_client.dart';

class AuthRepository {
  final ApiClient _api = ApiClient();

  String? _token;
  String? _role;

  String? get token => _token;
  String? get role => _role;

  bool get isAdmin => _role == 'admin';

  Future<String?> register(
    String name,
    String login,
    String password,
    String confirmPassword,
  ) async {
    name = name.trim();
    login = login.trim();

    if (name.isEmpty ||
        login.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      return 'Заполните все поля';
    }

    if (password.length < 6) {
      return 'Пароль должен содержать минимум 6 символов';
    }

    if (password != confirmPassword) {
      return 'Пароли не совпадают';
    }

    try {
      await _api.post('/register', {
        'name': name,
        'login': login,
        'password': password,
      });

      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> login(String login, String password) async {
    login = login.trim();

    if (login.isEmpty || password.isEmpty) {
      return 'Заполните все поля';
    }

    try {
      final result = await _api.post('/login', {
        'login': login,
        'password': password,
      });

      _token = result['access_token'] as String?;
      _role = result['role'] as String?;

      if (_token == null) {
        return 'Сервер не вернул токен авторизации';
      }

      if (_role == null) {
        return 'Сервер не вернул роль пользователя';
      }

      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  void logout() {
    _token = null;
    _role = null;
  }
  
}
