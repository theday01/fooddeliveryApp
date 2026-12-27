class DriverLocation {
  const DriverLocation({
    required this.driverId,
    this.orderId,
    required this.latitude,
    required this.longitude,
    this.heading = 0,
    required this.updatedAt,
  });

  final String driverId;
  final String? orderId;
  final double latitude;
  final double longitude;
  final double heading;
  final DateTime updatedAt;

  factory DriverLocation.fromJson(Map<String, dynamic> json) {
    return DriverLocation(
      driverId: json['driver_id'] as String,
      orderId: json['order_id'] as String?,
      latitude: ((json['latitude'] as num?) ?? 33.5731).toDouble(),
      longitude: ((json['longitude'] as num?) ?? -7.5898).toDouble(),
      heading: ((json['heading'] as num?) ?? 0).toDouble(),
      updatedAt: json['updated_at'] != null
          ? (DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}
