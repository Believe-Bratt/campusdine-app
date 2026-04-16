import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets/nav_drawer.dart';
import 'customer/home_screen.dart';
import 'customer/cart_screen.dart';
import 'customer/order_tracking_screen.dart';
import 'customer/profile_screen.dart';
import 'package:provider/provider.dart';
import '../models/navigation_provider.dart';
import '../widgets/lazy_indexed_stack.dart';

// Placeholder screens for now, to be replaced or implemented properly
class PlaceholderScreen extends StatelessWidget {
  final String title;
  final IconData icon;

  const PlaceholderScreen({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            const Text('Coming Soon'),
          ],
        ),
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final List<Widget> _screens = [
    const HomeScreen(),
    const OrderTrackingScreen(),
    const CartScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final navProvider = Provider.of<NavigationProvider>(context);
    // AnnotatedRegion for status bar styling
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        // We can make the drawer accessible from here if we want a hamburger menu on the AppBars of children
        // But traditionally, if child screens have their own AppBars, they need to handle the drawer opening.
        // However, we can put the Drawer here.
        drawer: const NavDrawer(),
        body: LazyIndexedStack(
          index: navProvider.selectedIndex,
          children: _screens,
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: navProvider.selectedIndex,
          onDestinationSelected: navProvider.setIndex,
          backgroundColor: Colors.white,
          elevation: 3,
          indicatorColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
          destinations: const [
             NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
             NavigationDestination(
              icon: Icon(Icons.delivery_dining_outlined),
              selectedIcon: Icon(Icons.delivery_dining),
              label: 'Track Order',
            ),
             NavigationDestination(
              icon: Icon(Icons.shopping_cart_outlined),
              selectedIcon: Icon(Icons.shopping_cart),
              label: 'Cart',
            ),
             NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
