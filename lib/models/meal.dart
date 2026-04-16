class Meal {
  final String id;
  final String name;
  final String description;
  final double price;
  final String image;
  final String vendorId;
  final String category;
  final int orderCount;
  final bool isAvailable;
  final bool isVisible;

  // Alias for isAvailable for compatibility
  bool get available => isAvailable;

  Meal({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.image,
    required this.vendorId,
    required this.category,
    this.orderCount = 0,
    this.isAvailable = true,
    this.isVisible = true,
  });

  Meal copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    String? image,
    String? vendorId,
    String? category,
    int? orderCount,
    bool? isAvailable,
    bool? isVisible,
  }) {
    return Meal(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      image: image ?? this.image,
      vendorId: vendorId ?? this.vendorId,
      category: category ?? this.category,
      orderCount: orderCount ?? this.orderCount,
      isAvailable: isAvailable ?? this.isAvailable,
      isVisible: isVisible ?? this.isVisible,
    );
  }

  factory Meal.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic value, double defaultValue) {
      if (value == null) return defaultValue;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? defaultValue;
      return defaultValue;
    }

    return Meal(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      price: parseDouble(json['price'], 0.0),
      image: json['image_url'] ?? json['image'] ?? '',
      vendorId: json['vendor_id']?.toString() ?? '',
      category: json['category'] ?? '',
      orderCount: json['order_count'] is int ? json['order_count'] : int.tryParse(json['order_count']?.toString() ?? '0') ?? 0,
      isAvailable: json['is_available'] == true || json['availability'] == 'active',
      isVisible: json['is_visible'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'image': image,
      'vendor_id': vendorId,
      'category': category,
      'is_available': isAvailable,
    };
  }
}