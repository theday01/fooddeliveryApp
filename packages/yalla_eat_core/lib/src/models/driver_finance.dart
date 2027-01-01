import '../services/locale_controller.dart';

/// Driver finance summary: earnings = 100% of delivery fees of delivered orders.
class DriverFinance {
  const DriverFinance({
    this.totalEarned = 0,
    this.paidOut = 0,
    this.pendingPayout = 0,
    this.available = 0,
    this.completedDeliveries = 0,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.minPayout = defaultMinPayout,
  });

  static const double defaultMinPayout = 200.0;

  final double totalEarned;
  final double paidOut;
  final double pendingPayout;
  final double available;
  final int completedDeliveries;
  final double ratingAvg;
  final int ratingCount;
  final double minPayout;

  bool get eligible => available >= minPayout && pendingPayout <= 0;
  double get remainingToPayout =>
      (minPayout - available).clamp(0.0, 999999.0).toDouble();

  factory DriverFinance.fromJson(Map<String, dynamic> json) {
    double numOf(dynamic v, double fallback) {
      if (v is num) return v.toDouble();
      return double.tryParse('$v') ?? fallback;
    }

    return DriverFinance(
      totalEarned: numOf(json['total_earned'], 0),
      paidOut: numOf(json['paid_out'], 0),
      pendingPayout: numOf(json['pending_payout'], 0),
      available: numOf(json['available'], 0),
      completedDeliveries: (json['completed_deliveries'] as num?)?.toInt() ?? 0,
      ratingAvg: numOf(json['rating_avg'], 0),
      ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
      minPayout: numOf(json['min_payout'], defaultMinPayout),
    );
  }

  /// Loyalty tier based on completed deliveries.
  String get tierKey {
    if (completedDeliveries >= 100) return 'driver_tier_diamond';
    if (completedDeliveries >= 50) return 'driver_tier_gold';
    if (completedDeliveries >= 20) return 'driver_tier_silver';
    if (completedDeliveries >= 5) return 'driver_tier_bronze';
    return 'driver_tier_starter';
  }

  String get tierLabel => AppStrings.tr(tierKey);

  int get nextTierDeliveries {
    if (completedDeliveries < 5) return 5;
    if (completedDeliveries < 20) return 20;
    if (completedDeliveries < 50) return 50;
    if (completedDeliveries < 100) return 100;
    return 100;
  }

  String get nextTierKey {
    if (completedDeliveries < 5) return 'driver_tier_bronze';
    if (completedDeliveries < 20) return 'driver_tier_silver';
    if (completedDeliveries < 50) return 'driver_tier_gold';
    if (completedDeliveries < 100) return 'driver_tier_diamond';
    return 'driver_tier_diamond';
  }

  String get nextTierLabel => AppStrings.tr(nextTierKey);
}

class DriverPayout {
  const DriverPayout({
    required this.id,
    required this.driverId,
    required this.amount,
    this.status = 'pending',
    this.note = '',
    this.adminNote = '',
    this.requestedAt,
    this.processedAt,
    this.driverName,
    this.driverPhone,
  });

  final String id;
  final String driverId;
  final double amount;
  final String status;
  final String note;
  final String adminNote;
  final DateTime? requestedAt;
  final DateTime? processedAt;
  final String? driverName;
  final String? driverPhone;

  bool get isPending => status == 'pending';
  bool get isPaid => status == 'paid';
  bool get isRejected => status == 'rejected';

  String get statusLabel {
    switch (status) {
      case 'paid':
        return AppStrings.tr('تم التسليم');
      case 'rejected':
        return AppStrings.tr('مرفوض');
      default:
        return AppStrings.tr('قيد المراجعة');
    }
  }

  factory DriverPayout.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'];
    return DriverPayout(
      id: json['id'] as String,
      driverId: json['driver_id'] as String,
      amount: ((json['amount'] as num?) ?? 0).toDouble(),
      status: (json['status'] ?? 'pending') as String,
      note: (json['note'] ?? '') as String,
      adminNote: (json['admin_note'] ?? '') as String,
      requestedAt: json['requested_at'] != null
          ? DateTime.tryParse(json['requested_at'].toString())
          : null,
      processedAt: json['processed_at'] != null
          ? DateTime.tryParse(json['processed_at'].toString())
          : null,
      driverName: profile is Map ? profile['full_name'] as String? : null,
      driverPhone: profile is Map ? profile['phone'] as String? : null,
    );
  }
}
