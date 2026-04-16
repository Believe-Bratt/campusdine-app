import 'package:flutter/material.dart';
import '../../models/vendor.dart';

class VendorCard extends StatelessWidget {
  final Vendor vendor;
  final double cardImageSize;
  final double cardFontSize;
  final bool isSmallScreen;
  final VoidCallback onTap;

  const VendorCard({
    super.key,
    required this.vendor,
    this.cardImageSize = 80,
    this.cardFontSize = 18,
    this.isSmallScreen = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                bottomLeft: Radius.circular(16),
              ),
              child: vendor.image.startsWith('http') 
                ? Image.network(
                    vendor.image,
                    width: cardImageSize + 20,
                    height: cardImageSize + 20,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Image.asset(
                      'assets/vendors/1.png',
                      width: cardImageSize + 20,
                      height: cardImageSize + 20,
                      fit: BoxFit.cover,
                    ),
                  )
                : Image.asset(
                    vendor.image.isNotEmpty ? 'assets/vendors/${vendor.image}' : 'assets/vendors/1.png',
                    width: cardImageSize + 20,
                    height: cardImageSize + 20,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Image.asset(
                      'assets/vendors/1.png',
                      width: cardImageSize + 20,
                      height: cardImageSize + 20,
                      fit: BoxFit.cover,
                    ),
                  ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            vendor.name,
                            style: TextStyle(
                              fontSize: cardFontSize,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.star,
                                color: Colors.green,
                                size: 12,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                vendor.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: Colors.green,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      vendor.description,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: isSmallScreen ? 11 : 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          color: Colors.orange,
                          size: isSmallScreen ? 12 : 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${vendor.distance} km',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: isSmallScreen ? 10 : 12,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(
                          Icons.access_time,
                          color: Colors.blue,
                          size: isSmallScreen ? 12 : 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '15-25 min',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: isSmallScreen ? 10 : 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
