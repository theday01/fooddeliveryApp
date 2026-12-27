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
        return 'زبون';
      case UserRole.driver:
        return 'عامل توصيل';
      case UserRole.restaurant:
        return 'صاحب مطعم';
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
    this.ratingAvg = 5.0,
    this.ratingCount = 0,
  });

  final String id;
  final String fullName;
  final String phone;
  final String? email;
  final UserRole role;
  final String? avatarUrl;
  final bool isDriverOnline;
  final double ratingAvg;
  final int ratingCount;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      fullName: (json['full_name'] ?? 'مستخدم') as String,
      phone: (json['phone'] ?? '') as String,
      email: json['email'] as String?,
      role: UserRole.fromString(json['role'] as String?),
      avatarUrl: json['avatar_url'] as String?,
      isDriverOnline: (json['is_driver_online'] as bool?) ?? false,
      ratingAvg: ((json['rating_avg'] as num?) ?? 5.0).toDouble(),
      ratingCount: ((json['rating_count'] as num?) ?? 0).toInt(),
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
        'rating_avg': ratingAvg,
        'rating_count': ratingCount,
      };

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? email,
    UserRole? role,
    String? avatarUrl,
    bool? isDriverOnline,
    double? ratingAvg,
    int? ratingCount,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isDriverOnline: isDriverOnline ?? this.isDriverOnline,
      ratingAvg: ratingAvg ?? this.ratingAvg,
      ratingCount: ratingCount ?? this.ratingCount,
    );
  }
}
