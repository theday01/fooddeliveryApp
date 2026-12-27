import 'meal.dart';

class CartItem {
  const CartItem({
    required this.meal,
    required this.quantity,
  });

  final Meal meal;
  final int quantity;

  double get lineTotal => meal.finalPrice * quantity;

  CartItem copyWith({int? quantity}) {
    return CartItem(
      meal: meal,
      quantity: quantity ?? this.quantity,
    );
  }
}
