import 'package:flutter/material.dart';

class HomeSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final Function(String) onChanged;
  final VoidCallback onFilterTap;
  final bool isSmallScreen;

  const HomeSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onFilterTap,
    this.isSmallScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            spreadRadius: 1,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(fontSize: isSmallScreen ? 13 : 16),
        decoration: InputDecoration(
          hintText: 'What are you craving today?',
          hintStyle: TextStyle(
            color: Colors.grey[500],
            fontSize: isSmallScreen ? 13 : 16,
          ),
          prefixIcon: Icon(
            Icons.search,
            color: Theme.of(context).primaryColor,
            size: isSmallScreen ? 20 : 24,
          ),
          suffixIcon: IconButton(
            icon: Icon(
              Icons.tune,
              color: Theme.of(context).primaryColor,
              size: isSmallScreen ? 20 : 24,
            ),
            onPressed: onFilterTap,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}
