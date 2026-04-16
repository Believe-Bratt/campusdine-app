import 'dart:math';
import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/order.dart';
import '../main_screen.dart';
import '../../models/navigation_provider.dart';
import 'package:provider/provider.dart';

class OrderConfirmationScreen extends StatefulWidget {
  final Order order;

  const OrderConfirmationScreen({super.key, required this.order});

  @override
  State<OrderConfirmationScreen> createState() => _OrderConfirmationScreenState();
}

class _OrderConfirmationScreenState extends State<OrderConfirmationScreen> {
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    _confettiController.play();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  /// Navigate to MainScreen and switch to the given tab index.
  /// Uses pushAndRemoveUntil so the user can't go back to this screen.
  void _goToMain(int tabIndex) {
    final navProvider = Provider.of<NavigationProvider>(context, listen: false);
    navProvider.setIndex(tabIndex);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        alignment: Alignment.center,
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 60),

                // Success Icon
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded, color: Colors.green, size: 60),
                ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),

                const SizedBox(height: 24),

                const Text(
                  'Order Placed!',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2, end: 0),

                const SizedBox(height: 8),
                Text(
                  'Order #${widget.order.id}',
                  style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                ).animate().fadeIn(delay: 400.ms),

                const SizedBox(height: 32),

                // Order Summary Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Column(
                    children: [
                      // Amount row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Amount',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                          ),
                          Text(
                            'GHS ${widget.order.totalAmount.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ],
                      ),

                      // Customer details
                      if (widget.order.customerName.isNotEmpty) ...[
                        const Divider(height: 20),
                        _infoRow(Icons.person_outline, widget.order.customerName),
                        const SizedBox(height: 6),
                        _infoRow(Icons.phone_outlined, widget.order.phoneNumber),
                        const SizedBox(height: 6),
                        _infoRow(
                          widget.order.deliveryMethod == 'Pickup'
                              ? Icons.store
                              : Icons.delivery_dining,
                          '${widget.order.deliveryMethod} • ${widget.order.address}',
                          expand: true,
                        ),
                        const SizedBox(height: 6),
                        _infoRow(Icons.payment, widget.order.paymentMethod),
                      ],
                    ],
                  ),
                ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1, end: 0),

                const SizedBox(height: 24),

                // What's Next Section
                Align(
                  alignment: Alignment.centerLeft,
                  child: const Text(
                    'What\'s Next?',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ).animate().fadeIn(delay: 600.ms),

                const SizedBox(height: 16),

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.restaurant, color: Colors.orange),
                  ),
                  title: const Text('Preparing your food', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('The vendor has received your order.'),
                ).animate().fadeIn(delay: 700.ms).slideX(begin: 0.1, end: 0),

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.delivery_dining, color: Colors.blue),
                  ),
                  title: const Text('Delivery Partner', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('A rider will be assigned soon.'),
                ).animate().fadeIn(delay: 800.ms).slideX(begin: 0.1, end: 0),

                const SizedBox(height: 48),

                // Track Order Button — goes to tab index 1
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _goToMain(1),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text('Track Order'),
                  ),
                ).animate().fadeIn(delay: 1000.ms).scale(),

                const SizedBox(height: 16),

                // Back to Home — goes to tab index 0
                TextButton(
                  onPressed: () => _goToMain(0),
                  child: const Text('Back to Home', style: TextStyle(fontSize: 16)),
                ).animate().fadeIn(delay: 1100.ms),
              ],
            ),
          ),

          // Confetti Overlay
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirection: pi / 2,
              maxBlastForce: 5,
              minBlastForce: 2,
              emissionFrequency: 0.05,
              numberOfParticles: 20,
              gravity: 0.2,
              colors: const [Colors.green, Colors.blue, Colors.pink, Colors.orange, Colors.purple],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text, {bool expand = false}) {
    final content = Text(
      text,
      style: TextStyle(fontSize: 14, color: Colors.grey[700]),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.grey[500]),
        const SizedBox(width: 8),
        expand ? Expanded(child: content) : Flexible(child: content),
      ],
    );
  }
}
