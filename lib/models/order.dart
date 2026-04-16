import 'cart_item.dart';

class Order {
  final String id;
  final List<CartItem> items;
  final String customerName;
  final String vendorName;
  final String phoneNumber;
  final String address;
  final double totalAmount;
  final DateTime orderTime;
  final String vendorId;
  final String paymentMethod;
  final String deliveryMethod;
  String status;

  // Location coordinates for delivery
  double? latitude;
  double? longitude;

  // Delivery partner information
  final String? deliveryPartnerId;
  final String? deliveryPartnerName;

  Order({
    required this.id,
    required this.items,
    required this.customerName,
    this.vendorName = 'Restaurant',
    required this.phoneNumber,
    required this.address,
    required this.totalAmount,
    required this.orderTime,
    required this.vendorId,
    this.paymentMethod = 'Cash on Delivery',
    this.deliveryMethod = 'Delivery',
    this.status = 'pending',
    this.latitude,
    this.longitude,
    this.deliveryPartnerId,
    this.deliveryPartnerName,
  }) {
    final validStatuses = [
      'pending',
      'preparing',
      'ready',
      'completed',
      'cancelled',
      'out_for_delivery',
      'delivered',
    ];
    if (!validStatuses.contains(status.toLowerCase())) {
      status = 'pending'; // Fallback instead of crash
    }
  }

  void updateStatus(String newStatus) {
    final validStatuses = [
      'pending',
      'preparing',
      'ready',
      'completed',
      'cancelled',
      'out_for_delivery',
      'delivered',
    ];
    if (validStatuses.contains(newStatus.toLowerCase())) {
      status = newStatus.toLowerCase();
    }
  }

  String get formattedTime {
    return '${orderTime.hour}:${orderTime.minute.toString().padLeft(2, '0')}';
  }

  factory Order.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic value, double defaultValue) {
      if (value == null) return defaultValue;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? defaultValue;
      return defaultValue;
    }

    // Handle order_id if id is not present (sometimes used in delivery specific JSON)
    final id = json['id']?.toString() ?? json['order_id']?.toString() ?? '';

    // Parse latitude and longitude - null if not available
    double? lat;
    double? lng;
    if (json['latitude'] != null) {
      lat = parseDouble(json['latitude'], 0.0);
    } else if (json['lat'] != null) {
      lat = parseDouble(json['lat'], 0.0);
    }
    if (json['longitude'] != null) {
      lng = parseDouble(json['longitude'], 0.0);
    } else if (json['lng'] != null) {
      lng = parseDouble(json['lng'], 0.0);
    }

    return Order(
      id: id,
      items: json['items'] != null
          ? (json['items'] as List).map((i) => CartItem.fromJson(i)).toList()
          : [],
      customerName:
          json['customer_name'] ??
          json['customerName'] ??
          json['store_name'] ??
          '',
      vendorName:
          json['vendor_name'] ??
          json['vendorName'] ??
          json['store_name'] ??
          'Restaurant',
      phoneNumber: json['phoneNumber'] ?? json['customer_phone'] ?? '',
      address:
          json['delivery_location'] ??
          json['address'] ??
          json['customer_address'] ??
          '',
      totalAmount: parseDouble(
        json['total_amount'] ?? json['totalAmount'],
        0.0,
      ),
      orderTime: json['order_time'] != null
          ? DateTime.parse(json['order_time'])
          : (json['orderTime'] != null
                ? DateTime.parse(json['orderTime'])
                : DateTime.now()),
      vendorId: json['vendor_id']?.toString() ?? '',
      paymentMethod:
          json['payment_method'] ?? json['paymentMethod'] ?? 'Cash on Delivery',
      deliveryMethod:
          json['delivery_method'] ?? json['deliveryMethod'] ?? 'Delivery',
      status: json['status'] ?? 'pending',
      latitude: lat != 0.0 ? lat : null,
      longitude: lng != 0.0 ? lng : null,
      deliveryPartnerId:
          json['delivery_partner_id']?.toString() ??
          json['deliveryPartnerId']?.toString(),
      deliveryPartnerName:
          json['delivery_partner_name'] ?? json['deliveryPartnerName'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'items': items.map((i) => i.toJson()).toList(),
      'customer_name': customerName,
      'phone_number': phoneNumber,
      'vendor_id': vendorId,
      'vendor_name': vendorName,
      'total_amount': totalAmount,
      'delivery_location': address,
      'payment_method': paymentMethod,
      'delivery_method': deliveryMethod,
      'status': status,
      'order_time': orderTime.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'delivery_partner_id': deliveryPartnerId,
      'delivery_partner_name': deliveryPartnerName,
    };
  }
}
