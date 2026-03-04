import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/ride.dart';
import 'student_snapshot_model.dart';
import 'location_model.dart';

class RideStudentModel extends RideStudent {
  const RideStudentModel({
    required super.studentId,
    required super.guardianIds,
    required super.studentSnapshot,
    required super.studentStatus,
    required super.otpCode,
    super.etaToStudent,
    required super.pickupLocation,
    required super.dropOffLocation,
    required super.pickupAddress,
    required super.dropOffAddress,
    required super.distanceInKm,
    super.pickupTime,
    super.dropOffTime,
    required super.tripDirection,
    required super.payment,
  });

  factory RideStudentModel.fromEntity(RideStudent entity) {
    return RideStudentModel(
      studentId: entity.studentId,
      guardianIds: entity.guardianIds,
      studentSnapshot: entity.studentSnapshot,
      studentStatus: entity.studentStatus,
      otpCode: entity.otpCode,
      etaToStudent: entity.etaToStudent,
      pickupLocation: entity.pickupLocation,
      dropOffLocation: entity.dropOffLocation,
      pickupAddress: entity.pickupAddress,
      dropOffAddress: entity.dropOffAddress,
      distanceInKm: entity.distanceInKm,
      pickupTime: entity.pickupTime,
      dropOffTime: entity.dropOffTime,
      tripDirection: entity.tripDirection,
      payment: entity.payment,
    );
  }

  factory RideStudentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    final paymentMap = Map<String, dynamic>.from(data['payment'] as Map);
    final List<String> parsedGuardianIds = data['guardianIds'] != null
        ? List<String>.from(data['guardianIds'] as List)
        : [];

    return RideStudentModel(
      studentId: doc.id,
      guardianIds: parsedGuardianIds,
      studentSnapshot: StudentSnapshotModel.fromMap(
        data['studentSnapshot'] as Map<String, dynamic>,
      ),
      studentStatus: StudentRideStatus.values.byName(
        data['studentStatus'] as String,
      ),
      otpCode: data['otpCode'] as String,
      etaToStudent: (data['etaToStudent'] as Timestamp?)?.toDate(),
      pickupLocation: LocationModel.fromGeoPoint(
        data['pickupLocation'] as GeoPoint,
      ),
      dropOffLocation: LocationModel.fromGeoPoint(
        data['dropOffLocation'] as GeoPoint,
      ),

      dropOffAddress: (data['dropOffAddress'] as String),
      pickupAddress: (data['pickupAddress'] as String),
      distanceInKm: (data['distanceInKm'] as num).toDouble(),

      pickupTime: (data['pickupTime'] as Timestamp?)?.toDate(),
      dropOffTime: (data['dropOffTime'] as Timestamp?)?.toDate(),
      payment: RidePayment(
        amount: (paymentMap['amount'] as num).toDouble(),
        status: PaymentStatus.values.byName(paymentMap['status'] as String),
        paymentTime: (paymentMap['paymentTime'] as Timestamp?)?.toDate(),
      ),
      tripDirection: TripDirection.values.byName(data['tripType'] as String),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'guardianIds': guardianIds,
      'studentSnapshot': StudentSnapshotModel.toMap(studentSnapshot),
      'studentStatus': studentStatus.name,
      'otpCode': otpCode,
      'etaToStudent': etaToStudent != null
          ? Timestamp.fromDate(etaToStudent!)
          : null,
      'pickupLocation': LocationModel.toGeoPoint(pickupLocation),
      'dropOffLocation': LocationModel.toGeoPoint(dropOffLocation),

      'dropOffAddress': dropOffAddress,
      'pickupAddress': pickupAddress,
      'distanceInKm': distanceInKm,

      'pickupTime': pickupTime != null ? Timestamp.fromDate(pickupTime!) : null,
      'dropOffTime': dropOffTime != null
          ? Timestamp.fromDate(dropOffTime!)
          : null,

      'payment': {'amount': payment.amount, 'status': payment.status.name},
      'tripType': tripDirection.name,
    };
  }
}
