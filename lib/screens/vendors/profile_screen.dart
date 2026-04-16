import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import '../../models/vendor.dart';
import '../../models/auth_provider.dart';
import 'home_screen.dart';
import 'menu_screen.dart';
import 'orders_screen.dart';

class VendorProfileScreen extends StatefulWidget {
  final Vendor vendor;

  const VendorProfileScreen({super.key, required this.vendor});

  @override
  State<VendorProfileScreen> createState() => _VendorProfileScreenState();
}

class _VendorProfileScreenState extends State<VendorProfileScreen>
    with TickerProviderStateMixin {
  final int _currentIndex = 3; // Profile tab is selected
  final ImagePicker _imagePicker = ImagePicker();
  String? _selectedImagePath;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // Settings states
  bool _notificationsEnabled = true;
  bool _emailNotifications = true;
  bool _smsNotifications = false;
  bool _orderAlerts = true;
  bool _promotionalEmails = false;
  bool _locationSharing = true;
  bool _dataAnalytics = true;

  // Business hours
  final Map<String, Map<String, dynamic>> _businessHours = {
    'Monday': {'isOpen': true, 'openTime': '08:00', 'closeTime': '22:00'},
    'Tuesday': {'isOpen': true, 'openTime': '08:00', 'closeTime': '22:00'},
    'Wednesday': {'isOpen': true, 'openTime': '08:00', 'closeTime': '22:00'},
    'Thursday': {'isOpen': true, 'openTime': '08:00', 'closeTime': '22:00'},
    'Friday': {'isOpen': true, 'openTime': '08:00', 'closeTime': '23:00'},
    'Saturday': {'isOpen': true, 'openTime': '09:00', 'closeTime': '23:00'},
    'Sunday': {'isOpen': false, 'openTime': '10:00', 'closeTime': '21:00'},
  };

  // Payment methods
  final List<Map<String, dynamic>> _paymentMethods = [
    {'name': 'Mobile Money', 'enabled': true, 'icon': Icons.phone_android},
    {'name': 'Bank Transfer', 'enabled': true, 'icon': Icons.account_balance},
    {'name': 'Cash on Delivery', 'enabled': true, 'icon': Icons.money},
    {'name': 'Credit/Debit Card', 'enabled': false, 'icon': Icons.credit_card},
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: CustomScrollView(
          slivers: [
            _buildSliverAppBar(isSmallScreen),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildBusinessSettings(),
                    const SizedBox(height: 16),
                    _buildProfileSettings(),
                    const SizedBox(height: 16),
                    _buildSupportSection(),
                    const SizedBox(height: 100), // Space for bottom nav
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildSliverAppBar(bool isSmallScreen) {
    return SliverAppBar(
      expandedHeight: isSmallScreen ? 200 : 240,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.orange,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.orange, Colors.orange.withValues(alpha: 0.8)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: _showImagePicker,
                        child: Container(
                          width: isSmallScreen ? 70 : 80,
                          height: isSmallScreen ? 70 : 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 10,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: isSmallScreen ? 32 : 37,
                                backgroundImage: _selectedImagePath != null
                                    ? FileImage(File(_selectedImagePath!))
                                    : AssetImage(
                                            'assets/vendors/${widget.vendor.id}.png',
                                          )
                                          as ImageProvider,
                                onBackgroundImageError: (_, __) {},
                                child:
                                    widget.vendor.image.isEmpty &&
                                        _selectedImagePath == null
                                    ? Icon(
                                        Icons.restaurant,
                                        color: Colors.white,
                                        size: isSmallScreen ? 30 : 35,
                                      )
                                    : null,
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt,
                                    color: Colors.orange,
                                    size: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: isSmallScreen ? 16 : 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.vendor.name,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isSmallScreen ? 20 : 24,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Manage your profile and business settings',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.edit, color: Colors.white),
          onPressed: _showEditProfileDialog,
          tooltip: 'Edit profile',
        ),
        IconButton(
          icon: const Icon(Icons.more_vert, color: Colors.white),
          onPressed: _showMoreOptions,
          tooltip: 'More options',
        ),
      ],
    );
  }

  Widget _buildBusinessSettings() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.business, color: Colors.orange, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Business Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSettingsItem(
            Icons.store,
            'Business Information',
            'Update your business details',
            () => _showBusinessInfoDialog(),
          ),
          _buildSettingsItem(
            Icons.schedule,
            'Operating Hours',
            'Set your business hours',
            () => _showOperatingHoursDialog(),
          ),
          _buildSettingsItem(
            Icons.location_on,
            'Business Location',
            'Update your address',
            () => _showLocationDialog(),
          ),
          _buildSettingsItem(
            Icons.payment,
            'Payment Methods',
            'Manage payment options',
            () => _showPaymentMethodsDialog(),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSettings() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.person, color: Colors.orange, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Profile Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSettingsItem(
            Icons.person_outline,
            'Personal Information',
            'Update your personal details',
            () => _showEditProfileDialog(),
          ),
          _buildSettingsItem(
            Icons.lock,
            'Change Password',
            'Update your account password',
            () => _showChangePasswordDialog(),
          ),
          _buildSettingsItem(
            Icons.notifications,
            'Notifications',
            'Manage notification preferences',
            () => _showNotificationSettings(),
          ),
          _buildSettingsItem(
            Icons.privacy_tip,
            'Privacy Settings',
            'Control your privacy options',
            () => _showPrivacySettings(),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.help_outline, color: Colors.orange, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Support & Legal',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSettingsItem(
            Icons.help,
            'Help Center',
            'Get help and support',
            () => _showHelpCenter(),
          ),
          _buildSettingsItem(
            Icons.feedback,
            'Send Feedback',
            'Share your thoughts with us',
            () => _showFeedbackDialog(),
          ),
          _buildSettingsItem(
            Icons.description,
            'Terms & Conditions',
            'Read our terms of service',
            () => _showTermsAndConditions(),
          ),
          _buildSettingsItem(
            Icons.policy,
            'Privacy Policy',
            'Read our privacy policy',
            () => _showPrivacyPolicy(),
          ),
          const SizedBox(height: 16),
          _buildLogoutButton(),
        ],
      ),
    );
  }

  Widget _buildSettingsItem(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.grey[600], size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: Colors.grey[400], size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _showLogoutDialog,
        icon: const Icon(Icons.logout),
        label: const Text('Logout'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => VendorHomeScreen(vendor: widget.vendor),
              ),
            );
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => VendorMenuScreen(vendor: widget.vendor),
              ),
            );
          } else if (index == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    VendorOrdersScreen(vendor: widget.vendor),
              ),
            );
          }
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.orange,
        unselectedItemColor: Colors.grey,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        elevation: 0,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.restaurant_menu_outlined),
            activeIcon: Icon(Icons.restaurant_menu),
            label: 'Menu',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outlined),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // Image picker functionality
  void _showImagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text(
                      'Update Profile Picture',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              Navigator.pop(context);
                              final XFile? image = await _imagePicker.pickImage(
                                source: ImageSource.camera,
                                maxWidth: 800,
                                maxHeight: 800,
                                imageQuality: 80,
                              );
                              if (image != null) {
                                setState(() {
                                  _selectedImagePath = image.path;
                                });
                                _showSuccessSnackBar(
                                  'Profile picture updated successfully!',
                                );
                              }
                            },
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Camera'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              Navigator.pop(context);
                              final XFile? image = await _imagePicker.pickImage(
                                source: ImageSource.gallery,
                                maxWidth: 800,
                                maxHeight: 800,
                                imageQuality: 80,
                              );
                              if (image != null) {
                                setState(() {
                                  _selectedImagePath = image.path;
                                });
                                _showSuccessSnackBar(
                                  'Profile picture updated successfully!',
                                );
                              }
                            },
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Gallery'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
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
      ),
    );
  }

  // Business Information Dialog
  void _showBusinessInfoDialog() {
    final nameController = TextEditingController(text: widget.vendor.name);
    final descController = TextEditingController(text: widget.vendor.description);
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final auth = Provider.of<AuthProvider>(context, listen: false);
          
          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.business, color: Colors.orange),
                const SizedBox(width: 8),
                const Text('Business Information'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Business Name',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.store),
                    ),
                    enabled: !isLoading,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: descController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.description),
                    ),
                    maxLines: 3,
                    enabled: !isLoading,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isLoading ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isLoading
                    ? null
                    : () async {
                        if (nameController.text.trim().isEmpty) {
                          _showErrorSnackBar('Business name cannot be empty');
                          return;
                        }

                        setDialogState(() => isLoading = true);

                        final result = await auth.updateProfile({
                          'shop_name': nameController.text.trim(),
                          'description': descController.text.trim(),
                        });

                        if (context.mounted) {
                          setDialogState(() => isLoading = false);
                          Navigator.pop(context);

                          if (result['success'] == true) {
                            _showSuccessSnackBar('Business information updated successfully!');
                            // Note: Local UI might need refresh if not listening to Provider
                          } else {
                            _showErrorSnackBar(result['message'] ?? 'Failed to update business info');
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  // Operating Hours Dialog
  void _showOperatingHoursDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.schedule, color: Colors.orange),
              const SizedBox(width: 8),
              const Text('Operating Hours'),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _businessHours.entries.map((entry) {
                  final day = entry.key;
                  final hours = entry.value;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  day,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Switch(
                                value: hours['isOpen'],
                                onChanged: (value) {
                                  setDialogState(() {
                                    _businessHours[day]!['isOpen'] = value;
                                  });
                                },
                                activeColor: Colors.orange,
                              ),
                            ],
                          ),
                          if (hours['isOpen']) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextButton(
                                    onPressed: () => _selectTime(
                                      context,
                                      day,
                                      'openTime',
                                      setDialogState,
                                    ),
                                    child: Text('Open: ${hours['openTime']}'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextButton(
                                    onPressed: () => _selectTime(
                                      context,
                                      day,
                                      'closeTime',
                                      setDialogState,
                                    ),
                                    child: Text('Close: ${hours['closeTime']}'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Operating hours updated successfully!');
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  // Time picker helper
  Future<void> _selectTime(
    BuildContext context,
    String day,
    String timeType,
    StateSetter setDialogState,
  ) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setDialogState(() {
        _businessHours[day]![timeType] =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  // Location Dialog
  void _showLocationDialog() {
    final addressController = TextEditingController(text: 'Accra, Ghana');
    final cityController = TextEditingController(text: 'Accra');
    final regionController = TextEditingController(text: 'Greater Accra');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.location_on, color: Colors.orange),
            const SizedBox(width: 8),
            const Text('Business Location'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: addressController,
              decoration: const InputDecoration(
                labelText: 'Street Address',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.home),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: cityController,
              decoration: const InputDecoration(
                labelText: 'City',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.location_city),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: regionController,
              decoration: const InputDecoration(
                labelText: 'Region',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.map),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                _showSuccessSnackBar('Location updated from GPS!');
              },
              icon: const Icon(Icons.my_location),
              label: const Text('Use Current Location'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showSuccessSnackBar('Business location updated successfully!');
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Save Location'),
          ),
        ],
      ),
    );
  }

  // Payment Methods Dialog
  void _showPaymentMethodsDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.payment, color: Colors.orange),
              const SizedBox(width: 8),
              const Text('Payment Methods'),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _paymentMethods.map((method) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: SwitchListTile(
                    title: Text(method['name']),
                    subtitle: Text(method['enabled'] ? 'Enabled' : 'Disabled'),
                    value: method['enabled'],
                    onChanged: (value) {
                      setDialogState(() {
                        method['enabled'] = value;
                      });
                    },
                    secondary: Icon(method['icon'], color: Colors.orange),
                    activeColor: Colors.orange,
                  ),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Payment methods updated successfully!');
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  // Profile Edit Dialog
  void _showEditProfileDialog() {
    final nameController = TextEditingController(text: widget.vendor.name);
    final descController = TextEditingController(
      text: widget.vendor.description,
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.person, color: Colors.orange),
            const SizedBox(width: 8),
            const Text('Edit Profile'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Business Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.business),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showSuccessSnackBar('Profile updated successfully!');
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  // Change Password Dialog
  void _showChangePasswordDialog() {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool obscureCurrentPassword = true;
    bool obscureNewPassword = true;
    bool obscureConfirmPassword = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.lock, color: Colors.orange),
              const SizedBox(width: 8),
              const Text('Change Password'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currentPasswordController,
                obscureText: obscureCurrentPassword,
                decoration: InputDecoration(
                  labelText: 'Current Password',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscureCurrentPassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                    onPressed: () => setDialogState(
                      () => obscureCurrentPassword = !obscureCurrentPassword,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: newPasswordController,
                obscureText: obscureNewPassword,
                decoration: InputDecoration(
                  labelText: 'New Password',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscureNewPassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                    onPressed: () => setDialogState(
                      () => obscureNewPassword = !obscureNewPassword,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: confirmPasswordController,
                obscureText: obscureConfirmPassword,
                decoration: InputDecoration(
                  labelText: 'Confirm New Password',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscureConfirmPassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                    onPressed: () => setDialogState(
                      () => obscureConfirmPassword = !obscureConfirmPassword,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (newPasswordController.text ==
                    confirmPasswordController.text) {
                  Navigator.pop(context);
                  _showSuccessSnackBar('Password changed successfully!');
                } else {
                  _showErrorSnackBar('Passwords do not match!');
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Change Password'),
            ),
          ],
        ),
      ),
    );
  }

  // Notification Settings Dialog
  void _showNotificationSettings() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.notifications, color: Colors.orange),
              const SizedBox(width: 8),
              const Text('Notification Settings'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Push Notifications'),
                subtitle: const Text('Receive push notifications'),
                value: _notificationsEnabled,
                onChanged: (value) =>
                    setDialogState(() => _notificationsEnabled = value),
                activeColor: Colors.orange,
              ),
              SwitchListTile(
                title: const Text('Email Notifications'),
                subtitle: const Text('Receive email notifications'),
                value: _emailNotifications,
                onChanged: (value) =>
                    setDialogState(() => _emailNotifications = value),
                activeColor: Colors.orange,
              ),
              SwitchListTile(
                title: const Text('SMS Notifications'),
                subtitle: const Text('Receive SMS notifications'),
                value: _smsNotifications,
                onChanged: (value) =>
                    setDialogState(() => _smsNotifications = value),
                activeColor: Colors.orange,
              ),
              SwitchListTile(
                title: const Text('Order Alerts'),
                subtitle: const Text('Get notified of new orders'),
                value: _orderAlerts,
                onChanged: (value) =>
                    setDialogState(() => _orderAlerts = value),
                activeColor: Colors.orange,
              ),
              SwitchListTile(
                title: const Text('Promotional Emails'),
                subtitle: const Text('Receive promotional content'),
                value: _promotionalEmails,
                onChanged: (value) =>
                    setDialogState(() => _promotionalEmails = value),
                activeColor: Colors.orange,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Notification settings updated!');
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Save Settings'),
            ),
          ],
        ),
      ),
    );
  }

  // Privacy Settings Dialog
  void _showPrivacySettings() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.privacy_tip, color: Colors.orange),
              const SizedBox(width: 8),
              const Text('Privacy Settings'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Location Sharing'),
                subtitle: const Text('Share location with customers'),
                value: _locationSharing,
                onChanged: (value) =>
                    setDialogState(() => _locationSharing = value),
                activeColor: Colors.orange,
              ),
              SwitchListTile(
                title: const Text('Data Analytics'),
                subtitle: const Text('Allow data collection for analytics'),
                value: _dataAnalytics,
                onChanged: (value) =>
                    setDialogState(() => _dataAnalytics = value),
                activeColor: Colors.orange,
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.download, color: Colors.blue),
                title: const Text('Download My Data'),
                subtitle: const Text('Get a copy of your data'),
                onTap: () {
                  Navigator.pop(context);
                  _showSuccessSnackBar(
                    'Data export started. You will receive an email shortly.',
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_forever, color: Colors.red),
                title: const Text('Delete Account'),
                subtitle: const Text('Permanently delete your account'),
                onTap: () {
                  Navigator.pop(context);
                  _showDeleteAccountDialog();
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Privacy settings updated!');
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Save Settings'),
            ),
          ],
        ),
      ),
    );
  }

  // Delete Account Dialog
  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'This action is irreversible. All your business data, order history, and menu items will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close confirmation dialog
              
              // Show loading
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => const Center(child: CircularProgressIndicator()),
              );

              try {
                final auth = Provider.of<AuthProvider>(context, listen: false);
                final success = await auth.deleteAccount().timeout(
                  const Duration(seconds: 15),
                  onTimeout: () => false,
                );
                
                if (context.mounted) {
                  Navigator.pop(context); // Close loading dialog
                  if (success) {
                    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Account deleted successfully')),
                    );
                  } else {
                    _showErrorSnackBar('Failed to delete account. Please check your connection.');
                  }
                }
              } catch (e) {
                if (context.mounted) {
                  Navigator.pop(context); // Close loading dialog
                  _showErrorSnackBar('Error: ${e.toString()}');
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // Help Center
  void _showHelpCenter() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.help, color: Colors.orange),
            const SizedBox(width: 8),
            const Text('Help Center'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // CALL SUPPORT
            ListTile(
              leading: const Icon(Icons.phone, color: Colors.green),
              title: const Text('Call Support'),
              subtitle: const Text('+233 55 809 2525'),
              onTap: () async {
                Navigator.pop(context);

                final Uri phoneUri = Uri(scheme: 'tel', path: '+233558092525');

                if (await canLaunchUrl(phoneUri)) {
                  await launchUrl(
                    phoneUri,
                    mode: LaunchMode.externalApplication,
                  );
                } else {
                  _showErrorSnackBar('Dialer app not available');
                }
              },
            ),

            // EMAIL SUPPORT
            ListTile(
              leading: const Icon(Icons.email, color: Colors.blue),
              title: const Text('Email Support'),
              subtitle: const Text('support@campusdine.com'),
              onTap: () async {
                Navigator.pop(context);

                final Uri emailUri = Uri(
                  scheme: 'mailto',
                  path: 'support@campusdine.com',
                  query: 'subject=Campus Dine Support Request',
                );

                if (await canLaunchUrl(emailUri)) {
                  await launchUrl(
                    emailUri,
                    mode: LaunchMode.externalApplication,
                  );
                } else {
                  _showErrorSnackBar('No email app installed');
                }
              },
            ),

            // WHATSAPP LIVE CHAT
            ListTile(
              leading: const Icon(Icons.chat, color: Colors.purple),
              title: const Text('Live Chat'),
              subtitle: const Text('Chat with our support team'),
              onTap: () async {
                Navigator.pop(context);

                final String phone =
                    '233558092525'; // WhatsApp number WITHOUT +
                final String message = Uri.encodeComponent(
                  'Hello, I need help with CampusDine.',
                );

                final Uri whatsappUri = Uri.parse(
                  'https://wa.me/$phone?text=$message',
                );

                if (await canLaunchUrl(whatsappUri)) {
                  await launchUrl(
                    whatsappUri,
                    mode: LaunchMode.externalApplication,
                  );
                } else {
                  _showErrorSnackBar('WhatsApp not installed on this device');
                }
              },
            ),

            // FAQ
            ListTile(
              leading: const Icon(Icons.book, color: Colors.orange),
              title: const Text('FAQ'),
              subtitle: const Text('Frequently asked questions'),
              onTap: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Opening FAQ...');
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // Feedback Dialog
  void _showFeedbackDialog() {
    final feedbackController = TextEditingController();
    int rating = 5;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.feedback, color: Colors.orange),
              const SizedBox(width: 8),
              const Text('Send Feedback'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Rate your experience:'),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return IconButton(
                    icon: Icon(
                      index < rating ? Icons.star : Icons.star_border,
                      color: Colors.orange,
                    ),
                    onPressed: () => setDialogState(() => rating = index + 1),
                  );
                }),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: feedbackController,
                decoration: const InputDecoration(
                  labelText: 'Your feedback',
                  border: OutlineInputBorder(),
                  hintText: 'Tell us about your experience...',
                ),
                maxLines: 4,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Thank you for your feedback!');
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Send Feedback'),
            ),
          ],
        ),
      ),
    );
  }

  // Terms and Conditions
  void _showTermsAndConditions() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Terms & Conditions'),
        content: const SingleChildScrollView(
          child: Text('''1. Acceptance of Terms
By using CampusDine vendor services, you agree to these terms.

2. Vendor Responsibilities
- Provide accurate menu information
- Maintain food quality and safety standards
- Process orders in a timely manner
- Comply with local health regulations

3. Payment Terms
- Commission fees apply to all orders
- Payments are processed weekly
- Refunds are handled according to our policy

4. Account Termination
We reserve the right to terminate accounts that violate our terms.

5. Liability
CampusDine is not liable for issues arising from vendor services.

For complete terms, visit our website.'''),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showSuccessSnackBar('Terms accepted');
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Accept'),
          ),
        ],
      ),
    );
  }

  // Privacy Policy
  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const SingleChildScrollView(
          child: Text('''CampusDine Privacy Policy

1. Information We Collect
- Business information and contact details
- Order and transaction data
- Location data for delivery services
- Usage analytics and app performance data

2. How We Use Your Information
- To provide vendor services
- To process payments
- To improve our platform
- To communicate important updates

3. Information Sharing
- We do not sell your personal information
- Data may be shared with delivery partners
- Anonymous analytics may be used for research

4. Data Security
- We use industry-standard encryption
- Regular security audits are conducted
- Access is limited to authorized personnel

5. Your Rights
- Access your data
- Request data deletion
- Opt-out of marketing communications

Contact us at privacy@easyeat.com for questions.'''),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // More Options Menu
  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.share),
                title: const Text('Share Profile'),
                onTap: () {
                  Navigator.pop(context);
                  _shareProfile();
                },
              ),
              ListTile(
                leading: const Icon(Icons.qr_code),
                title: const Text('QR Code'),
                onTap: () {
                  Navigator.pop(context);
                  _showQRCode();
                },
              ),
              ListTile(
                leading: const Icon(Icons.download),
                title: const Text('Export Data'),
                onTap: () {
                  Navigator.pop(context);
                  _exportData();
                },
              ),
              ListTile(
                leading: const Icon(Icons.backup),
                title: const Text('Backup Settings'),
                onTap: () {
                  Navigator.pop(context);
                  _backupSettings();
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // Share Profile
  void _shareProfile() {
    final profileText =
        '''
Check out ${widget.vendor.name} on CampusDine!
Download CampusDine app to order now!
''';

    Clipboard.setData(ClipboardData(text: profileText));
    _showSuccessSnackBar('Profile information copied to clipboard!');
  }

  // Show QR Code
  void _showQRCode() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('QR Code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text(
                  'QR CODE\n(Generated)',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Customers can scan this QR code to view your menu',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showSuccessSnackBar('QR Code saved to gallery!');
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Save QR Code'),
          ),
        ],
      ),
    );
  }

  // Export Data
  void _exportData() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Data'),
        content: const Text(
          'Your data export will include:\n\n'
          '• Business information\n'
          '• Menu items\n'
          '• Order history\n'
          '• Settings\n\n'
          'The export will be sent to your registered email address.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showSuccessSnackBar(
                'Data export started. Check your email in a few minutes.',
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Start Export'),
          ),
        ],
      ),
    );
  }

  // Backup Settings
  void _backupSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Backup Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.cloud_upload, color: Colors.blue),
              title: const Text('Backup to Cloud'),
              subtitle: const Text('Save settings to cloud storage'),
              onTap: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Settings backed up to cloud!');
              },
            ),
            ListTile(
              leading: const Icon(Icons.cloud_download, color: Colors.green),
              title: const Text('Restore from Cloud'),
              subtitle: const Text('Restore previous settings'),
              onTap: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Settings restored from cloud!');
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // Logout Dialog
  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).popUntil((route) => route.isFirst);
              _showSuccessSnackBar('Logged out successfully');
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  // Helper methods for showing snackbars
  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
