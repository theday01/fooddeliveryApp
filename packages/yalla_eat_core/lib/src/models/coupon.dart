class Coupon {
  const Coupon({
    required this.id,
    this.restaurantId,
    required this.code,
    required this.discountPercent,
    this.minOrderAmount = 0,
    this.isActive = true,
    this.expiresAt,
  });

  final String id;
  final String? restaurantId;
  final String code;
  final int discountPercent;
  final double minOrderAmount;
  final bool isActive;
  final DateTime? expiresAt;

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  factory Coupon.fromJson(Map<String, dynamic> json) {
    return Coupon(
      id: json['id'] as String,
      restaurantId: json['restaurant_id'] as String?,
      code: ((json['code'] ?? '') as String).toUpperCase(),
      discountPercent: ((json['discount_percent'] as num?) ?? 0).toInt(),
      minOrderAmount: ((json['min_order_amount'] as num?) ?? 0).toDouble(),
      isActive: (json['is_active'] as bool?) ?? true,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
    );
  }
}
