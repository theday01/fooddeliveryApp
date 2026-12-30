import '../services/locale_controller.dart';

enum UserRole {
  customer,
  driver,
  restaurant;

  static UserRole fromString(String? value) {
    switch (value) {
      case 'driver':
        return UserRole.driver;
      case 'restaurant':
        return UserRole.restaurant;
      default:
        return UserRole.customer;
    }
  }

  String get value => name;

  String get arabicLabel {
    switch (this) {
      case UserRole.customer:
        return AppStrings.tr('زبون');
      case UserRole.driver:
        return AppStrings.tr('عامل توصيل');
      case UserRole.restaurant:
        return AppStrings.tr('صاحب مطعم');
    }
  }
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.phone,
    this.email,
    required this.role,
    this.avatarUrl,
    this.isDriverOnline = false,
    this.defaultAddress,
    this.defaultLat,
    this.defaultLng,
    this.ratingAvg = 0.0,
    this.ratingCount = 0,
    this.referralCode = '',
    this.referralCredit = 0.0,
  });

  final String id;
  final String fullName;
  final String phone;
  final String? email;
  final UserRole role;
  final String? avatarUrl;
  final bool isDriverOnline;
  final String? defaultAddress;
  final double? defaultLat;
  final double? defaultLng;
  final double ratingAvg;
  final int ratingCount;
  final String referralCode;
  final double referralCredit;

  bool get hasSavedLocation => defaultLat != null && defaultLng != null;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      fullName: (json['full_name'] ?? AppStrings.tr('مستخدم')) as String,
      phone: (json['phone'] ?? '') as String,
      email: json['email'] as String?,
      role: UserRole.fromString(json['role'] as String?),
      avatarUrl: json['avatar_url'] as String?,
      isDriverOnline: (json['is_driver_online'] as bool?) ?? false,
      defaultAddress: json['default_address'] as String?,
      defaultLat: (json['default_lat'] as num?)?.toDouble(),
      defaultLng: (json['default_lng'] as num?)?.toDouble(),
      ratingAvg: ((json['rating_avg'] as num?) ?? 0.0).toDouble(),
      ratingCount: ((json['rating_count'] as num?) ?? 0).toInt(),
      referralCode: (json['referral_code'] ?? '') as String,
      referralCredit: ((json['referral_credit'] as num?) ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'phone': phone,
        'email': email,
        'role': role.value,
        'avatar_url': avatarUrl,
        'is_driver_online': isDriverOnline,
        'default_address': defaultAddress,
        'default_lat': defaultLat,
        'default_lng': defaultLng,
        'rating_avg': ratingAvg,
        'rating_count': ratingCount,
        'referral_code': referralCode,
        'referral_credit': referralCredit,
      };

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? email,
    UserRole? role,
    String? avatarUrl,
    bool? isDriverOnline,
    String? defaultAddress,
    double? defaultLat,
    double? defaultLng,
    double? ratingAvg,
    int? ratingCount,
    String? referralCode,
    double? referralCredit,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isDriverOnline: isDriverOnline ?? this.isDriverOnline,
      defaultAddress: defaultAddress ?? this.defaultAddress,
      defaultLat: defaultLat ?? this.defaultLat,
      defaultLng: defaultLng ?? this.defaultLng,
      ratingAvg: ratingAvg ?? this.ratingAvg,
      ratingCount: ratingCount ?? this.ratingCount,
      referralCode: referralCode ?? this.referralCode,
      referralCredit: referralCredit ?? this.referralCredit,
    );
  }
}
