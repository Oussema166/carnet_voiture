import '../logic/mileage_logic.dart';
import '../models/vehicule.dart';

class VehicleProfileDto {
  const VehicleProfileDto({
    required this.id,
    required this.plate,
    required this.name,
    required this.currentMileage,
    required this.pace,
  });

  final String id;
  final String plate;
  final String name;
  final int currentMileage;
  final MileagePace pace;

  factory VehicleProfileDto.fromVehicle(Vehicule vehicle, MileagePace pace) =>
      VehicleProfileDto(
        id: vehicle.id,
        plate: vehicle.immatriculation,
        name: vehicle.nom,
        currentMileage: vehicle.kilometrageActuel,
        pace: pace,
      );

  DateTime? estimateMileageDeadline(
    int targetKm, {
    DateTime? from,
  }) =>
      MileageLogic.estimateThresholdDate(
        currentKm: currentMileage,
        targetKm: targetKm,
        kmPerDay: pace.kmPerDay,
        now: from,
      );
}

abstract class VehicleProviderContract {
  Stream<VehicleProfileDto?> get activeVehicle;
  Future<VehicleProfileDto?> getActiveVehicle();
  Future<void> setActiveVehicle(String vehicleId);
}
