
enum AdminStatus {
  initial,
  loading,
  success,
  error,
}

class AdminState {
  final AdminStatus status;
  final List<Map<String, dynamic>> questions;
  final List<Map<String, dynamic>> qrPoints;
  final List<Map<String, dynamic>> users;
  final Map<String, dynamic>? selectedUser;
  final Map<String, dynamic>? statistics;
  final String? message;

  const AdminState({
    this.status = AdminStatus.initial,
    this.questions = const [],
    this.qrPoints = const [],
    this.users = const [],
    this.selectedUser,
    this.statistics,
    this.message,
  });

  AdminState copyWith({
    AdminStatus? status,
    List<Map<String, dynamic>>? questions,
    List<Map<String, dynamic>>? qrPoints,
    List<Map<String, dynamic>>? users,
    Map<String, dynamic>? selectedUser,
    Map<String, dynamic>? statistics,
    String? message,
    bool clearMessage = false,
    bool clearSelectedUser = false,
    bool clearStatistics = false,
  }) {
    return AdminState(
      status: status ?? this.status,
      questions: questions ?? this.questions,
      qrPoints: qrPoints ?? this.qrPoints,
      users: users ?? this.users,
      selectedUser:
          clearSelectedUser ? null : selectedUser ?? this.selectedUser,
      statistics:
          clearStatistics ? null : statistics ?? this.statistics,
      message: clearMessage ? null : message ?? this.message,
    );
  }
}
