import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/auth_provider.dart';
import '../screens/auth/login_screen.dart';

class EnhancedAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final VoidCallback? onBack;
  final bool showBackButton;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? elevation;
  final Widget? leading;
  final bool showProfileIcon;
  final VoidCallback? onProfileTap;

  const EnhancedAppBar({
    super.key,
    required this.title,
    this.actions,
    this.onBack,
    this.showBackButton = true,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation,
    this.leading,
    this.showProfileIcon = true,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Row(
        children: [
          // App Logo
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Image.asset(
              'assets/logo.png',
              height: 24,
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.restaurant,
                color: foregroundColor ?? Colors.white,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // App Name and Title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Campus Dine',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: foregroundColor ?? Colors.white,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: foregroundColor ?? Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      backgroundColor: backgroundColor ?? Theme.of(context).primaryColor,
      foregroundColor: foregroundColor ?? Colors.white,
      elevation: elevation ?? 2,
      centerTitle: false,
      leading: showBackButton
          ? (leading ??
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios),
                  onPressed: onBack ?? () => Navigator.of(context).pop(),
                ))
          : null,
      actions: [
        if (showProfileIcon) ...[
          Consumer<AuthProvider>(
            builder: (context, auth, child) {
              if (auth.isAuthenticated) {
                return IconButton(
                  icon: const Icon(Icons.account_circle, size: 28),
                  onPressed:
                      onProfileTap ??
                      () {
                        // Show profile options
                        _showProfileMenu(context, auth);
                      },
                );
              } else {
                return IconButton(
                  icon: const Icon(Icons.login, size: 24),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                    );
                  },
                );
              }
            },
          ),
        ],
        if (actions != null) ...actions!,
      ],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(0)),
      ),
    );
  }

  void _showProfileMenu(BuildContext context, AuthProvider auth) {
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromPoints(
          overlay.localToGlobal(Offset.zero),
          overlay.localToGlobal(overlay.size.bottomRight(Offset.zero)),
        ),
        overlay.localToGlobal(Offset.zero) & overlay.size,
      ),
      items: [
        PopupMenuItem(
          onTap: () {
            // Navigate to profile screen based on user type
            switch (auth.userType) {
              case 'student':
                // Navigate to student profile - using home for now
                Navigator.pushNamed(context, '/main');
                break;
              case 'vendor':
                Navigator.pushNamed(context, '/vendor-profile');
                break;
              case 'deliveryPartner':
                Navigator.pushNamed(context, '/delivery-profile');
                break;
              default:
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Profile feature coming soon')),
                );
            }
          },
          child: const ListTile(
            leading: Icon(Icons.person),
            title: Text('Profile'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        if (auth.userType == 'vendor' || auth.userType == 'deliveryPartner')
          PopupMenuItem(
            onTap: () {
              // Switch to customer mode
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/home',
                (route) => false,
              );
            },
            child: const ListTile(
              leading: Icon(Icons.switch_account),
              title: Text('Switch to Customer'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        PopupMenuItem(
          onTap: () async {
            await auth.logout();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Logged out successfully'),
                  backgroundColor: Colors.green,
                ),
              );
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (route) => false,
              );
            }
          },
          child: const ListTile(
            leading: Icon(Icons.logout, color: Colors.red),
            title: Text('Logout', style: TextStyle(color: Colors.red)),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
