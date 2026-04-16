import 'package:flutter/foundation.dart';
import 'meal.dart';
import 'cart_item.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => _items;

  double get totalAmount {
    return _items.fold(0.0, (sum, item) => sum + item.totalPrice);
  }

  int get itemCount {
    return _items.fold(0, (sum, item) => sum + item.quantity);
  }

  void addItem(Meal meal) {
    final existingIndex = _items.indexWhere((item) => item.meal.id == meal.id);
    if (existingIndex >= 0) {
      _items[existingIndex] = CartItem(
        meal: _items[existingIndex].meal,
        quantity: _items[existingIndex].quantity + 1,
      );
    } else {
      _items.add(CartItem(meal: meal, quantity: 1));
    }
    notifyListeners();
  }

  void removeItem(String mealId) {
    _items.removeWhere((item) => item.meal.id == mealId);
    notifyListeners();
  }

  void updateQuantity(String mealId, int quantity) {
    final index = _items.indexWhere((item) => item.meal.id == mealId);
    if (index >= 0) {
      if (quantity <= 0) {
        _items.removeAt(index);
      } else {
        _items[index] = CartItem(
          meal: _items[index].meal,
          quantity: quantity,
        );
      }
      notifyListeners();
    }
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}