part of 'profile_bloc.dart';

abstract class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

class LoadUserProfileEvent extends ProfileEvent {
  final String uid;

  const LoadUserProfileEvent(this.uid);

  @override
  List<Object?> get props => [uid];
}

class UpdateGenericProfileFieldsEvent extends ProfileEvent {
  final User user;

  const UpdateGenericProfileFieldsEvent(this.user);

  @override
  List<Object?> get props => [user];
}

class SaveParentHomeAddressEvent extends ProfileEvent {
  final String parentId;
  final AddressProfile homeAddress;

  const SaveParentHomeAddressEvent({
    required this.parentId,
    required this.homeAddress,
  });

  @override
  List<Object?> get props => [parentId, homeAddress];
}
