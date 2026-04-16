import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/cart_provider.dart';
import 'models/auth_provider.dart';
import 'models/order_provider.dart';
import 'models/payment_provider.dart';
import 'models/navigation_provider.dart';

import 'screens/onboarding/splash_screen.dart';
import 'screens/onboarding/intro_screen.dart';
import 'screens/onboarding/location_permission_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/customer/cart_screen.dart';
import 'screens/vendors/home_screen.dart';

import 'screens/delivery/delivery_home_screen.dart';
import 'screens/main_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/customer/order_tracking_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => PaymentProvider()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
      ],
      child: const CampusDineApp(),
    ),
  );
}

class CampusDineApp extends StatelessWidget {
  const CampusDineApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus Dine - Campus Food Delivery',
      theme: AppTheme.getTheme(),
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/intro': (context) => const IntroScreen(),
        '/location-permission': (context) => const LocationPermissionScreen(),
        '/main': (context) => const MainScreen(),
        '/cart': (context) => const CartScreen(),
        '/vendor-home': (context) {
          final authProvider = Provider.of<AuthProvider>(context, listen: false);
          if (authProvider.vendor != null) {
            return VendorHomeScreen(vendor: authProvider.vendor!);
          }
          return const LoginScreen();
        },
        '/delivery-home': (context) {
          final authProvider = Provider.of<AuthProvider>(context, listen: false);
          return authProvider.deliveryPartner != null
              ? DeliveryHomeScreen(deliveryPartner: authProvider.deliveryPartner!)
              : const LoginScreen();
        },
        '/forgot_password': (context) => const ForgotPasswordScreen(),
        '/login': (context) => const LoginScreen(),
        '/orders': (context) => const OrderTrackingScreen(),
        '/profile': (context) => const MainScreen(),
      },
    );
  }
}
