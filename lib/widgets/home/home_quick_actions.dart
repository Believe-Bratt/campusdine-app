import 'package:flutter/material.dart';

class HomeQuickActions extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final Function(String) onActionTap;
  final double iconSize;
  final double fontSize;

  const HomeQuickActions({
    super.key,
    required this.items,
    required this.onActionTap,
    this.iconSize = 24,
    this.fontSize = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: items.map((item) {
        return GestureDetector(
          onTap: () => onActionTap(item['action']),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (item['color'] as Color).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  item['icon'] as IconData,
                  color: item['color'] as Color,
                  size: iconSize,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item['title'],
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
