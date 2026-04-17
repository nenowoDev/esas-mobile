import 'package:esas_mobile/shared/domain/entities/location.dart';

abstract class DistanceService {
  Future<double> getDistanceInKm(Location origin, Location   destination);
}
