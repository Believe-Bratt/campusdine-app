class DeliveryPartner {
  final String id;
  final String name;
  final String email;
  final String phone;
  final bool isStudent;
  final String? studentId;
  final String? vehicleType;
  final String? vehicleNumber;
  final String? licenseNumber;
  final String profileImage;
  final double rating;
  final int totalDeliveries;
  final bool isAvailable;
  final bool isOnline;
  final DateTime joinDate;
  final List<String> currentOrders;
  final double latitude;
  final double longitude;

  DeliveryPartner({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.isStudent = false,
    this.studentId,
    this.vehicleType,
    this.vehicleNumber,
    this.licenseNumber,
    this.profileImage = '',
    this.rating = 0.0,
    this.totalDeliveries = 0,
    this.isAvailable = true,
    this.isOnline = false,
    DateTime? joinDate,
    this.currentOrders = const [],
    this.latitude = 5.6037,
    this.longitude = -0.1870,
  }) : joinDate = joinDate ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'is_student': isStudent,
      'student_id': studentId,
      'vehicle_type': vehicleType,
      'vehicle_number': vehicleNumber,
      'license_number': licenseNumber,
      'profileImage': profileImage,
      'rating': rating,
      'total_deliveries': totalDeliveries,
      'is_available': isAvailable,
      'is_online': isOnline,
      'join_date': joinDate.toIso8601String(),
      'current_orders': currentOrders,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory DeliveryPartner.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic value, double defaultValue) {
      if (value == null) return defaultValue;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? defaultValue;
      return defaultValue;
    }

    bool parseBool(dynamic value, bool defaultValue) {
      if (value == null) return defaultValue;
      if (value is bool) return value;
      if (value is int) return value == 1;
      if (value is String) return value.toLowerCase() == 'true' || value == '1';
      return defaultValue;
    }

    return DeliveryPartner(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      isStudent: parseBool(json['is_student'], false),
      studentId: json['student_id'],
      vehicleType: json['vehicle_type'] ?? json['vehicleType'],
      vehicleNumber: json['vehicle_number'] ?? json['vehicleNumber'],
      licenseNumber: json['license_number'] ?? json['licenseNumber'],
      profileImage: json['profile_image'] ?? json['profileImage'] ?? '',
      rating: parseDouble(json['rating'], 0.0),
      totalDeliveries: json['total_deliveries'] is int ? json['total_deliveries'] : int.tryParse(json['total_deliveries']?.toString() ?? '0') ?? 0,
      isAvailable: parseBool(json['is_available'] ?? json['isAvailable'], true),
      isOnline: parseBool(json['is_online'] ?? json['isOnline'], false),
      joinDate: json['join_date'] != null 
          ? DateTime.parse(json['join_date']) 
          : (json['joinDate'] != null ? DateTime.parse(json['joinDate']) : null),
      currentOrders: List<String>.from(json['current_orders'] ?? json['currentOrders'] ?? []),
      latitude: parseDouble(json['latitude'], 5.6037),
      longitude: parseDouble(json['longitude'], -0.1870),
    );
  }

  DeliveryPartner copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    bool? isStudent,
    String? studentId,
    String? vehicleType,
    String? vehicleNumber,
    String? licenseNumber,
    String? profileImage,
    double? rating,
    int? totalDeliveries,
    bool? isAvailable,
    bool? isOnline,
    DateTime? joinDate,
    List<String>? currentOrders,
    double? latitude,
    double? longitude,
  }) {
    return DeliveryPartner(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      isStudent: isStudent ?? this.isStudent,
      studentId: studentId ?? this.studentId,
      vehicleType: vehicleType ?? this.vehicleType,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      profileImage: profileImage ?? this.profileImage,
      rating: rating ?? this.rating,
      totalDeliveries: totalDeliveries ?? this.totalDeliveries,
      isAvailable: isAvailable ?? this.isAvailable,
      isOnline: isOnline ?? this.isOnline,
      joinDate: joinDate ?? this.joinDate,
      currentOrders: currentOrders ?? this.currentOrders,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }
}