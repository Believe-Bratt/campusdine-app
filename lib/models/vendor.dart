import 'meal.dart';

class Vendor {
  final String id;
  final String name;
  final String description;
  final String image;
  final double distance;
  final List<Meal> meals;
  final double? latitude;
  final double? longitude;
  final String? address;
  final double rating;
  final bool isOpen;
  final String? operatingHours;
  final String? category;

  // Alias for address for compatibility
  String get location => address ?? '';

  Vendor({
    required this.id,
    required this.name,
    required this.description,
    required this.image,
    this.distance = 0.0,
    this.meals = const [],
    this.latitude,
    this.longitude,
    this.address,
    this.rating = 4.5,
    this.isOpen = true,
    this.operatingHours,
    this.category,
  });

  factory Vendor.fromJson(Map<String, dynamic> json) {
    // Helper to parse double safely from String or num
    double parseDouble(dynamic value, double defaultValue) {
      if (value == null) return defaultValue;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? defaultValue;
      return defaultValue;
    }

    // Helper to parse boolean safely from bool, int, or String
    bool parseBool(dynamic value, bool defaultValue) {
      if (value == null) return defaultValue;
      if (value is bool) return value;
      if (value is int) return value == 1;
      if (value is String) return value.toLowerCase() == 'true' || value == '1';
      return defaultValue;
    }

    return Vendor(
      id: json['id']?.toString() ?? '',
      name: json['store_name'] ?? json['shop_name'] ?? json['name'] ?? '',
      description: json['description'] ?? '',
      image: json['logo'] ?? json['image'] ?? json['owner_image_url'] ?? '',
      distance: parseDouble(json['distance'], 0.0),
      meals: json['meals'] != null
          ? (json['meals'] as List).map((i) => Meal.fromJson(i)).toList()
          : [],
      latitude: json['latitude'] != null ? double.tryParse(json['latitude'].toString()) : null,
      longitude: json['longitude'] != null ? double.tryParse(json['longitude'].toString()) : null,
      address: json['address'] ?? json['location'],
      rating: parseDouble(json['rating'], 4.5),
      isOpen: parseBool(json['is_open'] ?? json['isOpen'], true),
      operatingHours: json['operating_hours'] ?? json['operatingHours'],
      category: json['category'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'shop_name': name,
      'description': description,
      'logo': image,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'rating': rating,
      'is_open': isOpen,
      'operating_hours': operatingHours,
      'category': category,
    };
  }

  Vendor copyWith({
    String? id,
    String? name,
    String? description,
    String? image,
    double? distance,
    List<Meal>? meals,
    double? latitude,
    double? longitude,
    String? address,
    double? rating,
    bool? isOpen,
    String? operatingHours,
    String? category,
  }) {
    return Vendor(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      image: image ?? this.image,
      distance: distance ?? this.distance,
      meals: meals ?? this.meals,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      rating: rating ?? this.rating,
      isOpen: isOpen ?? this.isOpen,
      operatingHours: operatingHours ?? this.operatingHours,
      category: category ?? this.category,
    );
  }
}