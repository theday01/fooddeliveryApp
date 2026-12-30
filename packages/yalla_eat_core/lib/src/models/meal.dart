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
    this.imageUrls = const [],
    this.searchKeywords = const [],
    this.prepMinutes = 20,
    this.isAvailable = true,
    this.isFeatured = false,
    this.isRamadanMeal = false,
    this.ratingAvg = 0.0,
    this.ratingCount = 0,
    this.createdAt,
  });

  final String id;
  final String restaurantId;
  final String? categoryId;
  final String name;
  final String description;
  final double price;
  final int discountPercent;
  final String? imageUrl;
  final List<String> imageUrls;
  final List<String> searchKeywords;
  final int prepMinutes;
  final bool isAvailable;
  final bool isFeatured;
  final bool isRamadanMeal;
  final double ratingAvg;
  final int ratingCount;
  final DateTime? createdAt;

  bool get hasDiscount => discountPercent > 0;

  double get finalPrice {
    if (discountPercent <= 0) return price;
    return price * (100 - discountPercent) / 100;
  }

  /// All available unique photos for the swipeable gallery.
  List<String> get allImages {
    final result = <String>[];
    for (final url in imageUrls) {
      final clean = url.trim();
      if (clean.isNotEmpty && !result.contains(clean)) {
        result.add(clean);
      }
    }
    if (imageUrl != null &&
        imageUrl!.trim().isNotEmpty &&
        !result.contains(imageUrl!.trim())) {
      result.insert(0, imageUrl!.trim());
    }
    return result;
  }

  String? get primaryImage => allImages.isNotEmpty ? allImages.first : imageUrl;

  factory Meal.fromJson(Map<String, dynamic> json) {
    final rawUrls = json['image_urls'];
    final urls = rawUrls is List
        ? rawUrls
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];

    final rawKeywords = json['search_keywords'];
    final keywords = rawKeywords is List
        ? rawKeywords
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];

    return Meal(
      id: json['id'] as String,
      restaurantId: json['restaurant_id'] as String,
      categoryId: json['category_id'] as String?,
      name: (json['name'] ?? '') as String,
      description: (json['description'] ?? '') as String,
      price: ((json['price'] as num?) ?? 0).toDouble(),
      discountPercent: ((json['discount_percent'] as num?) ?? 0).toInt(),
      imageUrl: json['image_url'] as String?,
      imageUrls: urls,
      searchKeywords: keywords,
      prepMinutes: ((json['prep_minutes'] as num?) ?? 20).toInt(),
      isAvailable: (json['is_available'] as bool?) ?? true,
      isFeatured: (json['is_featured'] as bool?) ?? false,
      isRamadanMeal: (json['is_ramadan_meal'] as bool?) ?? false,
      ratingAvg: ((json['rating_avg'] as num?) ?? 0.0).toDouble(),
      ratingCount: ((json['rating_count'] as num?) ?? 0).toInt(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    final gallery = allImages;
    return {
      'restaurant_id': restaurantId,
      'category_id': categoryId,
      'name': name,
      'description': description,
      'price': price,
      'discount_percent': discountPercent,
      'image_url': gallery.isNotEmpty ? gallery.first : imageUrl,
      'image_urls': gallery,
      'search_keywords': searchKeywords,
      'prep_minutes': prepMinutes,
      'is_available': isAvailable,
      'is_featured': isFeatured,
      'is_ramadan_meal': isRamadanMeal,
    };
  }

  Meal copyWith({
    String? categoryId,
    String? name,
    String? description,
    double? price,
    int? discountPercent,
    String? imageUrl,
    List<String>? imageUrls,
    List<String>? searchKeywords,
    int? prepMinutes,
    bool? isAvailable,
    bool? isFeatured,
    bool? isRamadanMeal,
    double? ratingAvg,
    int? ratingCount,
    DateTime? createdAt,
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
      imageUrls: imageUrls ?? this.imageUrls,
      searchKeywords: searchKeywords ?? this.searchKeywords,
      prepMinutes: prepMinutes ?? this.prepMinutes,
      isAvailable: isAvailable ?? this.isAvailable,
      isFeatured: isFeatured ?? this.isFeatured,
      isRamadanMeal: isRamadanMeal ?? this.isRamadanMeal,
      ratingAvg: ratingAvg ?? this.ratingAvg,
      ratingCount: ratingCount ?? this.ratingCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
