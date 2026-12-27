class OrderItem {
  const OrderItem({
    required this.id,
    required this.orderId,
    this.mealId,
    required this.mealName,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
  });

  final String id;
  final String orderId;
  final String? mealId;
  final String mealName;
  final double unitPrice;
  final int quantity;
  final double lineTotal;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'] as String,
      orderId: json['order_id'] as String,
      mealId: json['meal_id'] as String?,
      mealName: (json['meal_name'] ?? '') as String,
      unitPrice: ((json['unit_price'] as num?) ?? 0).toDouble(),
      quantity: ((json['quantity'] as num?) ?? 1).toInt(),
      lineTotal: ((json['line_total'] as num?) ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toInsertJson() => {
        'order_id': orderId,
        'meal_id': mealId,
        'meal_name': mealName,
        'unit_price': unitPrice,
        'quantity': quantity,
        'line_total': lineTotal,
      };
}
