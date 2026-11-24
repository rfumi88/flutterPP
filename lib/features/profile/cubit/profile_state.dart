
enum ProfileStatus {
  initial,
  loading,
  loaded,
  error,
}

class ProfileState {
  final ProfileStatus status;
  final Map<String, dynamic>? profile;
  final String? message;

  const ProfileState({
    this.status = ProfileStatus.initial,
    this.profile,
    this.message,
  });
}
