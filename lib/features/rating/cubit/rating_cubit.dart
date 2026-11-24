
import 'package:flutter_bloc/flutter_bloc.dart';

import '../rating_repository.dart';
import 'rating_state.dart';

class RatingCubit extends Cubit<RatingState> {
  final RatingRepository _repository;
  final String token;

  RatingCubit(this._repository, this.token)
      : super(const RatingState());

  Future<void> loadRating() async {
    emit(const RatingState(status: RatingStatus.loading));

    try {
      final result = await _repository.getRating(token);

      final participants = (result['rating'] as List)
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      emit(RatingState(
        status: RatingStatus.loaded,
        participantsCount: result['participants_count'] as int,
        currentUserPosition: result['current_user_position'] as int?,
        rating: participants,
      ));
    } catch (e) {
      emit(RatingState(
        status: RatingStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }
}
