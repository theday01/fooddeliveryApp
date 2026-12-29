class ReferralRecord {
  const ReferralRecord({
    required this.id,
    required this.referrerId,
    required this.referredRestaurantId,
    required this.referralCode,
    required this.status,
    required this.rewardAmount,
    this.restaurantName,
    this.firstOrderId,
    this.rewardedAt,
    this.createdAt,
  });

  final String id;
  final String referrerId;
  final String referredRestaurantId;
  final String referralCode;
  final String status; // 'pending' | 'rewarded'
  final double rewardAmount;
  final String? restaurantName;
  final String? firstOrderId;
  final DateTime? rewardedAt;
  final DateTime? createdAt;

  bool get isRewarded => status == 'rewarded';

  String get arabicStatus =>
      isRewarded ? 'مكتمل (تمت المكافأة)' : 'بانتظار أول مبيعة مُسلَّمة';

  factory ReferralRecord.fromJson(
    Map<String, dynamic> json, {
    String? restaurantName,
  }) {
    return ReferralRecord(
      id: json['id'] as String,
      referrerId: (json['referrer_id'] ?? '') as String,
      referredRestaurantId: (json['referred_restaurant_id'] ?? '') as String,
      referralCode: (json['referral_code'] ?? '') as String,
      status: (json['status'] ?? 'pending') as String,
      rewardAmount: ((json['reward_amount'] as num?) ?? 25.0).toDouble(),
      restaurantName: restaurantName,
      firstOrderId: json['first_order_id'] as String?,
      rewardedAt: json['rewarded_at'] != null
          ? DateTime.tryParse(json['rewarded_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
