import 'package:flutter/material.dart';

class CampusDineLogo extends StatelessWidget {
  final String userType;
  final Color backgroundColor;
  final double iconSize;
  final double fontSize;

  const CampusDineLogo({
    super.key,
    required this.userType,
    this.backgroundColor = Colors.white,
    this.iconSize = 20,
    this.fontSize = 16,
  });

  @override
  Widget build(BuildContext context) {
    IconData icon;
    switch (userType.toLowerCase()) {
      case 'vendor':
        icon = Icons.restaurant;
        break;
      case 'delivery':
        icon = Icons.delivery_dining;
        break;
      default:
        icon = Icons.restaurant;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: backgroundColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: backgroundColor,
            size: iconSize,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'CampusDine',
          style: TextStyle(
            color: backgroundColor,
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: backgroundColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            userType,
            style: TextStyle(
              color: backgroundColor,
              fontSize: fontSize * 0.7,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}