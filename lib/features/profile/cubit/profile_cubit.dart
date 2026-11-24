
import 'package:flutter_bloc/flutter_bloc.dart';

import '../profile_repository.dart';
import 'profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepository _repository;
  final String token;

  ProfileCubit(
    this._repository,
    this.token,
  ) : super(const ProfileState());

  Future<void> loadProfile() async {
    emit(const ProfileState(
      status: ProfileStatus.loading,
    ));

    try {
      final profile = await _repository.getProfile(token);

      emit(ProfileState(
        status: ProfileStatus.loaded,
        profile: profile,
      ));
    } catch (e) {
      emit(ProfileState(
        status: ProfileStatus.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }
}
