import 'package:flutter/material.dart';

class AppNotification {
  final String id;
  final String title;
  final String message;
  final String time; // Display time string from backend
  final IconData icon;
  final Color color;
  final bool isRead;
  final String type; // 'order', 'promo', 'system', etc.
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.icon,
    required this.color,
    required this.isRead,
    required this.type,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    // Handle is_read as both int (0/1) and bool
    bool readStatus = false;
    if (json['is_read'] is bool) {
      readStatus = json['is_read'];
    } else if (json['is_read'] is int) {
      readStatus = json['is_read'] == 1;
    }

    return AppNotification(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      time: json['time'] ?? 'Just now',
      icon: _getIconData(json['icon_name'] ?? json['type']),
      color: _getColor(json['color_hex'] ?? json['type']),
      isRead: readStatus,
      type: json['type'] ?? 'system',
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
    );
  }

  DateTime get timestamp => createdAt;

  static IconData _getIconData(String? type) {
    switch (type) {
      case 'order':
        return Icons.receipt_long;
      case 'promo':
        return Icons.local_offer;
      case 'delivery':
        return Icons.delivery_dining;
      case 'inventory':
        return Icons.inventory_2_outlined;
      case 'payout':
        return Icons.payments_outlined;
      default:
        return Icons.notifications;
    }
  }

  static Color _getColor(String? type) {
    switch (type) {
      case 'order':
        return Colors.orange;
      case 'promo':
        return Colors.green;
      case 'delivery':
        return Colors.blue;
      case 'inventory':
        return Colors.red;
      case 'payout':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }
}
