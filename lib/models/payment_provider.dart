import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import 'payment_method.dart';

class PaymentProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  List<PaymentMethod> _paymentMethods = [];
  bool _isLoading = false;
  String? _error;
  PaymentMethod? _selectedPaymentMethod;

  // Getters
  List<PaymentMethod> get paymentMethods => _paymentMethods;
  bool get isLoading => _isLoading;
  String? get error => _error;
  PaymentMethod? get selectedPaymentMethod => _selectedPaymentMethod;
  List<PaymentMethod> get activePaymentMethods => 
      _paymentMethods.where((method) => method.isActive).toList();

  /// Load payment methods from API
  Future<void> loadPaymentMethods() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getPaymentMethods();
      
      if (response.isSuccess && response.data != null) {
        _paymentMethods = response.data!
            .map((json) => PaymentMethod.fromJson(json))
            .toList();
      }
    } catch (e) {
      _error = e.toString();
    }

    // Always ensure there's at least one payment method (Cash on Delivery)
    if (_paymentMethods.isEmpty) {
      _paymentMethods = [
        PaymentMethod(
          id: 'cash-on-delivery',
          name: 'Payment on Delivery',
          code: 'cash',
          description: 'Pay cash when your order arrives',
          isActive: true,
          minimumAmount: 0.0,
          maximumAmount: 10000.0,
          processingFee: 0.0,
          processingFeeType: 'fixed',
          instructions: 'Please have the exact amount ready if possible.',
          logoUrl: '',
          sortOrder: 0,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      ];
    }

    // Auto-select first method if none selected
    if (_selectedPaymentMethod == null && _paymentMethods.isNotEmpty) {
      _selectedPaymentMethod = _paymentMethods.firstWhere(
        (m) => m.isActive, 
        orElse: () => _paymentMethods.first
      );
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Select a payment method
  void selectPaymentMethod(PaymentMethod method) {
    _selectedPaymentMethod = method;
    notifyListeners();
  }

  /// Clear selected payment method
  void clearSelectedPaymentMethod() {
    _selectedPaymentMethod = null;
    notifyListeners();
  }

  /// Get payment method by ID
  PaymentMethod? getPaymentMethodById(String id) {
    try {
      return _paymentMethods.firstWhere((method) => method.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get payment method by code
  PaymentMethod? getPaymentMethodByCode(String code) {
    try {
      return _paymentMethods.firstWhere((method) => method.code == code);
    } catch (e) {
      return null;
    }
  }

  /// Check if amount is valid for selected payment method
  bool isAmountValidForSelectedMethod(double amount) {
    if (_selectedPaymentMethod == null) return false;
    return _selectedPaymentMethod!.isAmountWithinLimits(amount);
  }

  /// Calculate total amount including processing fees
  double calculateTotalWithFees(double baseAmount) {
    if (_selectedPaymentMethod == null) return baseAmount;
    
    final method = _selectedPaymentMethod!;
    double fee = 0.0;
    
    if (method.processingFeeType == 'percentage') {
      fee = baseAmount * (method.processingFee / 100);
    } else {
      fee = method.processingFee;
    }
    
    return baseAmount + fee;
  }

  /// Get formatted fee information for selected method
  String getSelectedMethodFeeInfo(double amount) {
    if (_selectedPaymentMethod == null) return '';
    
    final method = _selectedPaymentMethod!;
    final totalWithFees = calculateTotalWithFees(amount);
    final formattedFee = method.getFormattedProcessingFee();
    
    return '${method.name}: GHS ${amount.toStringAsFixed(2)} + $formattedFee fee = GHS ${totalWithFees.toStringAsFixed(2)}';
  }

  /// Process payment
  Future<Map<String, dynamic>> processPayment({
    required String orderId,
    required double amount,
    required String paymentMethodCode,
    Map<String, dynamic>? additionalData,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final paymentData = {
        'order_id': orderId,
        'amount': amount,
        'payment_method_code': paymentMethodCode,
        'currency': 'GHS',
        if (additionalData != null) ...additionalData,
      };

      final response = await _apiService.processPayment(paymentData);
      
      if (response.isSuccess && response.data != null) {
        return {
          'success': true,
          'payment_id': response.data!['payment_id'],
          'status': response.data!['status'],
          'transaction_ref': response.data!['transaction_ref'],
        };
      } else {
        _error = response.message;
        return {'success': false, 'error': response.message};
      }
    } catch (e) {
      _error = e.toString();
      return {'success': false, 'error': e.toString()};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load admin payment methods
  Future<void> loadAdminPaymentMethods() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getAdminPaymentMethods();
      
      if (response.isSuccess && response.data != null) {
        _paymentMethods = response.data!
            .map((json) => PaymentMethod.fromJson(json))
            .toList();
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Create new payment method (admin)
  Future<bool> createPaymentMethod(Map<String, dynamic> methodData) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.createPaymentMethod(methodData);
      
      if (response.isSuccess) {
        // Reload payment methods to get updated list
        await loadAdminPaymentMethods();
        return true;
      } else {
        _error = response.message;
        return false;
      }
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update payment method (admin)
  Future<bool> updatePaymentMethod(String id, Map<String, dynamic> methodData) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.updatePaymentMethod(id, methodData);
      
      if (response.isSuccess) {
        // Reload payment methods to get updated list
        await loadAdminPaymentMethods();
        return true;
      } else {
        _error = response.message;
        return false;
      }
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Delete payment method (admin)
  Future<bool> deletePaymentMethod(String id) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.deletePaymentMethod(id);
      
      if (response.isSuccess) {
        // Reload payment methods to get updated list
        await loadAdminPaymentMethods();
        return true;
      } else {
        _error = response.message;
        return false;
      }
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Refresh payment methods
  Future<void> refreshPaymentMethods() async {
    await loadPaymentMethods();
  }
}