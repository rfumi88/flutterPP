
enum RatingStatus {
  initial,
  loading,
  loaded,
  error,
}

class RatingState {
  final RatingStatus status;
  final int participantsCount;
  final int? currentUserPosition;
  final List<Map<String, dynamic>> rating;
  final String? message;

  const RatingState({
    this.status = RatingStatus.initial,
    this.participantsCount = 0,
    this.currentUserPosition,
    this.rating = const [],
    this.message,
  });
}
