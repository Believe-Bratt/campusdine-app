import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  // Mock data as API might return different structures or be empty
  final List<Map<String, String>> _methods = [
    {
      'id': '1',
      'type': 'card',
      'provider': 'Visa',
      'last4': '4242',
      'expiry': '12/25',
    },
    {
      'id': '2',
      'type': 'momo',
      'provider': 'MTN MoMo',
      'phone': '054 **** 123',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Payment Methods', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _methods.length,
        itemBuilder: (context, index) {
          final method = _methods[index];
          return _buildPaymentCard(method, index);
        },
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(20),
        child: ElevatedButton.icon(
          onPressed: () => _showAddPaymentMethod(),
          icon: const Icon(Icons.add_card),
          label: const Text('Add Payment Method', style: TextStyle(fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentCard(Map<String, String> method, int index) {
    final isCard = method['type'] == 'card';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: isCard 
          ? LinearGradient(
              colors: [Theme.of(context).primaryColor, Theme.of(context).primaryColor.withValues(alpha:0.8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
          : null,
        color: isCard ? null : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha:0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                isCard ? Icons.credit_card_rounded : Icons.account_balance_wallet_rounded, 
                color: isCard ? Colors.white : Theme.of(context).primaryColor,
                size: 32,
              ),
              Image.network(
                isCard 
                  ? 'https://upload.wikimedia.org/wikipedia/commons/thumb/5/5e/Visa_Inc._logo.svg/2560px-Visa_Inc._logo.svg.png'
                  : 'https://upload.wikimedia.org/wikipedia/commons/thumb/9/93/MTN_Logo.svg/1024px-MTN_Logo.svg.png',
                height: 20,
                color: isCard ? Colors.white : null,
                errorBuilder: (_, __, ___) => const SizedBox(),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Text(
            isCard ? '**** **** **** ${method['last4']}' : method['phone']!,
            style: TextStyle(
              color: isCard ? Colors.white : Colors.black87,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                method['provider']!,
                style: TextStyle(color: isCard ? Colors.white70 : Colors.grey[600]),
              ),
              if (isCard)
                Text(
                  'Expires ${method['expiry']}',
                  style: const TextStyle(color: Colors.white70),
                ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: (index * 200).ms).slideY(begin: 0.2, end: 0);
  }

  void _showAddPaymentMethod() {
    // Navigate to a more complex form or show options
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Adding payment method functionality coming soon!')),
    );
  }
}
