class LivePosition {
  const LivePosition({
    required this.trackerId,
    required this.vehicleId,
    required this.vehicleNumber,
    required this.speedKmh,
    required this.heading,
    required this.online,
    required this.runtimeToday,
    required this.idleToday,
    required this.runtimeTodaySeconds,
    required this.idleTodaySeconds,
    this.vehicleStatus,
    this.driverName,
    this.lat,
    this.lng,
    this.lastUpdate,
  });

  final int trackerId;
  final String vehicleId;
  final String vehicleNumber;
  final String? vehicleStatus;
  final String? driverName;
  final double? lat;
  final double? lng;
  final double speedKmh;
  final int heading;
  final DateTime? lastUpdate;
  final bool online;
  final String runtimeToday;
  final String idleToday;
  final int runtimeTodaySeconds;
  final int idleTodaySeconds;

  bool get hasPosition => lat != null && lng != null;
  double get idlePercent => runtimeTodaySeconds == 0
      ? 0
      : (idleTodaySeconds / runtimeTodaySeconds).clamp(0, 1).toDouble();

  factory LivePosition.fromJson(Map<String, dynamic> json) {
    final vehicleId = json['vehicleId'];
    if (vehicleId is! num && vehicleId is! String) {
      throw const FormatException('Missing vehicle ID');
    }
    final latitude = (json['lat'] as num?)?.toDouble();
    final longitude = (json['lng'] as num?)?.toDouble();
    return LivePosition(
      trackerId: (json['trackerId'] as num).toInt(),
      vehicleId: vehicleId.toString(),
      vehicleNumber: json['vehicleNumber'] as String,
      vehicleStatus: json['vehicleStatus'] as String?,
      driverName: json['driverName'] as String?,
      lat: latitude != null && latitude.isFinite ? latitude : null,
      lng: longitude != null && longitude.isFinite ? longitude : null,
      speedKmh: (json['speedKmh'] as num?)?.toDouble() ?? 0,
      heading: (json['heading'] as num?)?.toInt() ?? 0,
      lastUpdate: json['lastUpdate'] == null
          ? null
          : DateTime.tryParse(json['lastUpdate'] as String),
      online: json['online'] as bool? ?? false,
      runtimeToday: json['runtimeToday'] as String? ?? '00:00:00',
      idleToday: json['idleToday'] as String? ?? '00:00:00',
      runtimeTodaySeconds: (json['runtimeTodaySeconds'] as num?)?.toInt() ?? 0,
      idleTodaySeconds: (json['idleTodaySeconds'] as num?)?.toInt() ?? 0,
    );
  }
}
