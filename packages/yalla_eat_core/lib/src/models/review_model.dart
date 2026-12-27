class ReviewModel {
  const ReviewModel({
    required this.id,
    this.orderId,
    required this.reviewerId,
    required this.targetType,
    required this.targetId,
    required this.rating,
    this.comment = '',
    this.isVerified = true,
    required this.createdAt,
    this.reviewerName,
  });

  final String id;
  final String? orderId;
  final String reviewerId;
  final String targetType; // 'restaurant' | 'meal' | 'driver'
  final String targetId;
  final int rating;
  final String comment;
  final bool isVerified;
  final DateTime createdAt;
  final String? reviewerName;

  factory ReviewModel.fromJson(
    Map<String, dynamic> json, {
    String? reviewerName,
  }) {
    return ReviewModel(
      id: json['id'] as String,
      orderId: json['order_id'] as String?,
      reviewerId: json['reviewer_id'] as String,
      targetType: (json['target_type'] ?? 'restaurant') as String,
      targetId: json['target_id'] as String,
      rating: ((json['rating'] as num?) ?? 5).toInt(),
      comment: (json['comment'] ?? '') as String,
      isVerified: (json['is_verified'] as bool?) ?? (json['order_id'] != null),
      createdAt: json['created_at'] != null
          ? (DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now())
          : DateTime.now(),
      reviewerName: reviewerName,
    );
  }
}
