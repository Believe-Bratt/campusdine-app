import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Service to cache API responses locally for offline access
class CacheService {
  static final CacheService _instance = CacheService._internal();
  factory CacheService() => _instance;
  CacheService._internal();

  SharedPreferences? _prefs;

  Future<void> _ensureInitialized() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // Cache keys
  static const String _vendorsKey = 'cached_vendors';
  static const String _vendorsTimestampKey = 'cached_vendors_timestamp';
  static const String _newslettersKey = 'cached_newsletters';
  static const String _newslettersTimestampKey = 'cached_newsletters_timestamp';
  static const String _categoriesKey = 'cached_categories';
  static const String _categoriesTimestampKey = 'cached_categories_timestamp';
  static const String _ordersKey = 'cached_orders';
  static const String _ordersTimestampKey = 'cached_orders_timestamp';
  static const String _reviewsKey = 'cached_reviews';
  static const String _reviewsTimestampKey = 'cached_reviews_timestamp';

  // Cache expiry durations (in minutes)
  static const int vendorsCacheExpiry = 60 * 24; // 24 hours
  static const int ordersCacheExpiry = 5; // 5 minutes
  static const int reviewsCacheExpiry = 30; // 30 minutes
  static const int newslettersCacheExpiry = 60 * 6; // 6 hours
  static const int categoriesCacheExpiry = 60 * 24 * 7; // 1 week

  /// Check if cached data is still valid
  bool _isCacheValid(String timestampKey, int expiryMinutes) {
    final timestamp = _prefs?.getInt(timestampKey);
    if (timestamp == null) return false;

    final cacheTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();
    final difference = now.difference(cacheTime).inMinutes;

    return difference < expiryMinutes;
  }

  /// Save vendors to cache
  Future<void> saveVendors(List<dynamic> vendors) async {
    await _ensureInitialized();
    final jsonString = jsonEncode(vendors);
    await _prefs?.setString(_vendorsKey, jsonString);
    await _prefs?.setInt(_vendorsTimestampKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Get vendors from cache
  Future<List<dynamic>?> getVendors() async {
    await _ensureInitialized();
    
    if (!_isCacheValid(_vendorsTimestampKey, vendorsCacheExpiry)) {
      return null;
    }

    final jsonString = _prefs?.getString(_vendorsKey);
    if (jsonString == null) return null;

    try {
      return jsonDecode(jsonString) as List<dynamic>;
    } catch (e) {
      return null;
    }
  }

  /// Save orders to cache
  Future<void> saveOrders(List<dynamic> orders) async {
    await _ensureInitialized();
    final jsonString = jsonEncode(orders);
    await _prefs?.setString(_ordersKey, jsonString);
    await _prefs?.setInt(_ordersTimestampKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Get orders from cache
  Future<List<dynamic>?> getOrders() async {
    await _ensureInitialized();
    
    if (!_isCacheValid(_ordersTimestampKey, ordersCacheExpiry)) {
      return null;
    }

    final jsonString = _prefs?.getString(_ordersKey);
    if (jsonString == null) return null;

    try {
      return jsonDecode(jsonString) as List<dynamic>;
    } catch (e) {
      return null;
    }
  }

  /// Save reviews to cache
  Future<void> saveReviews(List<dynamic> reviews) async {
    await _ensureInitialized();
    final jsonString = jsonEncode(reviews);
    await _prefs?.setString(_reviewsKey, jsonString);
    await _prefs?.setInt(_reviewsTimestampKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Get reviews from cache
  Future<List<dynamic>?> getReviews() async {
    await _ensureInitialized();
    
    if (!_isCacheValid(_reviewsTimestampKey, reviewsCacheExpiry)) {
      return null;
    }

    final jsonString = _prefs?.getString(_reviewsKey);
    if (jsonString == null) return null;

    try {
      return jsonDecode(jsonString) as List<dynamic>;
    } catch (e) {
      return null;
    }
  }

  /// Save newsletters to cache
  Future<void> saveNewsletters(List<dynamic> newsletters) async {
    await _ensureInitialized();
    final jsonString = jsonEncode(newsletters);
    await _prefs?.setString(_newslettersKey, jsonString);
    await _prefs?.setInt(_newslettersTimestampKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Get newsletters from cache
  Future<List<dynamic>?> getNewsletters() async {
    await _ensureInitialized();
    if (!_isCacheValid(_newslettersTimestampKey, newslettersCacheExpiry)) return null;
    final jsonString = _prefs?.getString(_newslettersKey);
    if (jsonString == null) return null;
    try { return jsonDecode(jsonString) as List<dynamic>; } catch (e) { return null; }
  }

  /// Save categories to cache
  Future<void> saveCategories(List<dynamic> categories) async {
    await _ensureInitialized();
    final jsonString = jsonEncode(categories);
    await _prefs?.setString(_categoriesKey, jsonString);
    await _prefs?.setInt(_categoriesTimestampKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Get categories from cache
  Future<List<dynamic>?> getCategories() async {
    await _ensureInitialized();
    if (!_isCacheValid(_categoriesTimestampKey, categoriesCacheExpiry)) return null;
    final jsonString = _prefs?.getString(_categoriesKey);
    if (jsonString == null) return null;
    try { return jsonDecode(jsonString) as List<dynamic>; } catch (e) { return null; }
  }

  /// Save a single vendor to cache by ID
  Future<void> saveVendor(String id, Map<String, dynamic> vendor) async {
    await _ensureInitialized();
    final key = 'cached_vendor_$id';
    final timestampKey = 'cached_vendor_${id}_timestamp';
    await _prefs?.setString(key, jsonEncode(vendor));
    await _prefs?.setInt(timestampKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Get a single vendor from cache by ID
  Future<Map<String, dynamic>?> getVendor(String id) async {
    await _ensureInitialized();
    
    final timestampKey = 'cached_vendor_${id}_timestamp';
    if (!_isCacheValid(timestampKey, vendorsCacheExpiry)) {
      return null;
    }

    final key = 'cached_vendor_$id';
    final jsonString = _prefs?.getString(key);
    if (jsonString == null) return null;

    try {
      return jsonDecode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  /// Clear all cached data
  Future<void> clearAll() async {
    await _ensureInitialized();
    await _prefs?.clear();
  }

  /// Clear expired cache entries
  Future<void> clearExpired() async {
    await _ensureInitialized();
    
    // Check and clear vendors if expired
    if (!_isCacheValid(_vendorsTimestampKey, vendorsCacheExpiry)) {
      await _prefs?.remove(_vendorsKey);
      await _prefs?.remove(_vendorsTimestampKey);
    }

    // Check and clear orders if expired
    if (!_isCacheValid(_ordersTimestampKey, ordersCacheExpiry)) {
      await _prefs?.remove(_ordersKey);
      await _prefs?.remove(_ordersTimestampKey);
    }

    // Check and clear reviews if expired
    if (!_isCacheValid(_reviewsTimestampKey, reviewsCacheExpiry)) {
      await _prefs?.remove(_reviewsKey);
      await _prefs?.remove(_reviewsTimestampKey);
    }
  }
}
