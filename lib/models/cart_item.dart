import 'meal.dart';

class CartItem {
  final Meal meal;
  int quantity;

  CartItem({
    required this.meal,
    required this.quantity,
  });

  double get totalPrice => meal.price * quantity;

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      meal: Meal.fromJson(json['meal']),
      quantity: json['quantity'] ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'product_id': meal.id,
      'name': meal.name,
      'quantity': quantity,
      'price': meal.price,
      'total_price': totalPrice,
    };
  }
}