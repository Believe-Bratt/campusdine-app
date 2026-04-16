import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/auth_provider.dart';
import '../models/navigation_provider.dart';

class NavDrawer extends StatelessWidget {
  const NavDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        return Drawer(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              UserAccountsDrawerHeader(
                accountName: Text(
                  auth.userName ?? 'Guest User',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                accountEmail: Text(auth.email ?? 'Sign in to access more features'),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Text(
                    (auth.userName ?? 'G').substring(0, 1).toUpperCase(),
                    style: TextStyle(
                      fontSize: 24,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.home),
                title: const Text('Home'),
                onTap: () {
                  Navigator.pop(context);
                  Provider.of<NavigationProvider>(context, listen: false).goToHome();
                },
              ),
              ListTile(
                leading: const Icon(Icons.person),
                title: const Text('Profile'),
                onTap: () {
                  Navigator.pop(context);
                  Provider.of<NavigationProvider>(context, listen: false).goToProfile();
                },
              ),
              ListTile(
                leading: const Icon(Icons.history),
                title: const Text('Orders'),
                onTap: () {
                  Navigator.pop(context);
                  Provider.of<NavigationProvider>(context, listen: false).goToOrders();
                },
              ),
              ListTile(
                leading: const Icon(Icons.payment),
                title: const Text('Payment Methods'),
                onTap: () {
                  Navigator.pop(context);
                  // Navigator.pushNamed(context, '/payment-methods');
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings),
                title: const Text('Settings'),
                onTap: () {
                  Navigator.pop(context);
                  // Navigator.pushNamed(context, '/settings');
                },
              ),
              const Divider(),
              if (auth.isAuthenticated)
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text('Logout', style: TextStyle(color: Colors.red)),
                  onTap: () async {
                     Navigator.pop(context);
                     await auth.logout();
                     if (context.mounted) {
                        Navigator.pushReplacementNamed(context, '/login');
                     }
                  },
                )
              else
                ListTile(
                  leading: const Icon(Icons.login),
                  title: const Text('Login'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/login');
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
