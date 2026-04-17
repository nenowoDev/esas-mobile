import 'package:esas_mobile/shared/domain/entities/location.dart';
import '../services/distance_service.dart';

class GetRouteDistance {
  final DistanceService service;

  GetRouteDistance(this.service);

  Future<double> call(Location origin, Location destination) async {
    return await service.getDistanceInKm(origin, destination);
  }
}
