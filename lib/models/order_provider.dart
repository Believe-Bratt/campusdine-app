import 'package:flutter/foundation.dart';
import 'order.dart';
import '../services/api_service.dart';
import '../services/database_helper.dart';


/// Provider for managing order state across the app
class OrderProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  List<Order> _orders = [];
  List<Order> _userOrders = [];
  bool _isLoading = false;
  String? _error;
  DateTime? _lastFetchTime;

  // Getters
  List<Order> get orders => _orders;
  List<Order> get userOrders => _userOrders;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Order statistics
  int get pendingOrdersCount => _orders.where((o) => o.status == 'pending').length;
  int get preparingOrdersCount => _orders.where((o) => o.status == 'preparing').length;
  int get readyOrdersCount => _orders.where((o) => o.status == 'ready').length;
  int get completedOrdersCount => _orders.where((o) => o.status == 'completed' || o.status == 'delivered').length;
  int get activeOrdersCount => _orders.where((o) =>
    o.status == 'pending' || o.status == 'preparing' || o.status == 'ready' || o.status == 'out_for_delivery'
  ).length;

  double get totalRevenue => _orders
      .where((o) => o.status == 'completed' || o.status == 'delivered')
      .fold(0.0, (sum, order) => sum + order.totalAmount);

  double get todayRevenue {
    final today = DateTime.now();
    return _orders
        .where((o) =>
          (o.status == 'completed' || o.status == 'delivered') &&
          o.orderTime.year == today.year &&
          o.orderTime.month == today.month &&
          o.orderTime.day == today.day
        )
        .fold(0.0, (sum, order) => sum + order.totalAmount);
  }

  int get todayOrdersCount {
    final today = DateTime.now();
    return _orders
        .where((o) =>
          o.orderTime.year == today.year &&
          o.orderTime.month == today.month &&
          o.orderTime.day == today.day
        )
        .length;
  }

  /// Initialize orders from cache/API with 60s throttling
  Future<void> loadOrders({bool force = false}) async {
    if (!force && _lastFetchTime != null && 
        DateTime.now().difference(_lastFetchTime!).inSeconds < 60) {
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getMyOrders();

      if (response.isSuccess && response.data != null && response.data!.isNotEmpty) {
        final serverOrdersData = response.data!;
        
        // Cache in background
        _dbHelper.saveOrders(serverOrdersData.cast<Map<String, dynamic>>());
        
        final serverOrders = serverOrdersData.map((json) => Order.fromJson(json)).toList();
        final serverIds = serverOrders.map((o) => o.id).toSet();
        final localOnly = _orders.where((o) => !serverIds.contains(o.id)).toList();
        
        _orders = [...serverOrders, ...localOnly];
        _userOrders = _orders;
        _lastFetchTime = DateTime.now();
      } else {
         // Fallback to cache if API returns error or no data
        final cachedData = await _dbHelper.getOrders();
        if (cachedData.isNotEmpty) {
          _userOrders = cachedData.map((map) => Order.fromJson(map)).toList();
          _orders = _userOrders;
          _error = 'Showing offline data';
        }
      }
    } catch (e) {
      // Fallback to cache on exception
      final cachedData = await _dbHelper.getOrders();
      if (cachedData.isNotEmpty) {
        _userOrders = cachedData.map((map) => Order.fromJson(map)).toList();
        _orders = _userOrders;
        _error = 'Showing offline data: $e';
      } else {
        _error = e.toString();
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Load orders for a specific vendor
  Future<void> loadVendorOrders(String vendorId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getVendorOrders();
      
      if (response.isSuccess && response.data != null) {
        final ordersData = response.data!;
        
        // Cache in background
        _dbHelper.saveOrders(ordersData.cast<Map<String, dynamic>>());
        
        _orders = ordersData
            .map((json) => Order.fromJson(json))
            .where((order) => order.vendorId == vendorId)
            .toList();
      } else {
        // Fallback to cache
        final cachedData = await _dbHelper.getOrders(vendorId: vendorId);
        if (cachedData.isNotEmpty) {
          _orders = cachedData.map((map) => Order.fromJson(map)).toList();
          _error = 'Showing offline data';
        } else {
          _orders = [];
        }
      }
    } catch (e) {
       // Fallback to cache
      final cachedData = await _dbHelper.getOrders(vendorId: vendorId);
      if (cachedData.isNotEmpty) {
        _orders = cachedData.map((map) => Order.fromJson(map)).toList();
        _error = 'Showing offline data: $e';
      } else {
        _error = e.toString();
        _orders = [];
      }
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Place a new order
  Future<Order> placeOrder(Order order) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.createOrder(order.toJson());
      
      if (response.isSuccess && response.data != null) {
        final createdOrder = Order.fromJson(response.data!);
        _orders.insert(0, createdOrder);
        _userOrders.insert(0, createdOrder);
        notifyListeners();
        return createdOrder;
      } else {
        throw Exception(response.message.isNotEmpty ? response.message : 'Failed to create order');
      }
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update order status
  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    try {
      final response = await _apiService.updateOrderStatus(orderId, {'status': newStatus});
      
      if (response.isSuccess) {
        final index = _orders.indexWhere((o) => o.id == orderId);
        if (index != -1) {
          _orders[index].updateStatus(newStatus);
          
          // Save completed orders to local cache for history (includes both 'completed' and 'delivered')
          if (newStatus == 'completed' || newStatus == 'delivered') {
            final completedOrders = _orders.where((o) => o.status == 'completed' || o.status == 'delivered').toList();
            await _dbHelper.saveOrders(completedOrders.map((o) => o.toJson()).toList());
          }
          
          notifyListeners();
        }
      } else {
        _error = response.message.isNotEmpty ? response.message : 'Failed to update order status';
        notifyListeners();
        throw Exception(_error);
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  /// Get order by ID
  Order? getOrderById(String orderId) {
    try {
      return _orders.firstWhere((o) => o.id == orderId);
    } catch (e) {
      return null;
    }
  }

  /// Get orders by status
  List<Order> getOrdersByStatus(String status) {
    return _orders.where((o) => o.status == status).toList();
  }

  /// Get active orders (pending, preparing, ready, out_for_delivery)
  List<Order> getActiveOrders() {
    return _orders.where((o) => 
      o.status == 'pending' || 
      o.status == 'preparing' || 
      o.status == 'ready' || 
      o.status == 'out_for_delivery'
    ).toList();
  }

  /// Get completed orders (includes both 'completed' and 'delivered' status)
  List<Order> getCompletedOrders() {
    return _orders.where((o) =>
      o.status == 'completed' ||
      o.status == 'delivered'
    ).toList();
  }

  /// Get orders for delivery partner
  List<Order> getAvailableDeliveryOrders() {
    return _orders.where((o) => o.status == 'ready').toList();
  }

  /// Accept order (for vendor)
  Future<void> acceptOrder(String orderId) async {
    await updateOrderStatus(orderId, 'preparing');
  }

  /// Add an order to local state only (DEPRECATED: Use placeOrder instead)
  void addLocalOrder(Order order) {
    // Only used for immediate UI feedback BEFORE a refresh
    final exists = _orders.any((o) => o.id == order.id);
    if (!exists) {
      _orders.insert(0, order);
      _userOrders.insert(0, order);
      notifyListeners();
    }
  }

  /// Mark order as ready
  Future<void> markOrderReady(String orderId) async {
    await updateOrderStatus(orderId, 'ready');
  }

  /// Mark order as out for delivery
  Future<void> markOrderOutForDelivery(String orderId) async {
    await updateOrderStatus(orderId, 'out_for_delivery');
  }

  /// Complete order
  Future<void> completeOrder(String orderId) async {
    await updateOrderStatus(orderId, 'completed');
  }

  /// Cancel order
  Future<void> cancelOrder(String orderId) async {
    await updateOrderStatus(orderId, 'cancelled');
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Refresh orders
  Future<void> refreshOrders() async {
    await loadOrders();
  }
}
