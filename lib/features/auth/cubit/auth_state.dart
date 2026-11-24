
enum AuthStatus {
  initial,
  loading,
  success,
  error,
}

enum AuthAction {
  login,
  register,
}

class AuthState {
  final AuthStatus status;
  final AuthAction? action;
  final String? message;

  const AuthState({
    this.status = AuthStatus.initial,
    this.action,
    this.message,
  });
}
