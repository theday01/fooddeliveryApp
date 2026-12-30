import '../config/app_config.dart';

class Restaurant {
  const Restaurant({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.description,
    required this.phone,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.imageUrl,
    this.coverUrl,
    this.searchKeywords = const [],
    this.isOpen = true,
    this.deliveryFee = 15.0,
    this.avgPrepMinutes = 25,
    this.ratingAvg = 0.0,
    this.ratingCount = 0,
    this.walletBalance = 0.0,
    this.trialEndsAt,
    this.cancelCount = 0,
    this.isBanned = false,
    this.banReason = '',
    this.businessType = 'مطعم (Restaurant)',
  });

  final String id;
  final String ownerId;
  final String name;
  final String description;
  final String phone;
  final String address;
  final double latitude;
  final double longitude;
  final String? imageUrl;
  final String? coverUrl;
  final List<String> searchKeywords;
  final bool isOpen;
  final double deliveryFee;
  final int avgPrepMinutes;
  final double ratingAvg;
  final int ratingCount;
  final double walletBalance;
  final DateTime? trialEndsAt;
  final int cancelCount;
  final bool isBanned;
  final String banReason;
  final String businessType;

  /// True when the restaurant balance is strictly above the low-balance alert threshold (20 MAD).
  bool get hasSufficientBalance =>
      walletBalance > AppConfig.minRestaurantActiveBalance;

  /// True when the restaurant is still within its 7-day free trial period.
  bool get isInFreeTrial =>
      trialEndsAt != null && trialEndsAt!.isAfter(DateTime.now());

  /// Remaining full/partial days in the free trial (0 if expired).
  int get trialDaysLeft {
    if (!isInFreeTrial) return 0;
    final diff = trialEndsAt!.difference(DateTime.now());
    final days = (diff.inHours / 24.0).ceil();
    return days < 1 ? 1 : days;
  }

  /// True when the restaurant balance covers the exact commission of an order subtotal.
  bool canCoverOrderCommission(
    double mealSubtotal, {
    double commissionPercent = AppConfig.defaultCommissionPercent,
  }) {
    if (isBanned) return false;
    if (isInFreeTrial) return true;
    final required = double.parse(
      (mealSubtotal * commissionPercent / 100.0).toStringAsFixed(2),
    );
    return walletBalance >= required;
  }

  /// True when the store is NOT banned and can still accept orders
  /// (either in 7-day free trial OR has positive wallet balance).
  bool get isAvailableForOrders =>
      !isBanned && (isInFreeTrial || walletBalance > 0);

  /// True when the restaurant owner receives a low-balance warning (<= 20 MAD after trial).
  bool get needsTopUp => !isInFreeTrial && !hasSufficientBalance;

  /// True only when the store is manually open, not banned, and available for orders.
  bool get canAcceptOrders => isOpen && isAvailableForOrders;

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    final rawKeywords = json['search_keywords'];
    final keywords = rawKeywords is List
        ? rawKeywords.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];

    return Restaurant(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      name: (json['name'] ?? '') as String,
      description: (json['description'] ?? '') as String,
      phone: (json['phone'] ?? '') as String,
      address: (json['address'] ?? 'الدار البيضاء') as String,
      latitude: ((json['latitude'] as num?) ?? 33.5731).toDouble(),
      longitude: ((json['longitude'] as num?) ?? -7.5898).toDouble(),
      imageUrl: json['image_url'] as String?,
      coverUrl: json['cover_url'] as String?,
      searchKeywords: keywords,
      isOpen: (json['is_open'] as bool?) ?? true,
      deliveryFee: ((json['delivery_fee'] as num?) ?? 15.0).toDouble(),
      avgPrepMinutes: ((json['avg_prep_minutes'] as num?) ?? 25).toInt(),
      ratingAvg: ((json['rating_avg'] as num?) ?? 0.0).toDouble(),
      ratingCount: ((json['rating_count'] as num?) ?? 0).toInt(),
      walletBalance: ((json['wallet_balance'] as num?) ?? 0.0).toDouble(),
      trialEndsAt: json['trial_ends_at'] != null
          ? DateTime.tryParse(json['trial_ends_at'].toString())
          : null,
      cancelCount: ((json['cancel_count'] as num?) ?? 0).toInt(),
      isBanned: (json['is_banned'] as bool?) ?? false,
      banReason: (json['ban_reason'] ?? '') as String,
      businessType: (json['business_type'] as String?)?.trim().isNotEmpty == true
          ? (json['business_type'] as String).trim()
          : 'مطعم (Restaurant)',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'owner_id': ownerId,
        'name': name,
        'description': description,
        'phone': phone,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'image_url': imageUrl,
        'cover_url': coverUrl,
        'search_keywords': searchKeywords,
        'is_open': isOpen,
        'delivery_fee': deliveryFee,
        'avg_prep_minutes': avgPrepMinutes,
        'rating_avg': ratingAvg,
        'rating_count': ratingCount,
        'wallet_balance': walletBalance,
        if (trialEndsAt != null) 'trial_ends_at': trialEndsAt!.toIso8601String(),
        'cancel_count': cancelCount,
        'is_banned': isBanned,
        'ban_reason': banReason,
        'business_type': businessType,
      };

  Restaurant copyWith({
    String? name,
    String? description,
    String? phone,
    String? address,
    double? latitude,
    double? longitude,
    String? imageUrl,
    String? coverUrl,
    List<String>? searchKeywords,
    bool? isOpen,
    double? deliveryFee,
    int? avgPrepMinutes,
    double? ratingAvg,
    int? ratingCount,
    double? walletBalance,
    DateTime? trialEndsAt,
    int? cancelCount,
    bool? isBanned,
    String? banReason,
    String? businessType,
  }) {
    return Restaurant(
      id: id,
      ownerId: ownerId,
      name: name ?? this.name,
      description: description ?? this.description,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      imageUrl: imageUrl ?? this.imageUrl,
      coverUrl: coverUrl ?? this.coverUrl,
      searchKeywords: searchKeywords ?? this.searchKeywords,
      isOpen: isOpen ?? this.isOpen,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      avgPrepMinutes: avgPrepMinutes ?? this.avgPrepMinutes,
      ratingAvg: ratingAvg ?? this.ratingAvg,
      ratingCount: ratingCount ?? this.ratingCount,
      walletBalance: walletBalance ?? this.walletBalance,
      trialEndsAt: trialEndsAt ?? this.trialEndsAt,
      cancelCount: cancelCount ?? this.cancelCount,
      isBanned: isBanned ?? this.isBanned,
      banReason: banReason ?? this.banReason,
      businessType: businessType ?? this.businessType,
    );
  }
}
