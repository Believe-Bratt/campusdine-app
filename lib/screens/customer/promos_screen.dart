import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class PromosScreen extends StatelessWidget {
  const PromosScreen({super.key});

  // Mock data
  final List<Map<String, dynamic>> _promos = const [
    {
      'code': 'CEPE20',
      'title': '20% Off at CEPE Market',
      'description': 'Valid on orders above ₵50',
      'expiry': 'Ends in 2 days',
      'icon': Icons.nightlight_round,
      'color': Colors.indigo,
    },
    {
      'code': 'FIRSTEAT',
      'title': '₵10 Off Your First Order',
      'description': 'Welcome to Easy Eat!',
      'expiry': 'No expiry',
      'icon': Icons.celebration,
      'color': Colors.orange,
    },
    {
      'code': 'FREESHIP',
      'title': 'Free Delivery at Night',
      'description': 'For selected vendors only',
      'expiry': 'Ends tonight',
      'icon': Icons.delivery_dining,
      'color': Colors.green,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Promotions',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _promos.length,
        itemBuilder: (context, index) {
          final promo = _promos[index];
          return _buildPromoCard(context, promo, index);
        },
      ),
    );
  }

  Widget _buildPromoCard(
    BuildContext context,
    Map<String, dynamic> promo,
    int index,
  ) {
    return Container(
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                Positioned(
                  right: -30,
                  top: -30,
                  child: CircleAvatar(
                    radius: 60,
                    backgroundColor: (promo['color'] as Color).withValues(
                      alpha: 0.1,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: (promo['color'] as Color).withValues(
                                alpha: 0.1,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              promo['icon'],
                              color: promo['color'],
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  promo['title'],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  promo['description'],
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.grey[300]!,
                                width: 1,
                                style: BorderStyle.solid,
                              ),
                            ),
                            child: Text(
                              promo['code'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          Text(
                            promo['expiry'],
                            style: TextStyle(
                              color: Colors.red[400],
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(delay: (index * 150).ms)
        .scale(begin: const Offset(0.95, 0.95));
  }
}
