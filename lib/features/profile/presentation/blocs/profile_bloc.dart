import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:esas_mobile/shared/domain/entities/address_profile.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';

import '../../domain/usecases/get_user_profile_usecase.dart';
import '../../domain/usecases/update_user_profile_usecase.dart';
import '../../domain/usecases/save_home_address_usecase.dart';

part 'profile_event.dart';
part 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final GetUserProfileUseCase _getUserProfileUseCase;
  final UpdateUserProfileUseCase _updateUserProfileUseCase;
  final SaveHomeAddressUseCase _saveHomeAddressUseCase;

  ProfileBloc({
    required GetUserProfileUseCase getUserProfileUseCase,
    required UpdateUserProfileUseCase updateUserProfileUseCase,
    required SaveHomeAddressUseCase saveHomeAddressUseCase,
  }) : _getUserProfileUseCase = getUserProfileUseCase,
       _updateUserProfileUseCase = updateUserProfileUseCase,
       _saveHomeAddressUseCase = saveHomeAddressUseCase,
       super(ProfileInitial()) {
    on<LoadUserProfileEvent>(_onLoadUserProfile);
    on<UpdateGenericProfileFieldsEvent>(_onUpdateGenericProfileFields);
    on<SaveParentHomeAddressEvent>(_onSaveParentHomeAddress);
  }

  Future<void> _onLoadUserProfile(
    LoadUserProfileEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(ProfileLoading());

    final result = await _getUserProfileUseCase(event.uid);

    result.fold(
      (failure) => emit(ProfileError(failure.message)),
      (user) => emit(ProfileLoaded(user)),
    );
  }

  Future<void> _onUpdateGenericProfileFields(
    UpdateGenericProfileFieldsEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(ProfileLoading());

    final result = await _updateUserProfileUseCase(event.user);

    result.fold(
      (failure) => emit(ProfileError(failure.message)),
      (_) => emit(
        const ProfileActionSuccess("Profile fields updated successfully!"),
      ),
    );
  }

  Future<void> _onSaveParentHomeAddress(
    SaveParentHomeAddressEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(ProfileLoading());

    final result = await _saveHomeAddressUseCase(
      parentId: event.parentId,
      homeAddress: event.homeAddress,
    );

    result.fold(
      (failure) => emit(ProfileError(failure.message)),
      (_) => emit(
        const ProfileActionSuccess(
          "Home address saved and propagated down to linked records!",
        ),
      ),
    );
  }
}
