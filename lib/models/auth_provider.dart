import 'vendor.dart';
import 'delivery_partner.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';


class AuthProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  String? _userId;
  String? _userType; // 'student' | 'vendor' | 'deliveryPartner'
  String? _email;
  String? _userName;
  String? _vendorId;
  String? _deliveryPartnerId;
  Map<String, dynamic>? _userProfile;
  String? _token;
  bool _demoMode = false;
  
  bool _isSessionLoaded = false;
  
  bool get demoMode => _demoMode;
  bool get isSessionLoaded => _isSessionLoaded;
  
  set demoMode(bool value) {
    _demoMode = value;
    notifyListeners();
  }

  AuthProvider() {
    _loadSession();
  }

  Future<void> _loadSession() async {
    print('AuthProvider: Loading session...');
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString('auth_token');
      _userId = prefs.getString('user_id');
      _userType = prefs.getString('user_type');
      _email = prefs.getString('user_email');
      _userName = prefs.getString('user_name');
      _vendorId = prefs.getString('vendor_id');
      _deliveryPartnerId = prefs.getString('delivery_partner_id');
      
      if (_token != null) {
        _apiService.setToken(_token!);
        print('AuthProvider: Session restored for $_email');
        // Fetch real profile to ensure token is still valid and data is fresh
        await fetchUserProfile();
      }
      _isSessionLoaded = true;
      notifyListeners();
    } catch (e) {
      print('AuthProvider: Error loading session: $e');
    }
  }

  Future<void> _saveSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_token != null) await prefs.setString('auth_token', _token!);
      if (_userId != null) await prefs.setString('user_id', _userId!);
      if (_userType != null) await prefs.setString('user_type', _userType!);
      if (_email != null) await prefs.setString('user_email', _email!);
      if (_userName != null) await prefs.setString('user_name', _userName!);
      if (_vendorId != null) await prefs.setString('vendor_id', _vendorId!);
      if (_deliveryPartnerId != null) await prefs.setString('delivery_partner_id', _deliveryPartnerId!);
    } catch (e) {
      print('AuthProvider: Error saving session: $e');
    }
  }

  Future<void> _clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_id');
      await prefs.remove('user_type');
      await prefs.remove('user_email');
      await prefs.remove('user_name');
      await prefs.remove('vendor_id');
      await prefs.remove('delivery_partner_id');
    } catch (e) {
      print('AuthProvider: Error clearing session: $e');
    }
  }

  bool get isAuthenticated => _userId != null;
  String? get userId => _userId;
  String? get userType => _userType;
  String? get userName => _userName ?? _userProfile?['name'];
  String? get vendor_id => _vendorId;
  String? get delivery_partner_id => _deliveryPartnerId;
  Map<String, dynamic>? get userProfile => _userProfile;
  String? get email => _email;

  String? _mapUserType(String? userType) {
    debugPrint('AuthProvider: _mapUserType input: $userType');
    switch (userType) {
      case 'customer':
      case 'student':
        return 'student'; // Map customer/student to student for internal use
      case 'vendor':
        return 'vendor';
      case 'delivery_partner':
      case 'delivery':
      case 'deliveryPartner':
        final mapped = 'deliveryPartner';
        debugPrint('AuthProvider: mapped to $mapped');
        return mapped;
      default:
        final mapped = userType ?? 'student';
        debugPrint('AuthProvider: mapped (default) to $mapped');
        return mapped;
    }
  }

  // Get vendor data if user is a vendor
  Vendor? get vendor {
    if (_userType == 'vendor' && _userProfile != null) {
      try {
        return Vendor.fromJson(_userProfile!); // Assuming userProfile contains vendor data
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  // Get delivery partner data if user is a delivery partner
  DeliveryPartner? get deliveryPartner {
    if (_userType == 'deliveryPartner' && _userProfile != null) {
      try {
        return DeliveryPartner.fromJson(_userProfile!); // Assuming userProfile contains partner data
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    print('Attempting login for email: $email (Demo Mode: $_demoMode)');
    
    if (_demoMode) {
      _userId = 'demo_user_123';
      _userType = 'student';
      _email = email;
      _token = 'demo_token_xyz';
      _apiService.setToken(_token!);
      _userProfile = {
        'id': 123,
        'name': 'Demo User',
        'email': email,
        'role': 'student'
      };
      notifyListeners();
      return {'success': true, 'userType': 'student'};
    }

    try {
      final response = await _apiService.login(email, password);
      print('Login API response: ${response.status}, message: ${response.message}, data: ${response.data}');

      // Check if we have valid user data even if status is not 'success'
      bool hasValidUserData = false;
      Map<String, dynamic>? userData;
      String? token;
      
      if (response.data != null && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        if (data['user'] != null && data['token'] != null) {
          hasValidUserData = true;
          userData = data;
          token = data['token'] as String?;
        }
      }
      
      if (response.isSuccess || hasValidUserData) {
        final data = hasValidUserData ? userData : response.data;
        if (data == null) {
          print('Login failed: Invalid response data');
          return {'success': false, 'message': 'Invalid response data'};
        }
        
        _token = token ?? data['token'] as String?;
        if (_token != null) {
          _apiService.setToken(_token!);
        }
        
        final user = data['user'] as Map<String, dynamic>?;
        if (user == null) {
          print('Login failed: User data not found in response');
          return {'success': false, 'message': 'User data not found in response'};
        }
        
        _userId = user['id']?.toString();
        _userType = _mapUserType(user['role'] ?? user['currentRole'] ?? user['type']) ?? 'student';
        _email = user['email'] as String?;
        _userName = user['name'] as String?;
        _userProfile = user;

        _vendorId = user['vendor_id']?.toString();
        _deliveryPartnerId = user['delivery_partner_id']?.toString();

        print('Login successful, userType: $_userType');
        await _saveSession();
        notifyListeners();
        return {'success': true, 'userType': _userType};
      }

      print('Login failed: ${response.message}');
      return {'success': false, 'message': response.message};
    } catch (e) {
      print('Login exception: $e');
      return {'success': false, 'message': 'Login error: ${e.toString()}'};
    }
  }

  Future<void> fetchUserProfile() async {
    print('AuthProvider: Fetching user profile...');
    try {
      final response = await _apiService.checkAuth();
      if (response.isSuccess && response.data != null) {
        final user = response.data!;
        _userId = user['id']?.toString();
        _userType = _mapUserType(user['role'] ?? user['currentRole'] ?? user['type']) ?? 'student';
        _email = user['email'] as String?;
        _userName = user['name'] as String?;
        _userProfile = user;

        _vendorId = user['vendor_id']?.toString();
        _deliveryPartnerId = user['delivery_partner_id']?.toString();
        
        await _saveSession();
        print('AuthProvider: Profile updated for $_email');
        notifyListeners();
      } else {
        print('AuthProvider: Profile fetch failed: ${response.message}');
        // If unauthorized, clear session
        if (response.message.toLowerCase().contains('unauthorized') ||
            response.message.toLowerCase().contains('invalid token')) {
          await logout();
        }
      }
    } catch (e) {
      print('AuthProvider: Error fetching profile: $e');
    }
  }

  Future<void> logout() async {
    print('Logging out user: $_email');
    _userId = null;
    _userType = null;
    _email = null;
    _userProfile = null;
    _token = null;
    _apiService.clearToken();
    await _clearSession();
    print('Logout completed');
    notifyListeners();
  }

  Future<bool> deleteAccount() async {
    print('AuthProvider: Deleting account for userId: $_userId');
    try {
      final response = await _apiService.deleteAccount();
      print('AuthProvider: Delete account response: ${response.status}, message: ${response.message}');
      
      if (response.isSuccess) {
        await logout();
        return true;
      }
      return false;
    } catch (e) {
      print('AuthProvider: Error deleting account: $e');
      return false;
    }
  }

  /// Check if the current session is still valid
  Future<bool> checkSessionValidity() async {
    print('Checking session validity');
    if (_token == null || _userId == null) {
      print('No token or user ID present');
      return false;
    }
    
    try {
      final response = await _apiService.checkAuth();
      if (response.isSuccess && response.data != null) {
        final user = response.data!;
        _userId = user['id']?.toString();
        _userType = _mapUserType(user['role'] ?? user['currentRole'] ?? user['type']) ?? 'student';
        _email = user['email'] as String?;
        _userName = user['name'] as String?;
        _userProfile = user;
        
        await _saveSession();
        notifyListeners();
        print('Session is valid and refreshed');
        return true;
      }
      
      print('Token is invalid or check failed, logging out');
      await logout();
      return false;
    } catch (e) {
      print('Error checking session validity: $e');
      return false;
    }
  }

  Future<void> registerVendor(Map<String, dynamic> formData) async {
    print('Attempting vendor registration with data: ${formData['email']}');
    final payload = {
      'name': formData['name'],
      'email': formData['email'],
      'password': formData['password'],
      'phone': formData['phone'],
      'store_name': formData['store_name'],
      'vendor_type': formData['vendor_type'],
      'description': formData['description'],
      'campus_location': formData['campus_location'],
      'operating_hours_start': formData['operating_hours_start'],
      'operating_hours_end': formData['operating_hours_end'],
      'store_logo': formData['store_logo'],
      'cover_image': formData['cover_image'],
      'role': 'vendor',
      'status': 'pending' 
    };
    
    final response = await _apiService.register(payload);
    print('Vendor registration API response: ${response.status}, message: ${response.message}, data: ${response.data}');

    // Check if we have valid user data even if status is not 'success'
    bool hasValidUserData = false;
    Map<String, dynamic>? userData;
    String? token;
    
    if (response.data != null && response.data is Map<String, dynamic>) {
      final data = response.data as Map<String, dynamic>;
      if (data['user'] != null && data['token'] != null) {
        hasValidUserData = true;
        userData = data;
        token = data['token'] as String?;
      }
    }
    
    if (response.isSuccess || hasValidUserData) {
      final data = hasValidUserData ? userData : response.data;
      if (data == null) {
        print('Vendor registration failed: Invalid response data');
        throw Exception('Invalid response data');
      }
      
      _token = token ?? data['token'] as String?;
      if (_token != null) {
        _apiService.setToken(_token!);
      }
      
      final user = data['user'] as Map<String, dynamic>?;
      if (user == null) {
        print('Vendor registration failed: User data not found in response');
        throw Exception('User data not found in response');
      }
      
      _userId = user['id']?.toString();
      _userType = _mapUserType(user['role'] ?? user['currentRole'] ?? user['type'] ?? 'vendor') ?? 'vendor';
      _email = formData['email'];
      _vendorId = user['vendor_id']?.toString();
      _userProfile = user;
      
      print('Vendor registration successful, userType: $_userType');
      await _saveSession();
      notifyListeners();
    } else {
      print('Vendor registration failed: ${response.message}');
      throw Exception(response.message.isNotEmpty ? response.message : 'Registration failed');
    }
  }

  Future<void> registerDelivery(Map<String, dynamic> formData) async {
    print('Attempting delivery registration with data: ${formData['email']}');
    final payload = {
      'name': formData['name'],
      'email': formData['email'],
      'password': formData['password'],
      'phone': formData['phone'],
      'vehicle_type': formData['vehicle_type'],
      'campus_area_coverage': formData['campus_area_coverage'],
      'id_type': formData['id_type'],
      'id_number': formData['id_number'],
      'profile_image': formData['profile_image'],
      'id_image': formData['id_image'],
      'role': 'delivery',
      'status': 'pending' // Set initial status to pending for verification
    };

    final response = await _apiService.register(payload);
    print('Delivery registration API response: ${response.status}, message: ${response.message}, data: ${response.data}');

    // Check if we have valid user data even if status is not 'success'
    bool hasValidUserData = false;
    Map<String, dynamic>? userData;
    String? token;
    
    if (response.data != null && response.data is Map<String, dynamic>) {
      final data = response.data as Map<String, dynamic>;
      if (data['user'] != null && data['token'] != null) {
        hasValidUserData = true;
        userData = data;
        token = data['token'] as String?;
      }
    }
    
    if (response.isSuccess || hasValidUserData) {
      final data = hasValidUserData ? userData : response.data;
      if (data == null) {
        print('Delivery registration failed: Invalid response data');
        throw Exception('Invalid response data');
      }
      
      _token = token ?? data['token'] as String?;
      if (_token != null) {
        _apiService.setToken(_token!);
      }
      
      final user = data['user'] as Map<String, dynamic>?;
      if (user == null) {
        print('Delivery registration failed: User data not found in response');
        throw Exception('User data not found in response');
      }
      
      _userId = user['id']?.toString();
      _userType = _mapUserType(user['role'] ?? user['currentRole'] ?? user['type'] ?? 'deliveryPartner') ?? 'deliveryPartner';
      _email = formData['email'];
      _deliveryPartnerId = user['delivery_partner_id']?.toString();
      _userProfile = user;
      
      print('Delivery registration successful, userType: $_userType');
      notifyListeners();
    } else {
      print('Delivery registration failed: ${response.message}');
      throw Exception(response.message.isNotEmpty ? response.message : 'Registration failed');
    }
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> updates) async {
    print('Updating profile with: $updates');
    
    if (_demoMode) {
      if (_userProfile != null) {
        _userProfile!.addAll(updates);
        notifyListeners();
      }
      return {'success': true};
    }

    try {
      final response = await _apiService.updateProfile(updates);
      
      if (response.isSuccess) {
        if (_userProfile != null) {
          _userProfile!.addAll(updates);
        }
        
        // If it's a vendor update, we might need to refresh the vendor object
        // This handles local state consistency
        await _saveSession();
        notifyListeners();
        return {'success': true};
      } else {
        return {'success': false, 'message': response.message};
      }
    } catch (e) {
      print('Error updating profile: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    print('AuthProvider: Changing password');
    try {
      final response = await _apiService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      if (response.isSuccess) {
        return {'success': true};
      } else {
        return {'success': false, 'message': response.message.isNotEmpty ? response.message : 'Failed to change password'};
      }
    } catch (e) {
      print('AuthProvider: Error changing password: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<void> registerStudent(Map<String, dynamic> formData) async {
    print('Attempting student registration with data: ${formData['email']} (Demo Mode: $_demoMode)');
    
    if (_demoMode) {
      _userId = 'demo_user_123';
      _userType = 'student';
      _email = formData['email'];
      _userProfile = {
        'id': 123,
        'name': formData['name'],
        'email': formData['email'],
        'role': 'student'
      };
      notifyListeners();
      return;
    }

    print('Attempting student registration with data: ${formData['email']}');
    final payload = {
      'name': formData['name'],
      'email': formData['email'],
      'password': formData['password'],
      'phone': formData['phone'],
      'university': formData['university'],
      'hall': formData['hall'] ?? '', // Add hall information, default to empty string if null
      'campus_id': 1, // Defaulting for now
      'role': 'student',
      'status': 'active' // Students are active immediately
    };

    final response = await _apiService.register(payload);
    print('Registration API response: ${response.status}, message: ${response.message}, data: ${response.data}');

    // Check if we have valid user data even if status is not 'success'
    bool hasValidUserData = false;
    Map<String, dynamic>? userData;
    String? token;
    
    if (response.data != null && response.data is Map<String, dynamic>) {
      final data = response.data as Map<String, dynamic>;
      if (data['user'] != null && data['token'] != null) {
        hasValidUserData = true;
        userData = data;
        token = data['token'] as String?;
      }
    }
    
    if (response.isSuccess || hasValidUserData) {
      final data = hasValidUserData ? userData : response.data;
      if (data == null) {
        print('Registration failed: Invalid response data');
        throw Exception('Invalid response data');
      }
      
      _token = token ?? data['token'] as String?;
      if (_token != null) {
        _apiService.setToken(_token!);
      }
      
      final user = data['user'] as Map<String, dynamic>?;
      if (user == null) {
        print('Registration failed: User data not found in response');
        throw Exception('User data not found in response');
      }
      
      _userId = user['id']?.toString();
      _userType = _mapUserType(user['role'] ?? user['currentRole'] ?? user['type'] ?? 'student') ?? 'student';
      _email = formData['email'];
      _userProfile = user;
      print('Registration successful, userType: $_userType');
      await _saveSession();
      notifyListeners();
    } else {
      print('Registration failed: ${response.message}');
      throw Exception(response.message.isNotEmpty ? response.message : 'Registration failed');
    }
  }

  Future<String?> uploadImage(String imagePath, String imageType) async {
    // In a real app, this would use _apiService.postMultipart('/upload', ...)
    return 'https://example.com/uploads/${imageType}_${DateTime.now().millisecondsSinceEpoch}.jpg';
  }
}