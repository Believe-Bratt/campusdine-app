import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/auth_provider.dart';

class ModeSwitchButton extends StatelessWidget {
  final Color? color;
  final bool isDashboardMode;

  const ModeSwitchButton({
    super.key,
    this.color,
    this.isDashboardMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        // Show if user has vendor/delivery capability (even if currently in student mode)
        final hasVendorProfile = auth.vendor_id != null;
        final hasDeliveryProfile = auth.delivery_partner_id != null;
        
        // Removed early return to show button to everyone

        final isCurrentlyInDashboard = isDashboardMode;
        // Removed unused isVendorRole
        final themeColor = color ?? Theme.of(context).primaryColor;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: ActionChip(
            onPressed: () {
              if (isCurrentlyInDashboard) {
                // Switch to Customer View
                Navigator.pushNamedAndRemoveUntil(context, '/main', (route) => false);
              } else {
                // Switch to respective Dashboard
                if (hasVendorProfile) {
                  Navigator.pushNamedAndRemoveUntil(context, '/vendor-home', (route) => false);
                } else if (hasDeliveryProfile) {
                  Navigator.pushNamedAndRemoveUntil(context, '/delivery-home', (route) => false);
                } else {
                  // Show message if user has no vendor/delivery profile
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('You do not have a vendor or delivery profile yet.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              }
            },
            avatar: Icon(
              isCurrentlyInDashboard 
                ? Icons.person_outline 
                : (hasVendorProfile ? Icons.storefront : Icons.delivery_dining),
              size: 16,
              color: isCurrentlyInDashboard ? Colors.white : themeColor,
            ),
            label: Text(
              isCurrentlyInDashboard 
                ? 'Customer View' 
                : (hasVendorProfile 
                    ? 'Vendor Dashboard' 
                    : (hasDeliveryProfile ? 'Delivery Dashboard' : 'Dashboard')),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isCurrentlyInDashboard ? Colors.white : themeColor,
              ),
            ),
            backgroundColor: isCurrentlyInDashboard ? themeColor : themeColor.withValues(alpha: 0.1),
            side: BorderSide(
              color: isCurrentlyInDashboard ? Colors.transparent : themeColor.withValues(alpha: 0.3),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
        );
      },
    );
  }
}
