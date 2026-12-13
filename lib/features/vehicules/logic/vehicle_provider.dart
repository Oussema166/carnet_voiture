import 'dart:async';

import 'package:flutter/foundation.dart';

import '../contracts/vehicle_contract.dart';
import '../data/releve_repository.dart';
import '../data/vehicule_repository.dart';
import 'mileage_logic.dart';
import '../models/vehicule.dart';

class VehicleProvider extends ChangeNotifier
    implements VehicleProviderContract {
  VehicleProvider({VehiculeRepository? vehicles, ReleveRepository? readings})
      : _vehicles = vehicles ?? VehiculeRepository(),
        _readings = readings ?? ReleveRepository();

  final VehiculeRepository _vehicles;
  final ReleveRepository _readings;
  final StreamController<VehicleProfileDto?> _controller =
      StreamController<VehicleProfileDto?>.broadcast();
  VehicleProfileDto? _active;

  @override
  Stream<VehicleProfileDto?> get activeVehicle => _controller.stream;

  Future<void> refresh() async {
    _active = await getActiveVehicle();
    _controller.add(_active);
    notifyListeners();
  }

  @override
  Future<VehicleProfileDto?> getActiveVehicle() async {
    final vehicle = await _vehicles.vehiculeActif();
    if (vehicle == null) return null;
    return _profile(vehicle);
  }

  Future<VehicleProfileDto> _profile(Vehicule vehicle) async {
    final readings = await _readings.historique(vehicle.id);
    final pace = MileageLogic.pace90Days(readings);
    return VehicleProfileDto.fromVehicle(vehicle, pace);
  }

  @override
  Future<void> setActiveVehicle(String vehicleId) async {
    await _vehicles.setVehiculeActif(vehicleId);
    await refresh();
  }

  Future<List<Vehicule>> vehicles({bool includeArchived = false}) =>
      _vehicles.vehicules(inclureArchives: includeArchived);

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }
}
