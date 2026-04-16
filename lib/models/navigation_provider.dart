import 'package:flutter/material.dart';

class NavigationProvider with ChangeNotifier {
  int _selectedIndex = 0;

  int get selectedIndex => _selectedIndex;

  void setIndex(int index) {
    _selectedIndex = index;
    notifyListeners();
  }

  void goToHome() => setIndex(0);
  void goToOrders() => setIndex(1);
  void goToCart() => setIndex(2);
  void goToProfile() => setIndex(3);
}
