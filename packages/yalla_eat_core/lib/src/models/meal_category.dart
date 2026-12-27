class MealCategory {
  const MealCategory({
    required this.id,
    required this.name,
    required this.iconName,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final String iconName;
  final int sortOrder;

  factory MealCategory.fromJson(Map<String, dynamic> json) {
    return MealCategory(
      id: json['id'] as String,
      name: (json['name'] ?? '') as String,
      iconName: (json['icon_name'] ?? 'restaurant') as String,
      sortOrder: ((json['sort_order'] as num?) ?? 0).toInt(),
    );
  }
}
