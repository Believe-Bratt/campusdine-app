import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/api_response.dart';
import 'package:flutter/material.dart';
import 'connectivity_service.dart';
import 'cache_service.dart';

class ApiService {
  static const String baseUrl = 'https://9fbf-102-208-20-10.ngrok-free.app/v1';

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  String? _token;

  final ConnectivityService _connectivityService = ConnectivityService();
  final CacheService _cacheService = CacheService();

  void setToken(String token) {
    print('ApiService: Token set');
    _token = token;
  }

  void clearToken() {
    print('ApiService: Token cleared');
    _token = null;
  }

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'ngrok-skip-browser-warning': 'true',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  // ============ BASE HTTP METHODS ============

  Future<ApiResponse<T>> get<T>(
    String endpoint, {
    T Function(Object? json)? fromJsonT,
  }) async {
    print('HTTP GET: $baseUrl$endpoint');
    try {
      final response = await http
          .get(Uri.parse('$baseUrl$endpoint'), headers: _headers)
          .timeout(const Duration(seconds: 15));
      print('HTTP GET Response: ${response.statusCode}');
      print('Response body: ${response.body}');
      return _handleResponse<T>(response, fromJsonT);
    } catch (e) {
      print('HTTP GET Error: $e');
      return ApiResponse<T>(status: 'error', message: e.toString());
    }
  }

  Future<ApiResponse<T>> post<T>(
    String endpoint,
    Map<String, dynamic> body, {
    T Function(Object? json)? fromJsonT,
  }) async {
    print('HTTP POST: $baseUrl$endpoint');
    print('Request body: $body');
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl$endpoint'),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
      print('HTTP POST Response: ${response.statusCode}');
      print('Response body: ${response.body}');
      return _handleResponse<T>(response, fromJsonT);
    } catch (e) {
      print('HTTP POST Error: $e');
      return ApiResponse<T>(status: 'error', message: e.toString());
    }
  }

  Future<ApiResponse<T>> put<T>(
    String endpoint,
    Map<String, dynamic> body, {
    T Function(Object? json)? fromJsonT,
  }) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl$endpoint'),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
      return _handleResponse<T>(response, fromJsonT);
    } catch (e) {
      return ApiResponse<T>(status: 'error', message: e.toString());
    }
  }

  Future<ApiResponse<T>> patch<T>(
    String endpoint,
    Map<String, dynamic> body, {
    T Function(Object? json)? fromJsonT,
  }) async {
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl$endpoint'),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
      return _handleResponse<T>(response, fromJsonT);
    } catch (e) {
      return ApiResponse<T>(status: 'error', message: e.toString());
    }
  }

  Future<ApiResponse<T>> delete<T>(
    String endpoint, {
    T Function(Object? json)? fromJsonT,
  }) async {
    print('HTTP DELETE: $baseUrl$endpoint');
    try {
      final response = await http
          .delete(Uri.parse('$baseUrl$endpoint'), headers: _headers)
          .timeout(const Duration(seconds: 15));
      print('HTTP DELETE Response: ${response.statusCode}');
      return _handleResponse<T>(response, fromJsonT);
    } catch (e) {
      print('HTTP DELETE Error: $e');
      return ApiResponse<T>(status: 'error', message: e.toString());
    }
  }

  Future<ApiResponse<T>> multipartRequest<T>(
    String endpoint,
    String method,
    Map<String, String> fields, {
    String? filePath,
    String fileKey = 'image',
    T Function(Object? json)? fromJsonT,
  }) async {
    print('HTTP MULTIPART $method: $baseUrl$endpoint');
    print('Fields: $fields');
    if (filePath != null) print('File: $filePath');

    try {
      final request = http.MultipartRequest(
        method,
        Uri.parse('$baseUrl$endpoint'),
      );
      request.headers.addAll(_headers);

      // Multipart requests should NOT have Content-Type: application/json
      // The http package sets the correct boundary automatically
      request.headers.remove('Content-Type');

      request.fields.addAll(fields);

      if (filePath != null && filePath.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath(fileKey, filePath));
      }

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );
      final response = await http.Response.fromStream(streamedResponse);

      print('HTTP MULTIPART Response: ${response.statusCode}');
      print('Response body: ${response.body}');

      return _handleResponse<T>(response, fromJsonT);
    } catch (e) {
      print('HTTP MULTIPART Error: $e');
      return ApiResponse<T>(status: 'error', message: e.toString());
    }
  }

  ApiResponse<T> _handleResponse<T>(
    http.Response response,
    T Function(Object? json)? fromJsonT,
  ) {
    print('API Response Status: ${response.statusCode}');
    print('API Response Body: ${response.body}');

    // Check if response is HTML (indicates an error page)
    if (response.body.startsWith('<')) {
      int maxLength = response.body.length > 200 ? 200 : response.body.length;
      print('HTML Response detected: ${response.body.substring(0, maxLength)}');
      return ApiResponse<T>(
        status: 'error',
        message: 'Server error: ${response.body.substring(0, maxLength)}',
      );
    }

    try {
      final responseBody = response.body.trim();
      if (responseBody.isEmpty) {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return ApiResponse<T>(
            status: 'success',
            message: 'Success',
            data: fromJsonT != null ? fromJsonT({}) : null,
          );
        }
        print('Empty response body received');
        return ApiResponse<T>(
          status: 'error',
          message: 'Empty response from server',
        );
      }

      final dynamic decodedJson = jsonDecode(responseBody);
      print('Successfully decoded JSON: $decodedJson');

      Map<String, dynamic> jsonMap;
      if (decodedJson is Map<String, dynamic>) {
        jsonMap = decodedJson;
      } else if (decodedJson is List) {
        jsonMap = {'data': decodedJson, 'status': 'success'};
      } else {
        jsonMap = {'data': decodedJson, 'status': 'success'};
      }

      // If HTTP status is success but JSON doesn't have status, inject it
      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (!jsonMap.containsKey('status')) {
          jsonMap['status'] = 'success';
        }
      }

      return ApiResponse<T>.fromJson(jsonMap, fromJsonT);
    } catch (e) {
      print('JSON decode error: $e');
      return ApiResponse<T>(
        status: 'error',
        message: 'JSON decode error: ${e.toString()}',
      );
    }
  }

  // ============ AUTH APIs ============

  Future<ApiResponse<Map<String, dynamic>>> login(
    String email,
    String password,
  ) async {
    print('API Service: Attempting login for email: $email');
    final result = await post<Map<String, dynamic>>('/auth/login', {
      'email': email,
      'password': password,
    }, fromJsonT: (json) => json is Map<String, dynamic> ? json : {});
    print(
      'API Service: Login result - status: ${result.status}, message: ${result.message}',
    );
    return result;
  }

  Future<ApiResponse<Map<String, dynamic>>> register(
    Map<String, dynamic> userData,
  ) async {
    print(
      'API Service: Attempting registration for email: ${userData['email']}',
    );
    final result = await post<Map<String, dynamic>>(
      '/auth/register',
      userData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
    print(
      'API Service: Registration result - status: ${result.status}, message: ${result.message}',
    );
    return result;
  }

  Future<ApiResponse<Map<String, dynamic>>> checkAuth() async {
    return get<Map<String, dynamic>>(
      '/auth/check',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> logout() async {
    print('API Service: Attempting logout');
    final result = await post<Map<String, dynamic>>(
      '/auth/logout',
      {},
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
    print(
      'API Service: Logout result - status: ${result.status}, message: ${result.message}',
    );
    return result;
  }

  /// Check if the current token is valid
  Future<bool> isTokenValid() async {
    if (_token == null) {
      print('No token present');
      return false;
    }

    try {
      print('Checking token validity');
      final response = await get<Map<String, dynamic>>(
        '/auth/check', // This would be a simple endpoint to check token validity
        fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
      );

      print('Token check response: status=${response.status}');
      return response.isSuccess;
    } catch (e) {
      print('Token validation failed: $e');
      return false;
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> forgotPassword(String email) async {
    return post<Map<String, dynamic>>(
      '/auth/forgot-password',
      {'email': email},
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> resetPassword(
    String token,
    String newPassword,
  ) async {
    return post<Map<String, dynamic>>(
      '/auth/reset-password',
      {'token': token, 'new_password': newPassword},
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> updateProfile(
    Map<String, dynamic> data,
  ) async {
    print('API Service: Updating profile with: $data');
    return put<Map<String, dynamic>>(
      '/auth/profile',
      data,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    print('API Service: Changing password');
    return post<Map<String, dynamic>>(
      '/auth/change-password',
      {'current_password': currentPassword, 'new_password': newPassword},
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> deleteAccount() async {
    print('API Service: Deleting account');
    return delete<Map<String, dynamic>>(
      '/auth/account',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> getProfile() async {
    return get<Map<String, dynamic>>(
      '/users/me',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  // ============ USER APIs ============

  Future<ApiResponse<Map<String, dynamic>>> updateUser(
    Map<String, dynamic> userData,
  ) async {
    return put<Map<String, dynamic>>(
      '/users/update',
      userData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> switchRole(
    Map<String, dynamic> roleData,
  ) async {
    return post<Map<String, dynamic>>(
      '/users/switch-role',
      roleData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  // ============ VENDOR APIs ============

  Future<ApiResponse<List<dynamic>>> getVendors() async {
    print('getVendors called');
    print('Token present: ${_token != null}');

    // Check if we have a token before making the API call
    if (_token == null) {
      print(
        'No authentication token available, returning cached data or empty list',
      );
      final cached = await _cacheService.getVendors();
      if (cached != null) {
        print('Found cached vendors: ${cached.length}');
        return ApiResponse<List<dynamic>>(
          status: 'success',
          message: 'Loaded from cache (no auth)',
          data: cached,
        );
      } else {
        print('No cached data and no auth token, returning empty list');
        return ApiResponse<List<dynamic>>(
          status: 'error',
          message: 'Authentication required. Please log in.',
          data: [],
        );
      }
    }

    final isOnline = await _connectivityService.isOnline();
    print('isOnline: $isOnline');

    if (isOnline) {
      try {
        print('Making API call to /vendors with token');
        final response = await get<List<dynamic>>(
          '/vendors',
          fromJsonT: (json) => json is List ? json : [],
        );
        print(
          'API response: status=${response.status}, dataLength=${response.data?.length ?? 0}',
        );

        if (response.isSuccess &&
            response.data != null &&
            response.data!.isNotEmpty) {
          print('Saving vendors to cache');
          await _cacheService.saveVendors(response.data!);
          return response;
        } else if (response.isSuccess &&
            (response.data == null || response.data!.isEmpty)) {
          print('API returned empty vendor list, trying cache');
          // Try cache first
          final cached = await _cacheService.getVendors();
          if (cached != null && cached.isNotEmpty) {
            return ApiResponse<List<dynamic>>(
              status: 'success',
              message: 'Loaded from cache (API empty)',
              data: cached,
            );
          }
          return ApiResponse<List<dynamic>>(
            status: 'success',
            message: 'No vendors found',
            data: [],
          );
        } else if (response.status == 'error' &&
            (response.message.contains('Unauthorized') ?? false)) {
          print('Unauthorized access - token may be expired');
          // Try to get cached data as fallback
          final cached = await _cacheService.getVendors();
          if (cached != null) {
            print('Returning cached vendors due to auth error');
            return ApiResponse<List<dynamic>>(
              status: 'success',
              message: 'Loaded from cache (auth error)',
              data: cached,
            );
          }
        }
      } catch (e) {
        print('API call failed: $e');
        // API failed, try cache
      }
    }

    print('Trying to load from cache');
    final cached = await _cacheService.getVendors();
    if (cached != null) {
      print('Found cached vendors: ${cached.length}');
      return ApiResponse<List<dynamic>>(
        status: 'success',
        message: 'Loaded from cache',
        data: cached,
      );
    }

    print('No cached data available');

    return ApiResponse<List<dynamic>>(
      status: 'error',
      message: 'No data available offline',
      data: [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> getVendorById(String id) async {
    final isOnline = await _connectivityService.isOnline();

    if (isOnline) {
      try {
        final response = await get<Map<String, dynamic>>(
          '/vendors/$id',
          fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
        );

        if (response.isSuccess && response.data != null) {
          await _cacheService.saveVendor(id, response.data!);
          return response;
        }
      } catch (e) {
        // API failed, try cache
      }
    }

    final cached = await _cacheService.getVendor(id);
    if (cached != null) {
      return ApiResponse<Map<String, dynamic>>(
        status: 'success',
        message: 'Loaded from cache',
        data: cached,
      );
    }

    return ApiResponse<Map<String, dynamic>>(
      status: 'error',
      message: 'Vendor not found in cache. Please connect to the internet.',
      data: {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> getVendorMenu(String id) async {
    return get<Map<String, dynamic>>(
      '/vendors/$id/menu',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<List<dynamic>>> getNearbyVendors(
    double latitude,
    double longitude,
  ) async {
    return get<List<dynamic>>(
      '/vendors/nearby?lat=$latitude&lng=$longitude',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<List<dynamic>>> searchVendors(String query) async {
    return get<List<dynamic>>(
      '/vendors/search?q=$query',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> registerVendor(
    Map<String, dynamic> vendorData,
  ) async {
    return post<Map<String, dynamic>>(
      '/vendors/register',
      vendorData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> updateVendor(
    Map<String, dynamic> vendorData,
  ) async {
    return put<Map<String, dynamic>>(
      '/vendors/update',
      vendorData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<List<dynamic>>> getVendorProducts(String vendorId) async {
    return get<List<dynamic>>(
      '/vendors/$vendorId/products',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> getVendorDashboardStats() async {
    return get<Map<String, dynamic>>(
      '/vendors/dashboard/stats',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<List<dynamic>>> getVendorOrders() async {
    return get<List<dynamic>>(
      '/vendors/orders',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  // ============ PRODUCT APIs ============

  Future<ApiResponse<List<dynamic>>> getProducts({String? vendorId}) async {
    String endpoint = '/products';
    if (vendorId != null) {
      endpoint += '?vendor_id=$vendorId';
    }
    return get<List<dynamic>>(
      endpoint,
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> getProductById(String id) async {
    return get<Map<String, dynamic>>(
      '/products/$id',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<List<dynamic>>> getCategories() async {
    final isOnline = await _connectivityService.isOnline();
    if (isOnline) {
      try {
        final response = await get<List<dynamic>>(
          '/categories',
          fromJsonT: (json) => json is List ? json : [],
        );
        if (response.isSuccess && response.data != null) {
          await _cacheService.saveCategories(response.data!);
          return response;
        }
      } catch (e) {
        debugPrint('API Error: getCategories: $e');
      }
    }

    final cached = await _cacheService.getCategories();
    if (cached != null) {
      return ApiResponse<List<dynamic>>(
        status: 'success',
        message: 'Loaded from cache',
        data: cached,
      );
    }

    return ApiResponse<List<dynamic>>(
      status: 'error',
      message: 'No categories available',
      data: [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> createProduct(
    Map<String, dynamic> productData, {
    String? imagePath,
  }) async {
    // Convert all fields to strings for MultipartRequest
    final Map<String, String> fields = productData.map(
      (key, value) => MapEntry(key, value.toString()),
    );

    return multipartRequest<Map<String, dynamic>>(
      '/products',
      'POST',
      fields,
      filePath: imagePath,
      fileKey: 'image',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> updateProduct(
    String id,
    Map<String, dynamic> productData, {
    String? imagePath,
  }) async {
    // Convert all fields to strings for MultipartRequest
    final Map<String, String> fields = productData.map(
      (key, value) => MapEntry(key, value.toString()),
    );

    return multipartRequest<Map<String, dynamic>>(
      '/products/$id',
      'POST', // Most PHP backends prefer POST for multipart even for updates
      {...fields, '_method': 'PUT'}, // Tunneling PUT through POST
      filePath: imagePath,
      fileKey: 'image',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> deleteProduct(String id) async {
    return delete<Map<String, dynamic>>(
      '/products/$id',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  // ============ CART APIs ============

  Future<ApiResponse<Map<String, dynamic>>> getCart() async {
    return get<Map<String, dynamic>>(
      '/cart',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> addToCart(
    Map<String, dynamic> cartItemData,
  ) async {
    return post<Map<String, dynamic>>(
      '/cart/items',
      cartItemData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> updateCartItem(
    String id,
    Map<String, dynamic> quantityData,
  ) async {
    return put<Map<String, dynamic>>(
      '/cart/items/$id',
      quantityData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> removeFromCart(String id) async {
    return delete<Map<String, dynamic>>(
      '/cart/items/$id',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> clearCart() async {
    return delete<Map<String, dynamic>>(
      '/cart',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> createOrder(
    Map<String, dynamic> orderData,
  ) async {
    return post<Map<String, dynamic>>(
      '/orders',
      orderData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<List<dynamic>>> getMyOrders() async {
    final isOnline = await _connectivityService.isOnline();

    if (isOnline) {
      try {
        final response = await get<List<dynamic>>(
          '/orders',
          fromJsonT: (json) => json is List ? json : [],
        );

        if (response.isSuccess && response.data != null) {
          await _cacheService.saveOrders(response.data!);
          return response;
        }
      } catch (e) {
        // API failed, try cache
      }
    }

    final cached = await _cacheService.getOrders();
    if (cached != null) {
      return ApiResponse<List<dynamic>>(
        status: 'success',
        message: 'Loaded from cache',
        data: cached,
      );
    }

    return ApiResponse<List<dynamic>>(
      status: 'error',
      message: 'No cached data available. Please connect to the internet.',
      data: [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> getOrderById(String id) async {
    return get<Map<String, dynamic>>(
      '/orders/$id',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> cancelOrder(String id) async {
    return put<Map<String, dynamic>>(
      '/orders/$id/cancel',
      {},
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> rateOrder(
    String id,
    Map<String, dynamic> ratingData,
  ) async {
    return put<Map<String, dynamic>>(
      '/orders/$id/rate',
      ratingData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> updateOrderStatus(
    String id,
    Map<String, dynamic> statusData,
  ) async {
    return put<Map<String, dynamic>>(
      '/orders/$id/status',
      statusData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  // ============ DELIVERY TRACKING APIs ============

  Future<ApiResponse<Map<String, dynamic>>> getDeliveryStatus(
    String orderId,
  ) async {
    return get<Map<String, dynamic>>(
      '/deliveries/$orderId',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> getDeliveryLocation(
    String orderId,
  ) async {
    return get<Map<String, dynamic>>(
      '/deliveries/$orderId/location',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> updateDeliveryLocation(
    String orderId,
    double lat,
    double lng,
  ) async {
    return post<Map<String, dynamic>>(
      '/deliveries/$orderId/location',
      {
        'latitude': lat,
        'longitude': lng,
        'timestamp': DateTime.now().toIso8601String(),
      },
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<List<dynamic>>> getAvailableDeliveries() async {
    return get<List<dynamic>>(
      '/deliveries/available',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<List<dynamic>>> getMyDeliveries() async {
    return get<List<dynamic>>(
      '/deliveries/my',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> assignDeliveryPartner(
    String orderId,
    String partnerId,
  ) async {
    return post<Map<String, dynamic>>(
      '/deliveries/assign',
      {'order_id': orderId, 'delivery_partner_id': partnerId},
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> acceptDelivery(
    String orderId,
  ) async {
    return post<Map<String, dynamic>>(
      '/deliveries/accept',
      {'order_id': orderId},
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> pickupDelivery(
    String orderId,
  ) async {
    return post<Map<String, dynamic>>(
      '/deliveries/pickup',
      {'order_id': orderId},
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> markAsDelivered(
    String orderId,
  ) async {
    return post<Map<String, dynamic>>(
      '/deliveries/delivered',
      {'order_id': orderId},
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> getDeliveryEarnings() async {
    return get<Map<String, dynamic>>(
      '/deliveries/earnings',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  /// Award points to a delivery partner for completing a delivery
  Future<ApiResponse<Map<String, dynamic>>> awardDeliveryPoints(
    String orderId,
    int points,
  ) async {
    print('API Service: Awarding $points points for order: $orderId');
    return post<Map<String, dynamic>>(
      '/deliveries/points/award',
      {'order_id': orderId, 'points': points},
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  /// Get points history grouped by time period
  Future<ApiResponse<Map<String, dynamic>>> getDeliveryPointsHistory() async {
    print('API Service: Fetching delivery points history');
    return get<Map<String, dynamic>>(
      '/deliveries/points/history',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  /// Get points summary by period (Today, This Week, This Month, All Time)
  Future<ApiResponse<Map<String, dynamic>>> getDeliveryPointsSummary() async {
    print('API Service: Fetching delivery points summary');
    return get<Map<String, dynamic>>(
      '/deliveries/points/summary',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> getDeliveryDashboardStats() async {
    return get<Map<String, dynamic>>(
      '/deliveries/dashboard/stats',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<List<dynamic>>> getAvailableDeliveryPartners() async {
    final isOnline = await _connectivityService.isOnline();

    if (!isOnline) {
      return ApiResponse<List<dynamic>>(
        status: 'error',
        message:
            'Internet connection required for delivery partner availability',
        data: [],
      );
    }

    return get<List<dynamic>>(
      '/delivery/partners/available',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  // ============ FAVORITE/SAVED ITEMS APIs ============

  Future<ApiResponse<List<dynamic>>> getFavorites() async {
    return get<List<dynamic>>(
      '/users/favorites',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> addFavorite(String vendorId) async {
    return post<Map<String, dynamic>>(
      '/users/favorites/$vendorId',
      {},
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> removeFavorite(
    String vendorId,
  ) async {
    return delete<Map<String, dynamic>>(
      '/users/favorites/$vendorId',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  // ============ REVIEW/RATING APIs ============

  Future<ApiResponse<Map<String, dynamic>>> submitReview(
    Map<String, dynamic> reviewData,
  ) async {
    final isOnline = await _connectivityService.isOnline();

    if (!isOnline) {
      return ApiResponse<Map<String, dynamic>>(
        status: 'error',
        message: 'Internet connection required to submit review',
        data: {},
      );
    }

    return post<Map<String, dynamic>>(
      '/reviews',
      reviewData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<List<dynamic>>> getVendorReviews(String vendorId) async {
    return get<List<dynamic>>(
      '/reviews/vendor/$vendorId',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<List<dynamic>>> getProductReviews(String productId) async {
    return get<List<dynamic>>(
      '/reviews/product/$productId',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<List<dynamic>>> getMyReviews() async {
    return get<List<dynamic>>(
      '/reviews/my-reviews',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<List<dynamic>>> getVendorReviewsList(
    String vendorId, {
    int? page,
    int? limit,
    int? minRating,
    int? maxRating,
  }) async {
    String queryParams = '';
    if (page != null) queryParams += '&page=$page';
    if (limit != null) queryParams += '&limit=$limit';
    if (minRating != null) queryParams += '&min_rating=$minRating';
    if (maxRating != null) queryParams += '&max_rating=$maxRating';

    return get<List<dynamic>>(
      '/reviews?vendor_id=$vendorId$queryParams',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> getReviewById(
    String reviewId,
  ) async {
    return get<Map<String, dynamic>>(
      '/reviews/$reviewId',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> updateReview(
    String reviewId,
    Map<String, dynamic> reviewData,
  ) async {
    return put<Map<String, dynamic>>(
      '/reviews/$reviewId',
      reviewData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> deleteReview(
    String reviewId,
  ) async {
    return delete<Map<String, dynamic>>(
      '/reviews/$reviewId',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<List<dynamic>>> getVendorOwnReviews() async {
    return get<List<dynamic>>(
      '/vendor-reviews',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<List<dynamic>>> getDeliveryPersonnelReviews() async {
    return get<List<dynamic>>(
      '/delivery-reviews',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  // ============ NOTIFICATION APIs ============

  Future<ApiResponse<List<dynamic>>> getNotifications() async {
    return get<List<dynamic>>(
      '/notifications',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> markNotificationAsRead(
    String id,
  ) async {
    return put<Map<String, dynamic>>(
      '/notifications/$id/read',
      {},
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> deleteNotification(
    String id,
  ) async {
    return delete<Map<String, dynamic>>(
      '/notifications/$id',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  // ============ SEARCH APIs ============

  Future<ApiResponse<List<dynamic>>> searchVendorsByName(String query) async {
    return get<List<dynamic>>(
      '/search/vendors?q=$query',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<List<dynamic>>> searchProducts(String query) async {
    return get<List<dynamic>>(
      '/search/products?q=$query',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<List<dynamic>>> searchByCategory(String categoryId) async {
    return get<List<dynamic>>(
      '/search/categories/$categoryId',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<List<dynamic>>> getAnnouncements() async {
    return get<List<dynamic>>(
      '/announcements',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<List<dynamic>>> getNewsletters() async {
    final isOnline = await _connectivityService.isOnline();
    if (isOnline) {
      try {
        final response = await get<List<dynamic>>(
          '/newsletters',
          fromJsonT: (json) => json is List ? json : [],
        );
        if (response.isSuccess && response.data != null) {
          await _cacheService.saveNewsletters(response.data!);
          return response;
        }
      } catch (e) {
        debugPrint('API Error: getNewsletters: $e');
      }
    }

    final cached = await _cacheService.getNewsletters();
    if (cached != null) {
      return ApiResponse<List<dynamic>>(
        status: 'success',
        message: 'Loaded from cache',
        data: cached,
      );
    }

    // Static fallback for newsletters
    final mockNewsletters = [
      {
        'id': '1',
        'title': 'Welcome to Campus Dine!',
        'content':
            'Enjoy your favorite campus meals delivered to your doorstep. Fast, easy, and convenient.',
        'imageUrl': null,
      },
      {
        'id': '2',
        'title': 'New Vendors Added!',
        'content':
            'Explore our new selection of vendors across campus. Check out the latest menus now.',
        'imageUrl': null,
      },
    ];

    return ApiResponse<List<dynamic>>(
      status: 'success',
      message: 'Loaded from mock data (fallback)',
      data: mockNewsletters,
    );
  }

  // ============ SUPPORT/HELP APIs ============

  Future<ApiResponse<Map<String, dynamic>>> createSupportTicket(
    Map<String, dynamic> ticketData,
  ) async {
    return post<Map<String, dynamic>>(
      '/support/tickets',
      ticketData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<List<dynamic>>> getSupportTickets() async {
    return get<List<dynamic>>(
      '/support/tickets',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> fileOrderDispute(
    String orderId,
    Map<String, dynamic> disputeData,
  ) async {
    return post<Map<String, dynamic>>(
      '/orders/$orderId/dispute',
      disputeData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  // ============ LOCATION APIs ============

  Future<ApiResponse<Map<String, dynamic>>> updateLocation(
    Map<String, dynamic> locationData,
  ) async {
    return post<Map<String, dynamic>>(
      '/location',
      locationData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<List<dynamic>>> getSuggestedAddresses() async {
    return get<List<dynamic>>(
      '/location/suggested',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  // ============ ADMIN APIs ============

  Future<ApiResponse<Map<String, dynamic>>> getAdminDashboard() async {
    return get<Map<String, dynamic>>(
      '/admin/dashboard',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<List<dynamic>>> getAdminUsers() async {
    return get<List<dynamic>>(
      '/admin/users',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> updateUserStatus(
    String userId,
    Map<String, dynamic> statusData,
  ) async {
    return put<Map<String, dynamic>>(
      '/admin/users/$userId/status',
      statusData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<List<dynamic>>> getAdminVendors() async {
    return get<List<dynamic>>(
      '/admin/vendors',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> approveVendor(
    String vendorId,
    Map<String, dynamic> approvalData,
  ) async {
    return put<Map<String, dynamic>>(
      '/admin/vendors/$vendorId/approve',
      approvalData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> createAnnouncement(
    Map<String, dynamic> announcementData,
  ) async {
    return post<Map<String, dynamic>>(
      '/admin/announcements',
      announcementData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  // ============ PAYMENT APIs ============

  Future<ApiResponse<List<dynamic>>> getPaymentMethods() async {
    return get<List<dynamic>>(
      '/payment_methods',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> processPayment(
    Map<String, dynamic> paymentData,
  ) async {
    return post<Map<String, dynamic>>(
      '/payments',
      paymentData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> getPaymentStatus(String id) async {
    return get<Map<String, dynamic>>(
      '/payments/$id',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  // ============ ADMIN PAYMENT METHODS APIs ============

  Future<ApiResponse<List<dynamic>>> getAdminPaymentMethods() async {
    return get<List<dynamic>>(
      '/admin/payment-methods',
      fromJsonT: (json) => json is List ? json : [],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> createPaymentMethod(
    Map<String, dynamic> paymentMethodData,
  ) async {
    return post<Map<String, dynamic>>(
      '/admin/payment-methods',
      paymentMethodData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> updatePaymentMethod(
    String id,
    Map<String, dynamic> paymentMethodData,
  ) async {
    return put<Map<String, dynamic>>(
      '/admin/payment-methods/$id',
      paymentMethodData,
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> deletePaymentMethod(
    String id,
  ) async {
    return delete<Map<String, dynamic>>(
      '/admin/payment-methods/$id',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }

  // --- Analytics (Advanced Feature #4) ---
  Future<ApiResponse<Map<String, dynamic>>> getVendorAnalytics() async {
    return get<Map<String, dynamic>>(
      '/vendor/analytics',
      fromJsonT: (json) => json is Map<String, dynamic> ? json : {},
    );
  }
}
