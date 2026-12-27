class Meal {
  const Meal({
    required this.id,
    required this.restaurantId,
    this.categoryId,
    required this.name,
    required this.description,
    required this.price,
    this.discountPercent = 0,
    this.imageUrl,
    this.prepMinutes = 20,
    this.isAvailable = true,
    this.isFeatured = false,
    this.ratingAvg = 4.7,
    this.ratingCount = 0,
  });

  final String id;
  final String restaurantId;
  final String? categoryId;
  final String name;
  final String description;
  final double price;
  final int discountPercent;
  final String? imageUrl;
  final int prepMinutes;
  final bool isAvailable;
  final bool isFeatured;
  final double ratingAvg;
  final int ratingCount;

  bool get hasDiscount => discountPercent > 0;

  double get finalPrice {
    if (discountPercent <= 0) return price;
    return price * (100 - discountPercent) / 100;
  }

  factory Meal.fromJson(Map<String, dynamic> json) {
    return Meal(
      id: json['id'] as String,
      restaurantId: json['restaurant_id'] as String,
      categoryId: json['category_id'] as String?,
      name: (json['name'] ?? '') as String,
      description: (json['description'] ?? '') as String,
      price: ((json['price'] as num?) ?? 0).toDouble(),
      discountPercent: ((json['discount_percent'] as num?) ?? 0).toInt(),
      imageUrl: json['image_url'] as String?,
      prepMinutes: ((json['prep_minutes'] as num?) ?? 20).toInt(),
      isAvailable: (json['is_available'] as bool?) ?? true,
      isFeatured: (json['is_featured'] as bool?) ?? false,
      ratingAvg: ((json['rating_avg'] as num?) ?? 4.7).toDouble(),
      ratingCount: ((json['rating_count'] as num?) ?? 0).toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'restaurant_id': restaurantId,
        'category_id': categoryId,
        'name': name,
        'description': description,
        'price': price,
        'discount_percent': discountPercent,
        'image_url': imageUrl,
        'prep_minutes': prepMinutes,
        'is_available': isAvailable,
        'is_featured': isFeatured,
      };

  Meal copyWith({
    String? categoryId,
    String? name,
    String? description,
    double? price,
    int? discountPercent,
    String? imageUrl,
    int? prepMinutes,
    bool? isAvailable,
    bool? isFeatured,
    double? ratingAvg,
    int? ratingCount,
  }) {
    return Meal(
      id: id,
      restaurantId: restaurantId,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      discountPercent: discountPercent ?? this.discountPercent,
      imageUrl: imageUrl ?? this.imageUrl,
      prepMinutes: prepMinutes ?? this.prepMinutes,
      isAvailable: isAvailable ?? this.isAvailable,
      isFeatured: isFeatured ?? this.isFeatured,
      ratingAvg: ratingAvg ?? this.ratingAvg,
      ratingCount: ratingCount ?? this.ratingCount,
    );
  }
}
