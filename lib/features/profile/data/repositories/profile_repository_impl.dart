import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fpdart/fpdart.dart';

import 'package:esas_mobile/core/errors/failure.dart';

import 'package:esas_mobile/shared/domain/entities/address_profile.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';

import 'package:esas_mobile/shared/data/models/address_profile_model.dart';
import 'package:esas_mobile/shared/data/models/user_model.dart';

import '../../domain/repositories/i_profile_repository.dart';
import '../datasources/profile_remote_data_source.dart';

class ProfileRepositoryImpl implements IProfileRepository {
  final IProfileRemoteDataSource remoteDataSource;

  ProfileRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, User>> getUserProfile(String uid) async {
    try {
      final docSnapshot = await remoteDataSource.getUserProfile(uid);
      final userModel = UserModel.fromFirestore(docSnapshot);
      return Right(userModel);
    } on FirebaseException catch (e) {
      return Left(
        ServerFailure(e.message ?? 'Failed to retrieve user profile data.'),
      );
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateUserProfile(User user) async {
    try {
      final userModel = UserModel(
        id: user.id,
        role: user.role,
        guardianRole: user.guardianRole,
        status: user.status,
        displayName: user.displayName,
        email: user.email,
        phone: user.phone,
        createdAt: user.createdAt,
        vehicleInfo: user.vehicleInfo,
        isAvailable: user.isAvailable,
        activeRideId: user.activeRideId,
        currentLocation: user.currentLocation,
      );

      await remoteDataSource.updateUserProfile(userModel);
      return const Right(unit);
    } on FirebaseException catch (e) {
      return Left(
        ServerFailure(e.message ?? 'Failed to alter user profile fields.'),
      );
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> saveParentHomeAddress({
    required String parentId,
    required AddressProfile homeAddress,
  }) async {
    try {
      final homeAddressModel = AddressProfileModel.fromEntity(homeAddress);

      await remoteDataSource.saveParentHomeAddressAtomic(
        parentId: parentId,
        homeAddressModel: homeAddressModel,
      );

      return const Right(unit);
    } on FirebaseException catch (e) {
      return Left(
        ServerFailure(
          e.message ?? 'Failed to execute multi-path address save routine.',
        ),
      );
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
