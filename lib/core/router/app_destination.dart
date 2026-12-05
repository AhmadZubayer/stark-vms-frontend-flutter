import 'package:flutter/material.dart';

enum AppDestination {
  overview('/', 'Overview', Icons.home_outlined),
  liveVehicles('/live-vehicles', 'Live vehicles', Icons.location_on_outlined),
  vehicles('/vehicles', 'Vehicles', Icons.directions_car_outlined),
  drivers('/drivers', 'Drivers', Icons.groups_outlined),
  maintenance('/maintenance', 'Maintenance', Icons.build_outlined),
  documents('/documents', 'Documents', Icons.description_outlined),
  notifications('/notifications', 'Alerts', Icons.notifications_none_rounded);

  const AppDestination(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconData icon;

  static const desktop = [
    overview,
    liveVehicles,
    vehicles,
    drivers,
    maintenance,
    documents,
  ];

  static const mobile = [overview, liveVehicles, vehicles, drivers];

  static const more = [maintenance, documents, notifications];

  static AppDestination fromPath(String path) => values.firstWhere(
    (destination) => destination.path == path,
    orElse: () => path.startsWith('/vehicles/') ? vehicles : overview,
  );
}
