import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../models/delivery_partner.dart';
import '../../models/auth_provider.dart';
import 'delivery_home_screen.dart';
import 'delivery_orders_screen.dart';
import 'delivery_earnings_screen.dart';
import '../../services/api_service.dart';

class DeliveryProfileScreen extends StatefulWidget {
  final DeliveryPartner deliveryPartner;

  const DeliveryProfileScreen({super.key, required this.deliveryPartner});

  @override
  State<DeliveryProfileScreen> createState() => _DeliveryProfileScreenState();
}

class _DeliveryProfileScreenState extends State<DeliveryProfileScreen> with TickerProviderStateMixin {
  final int _currentIndex = 3; // Profile tab is selected
  final ImagePicker _imagePicker = ImagePicker();
  String? _selectedImagePath;
  late DeliveryPartner _currentPartner;
  bool _isLoading = false;
  final ApiService _apiService = ApiService();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // Settings states
  bool _notificationsEnabled = true;
  bool _emailNotifications = true;
  bool _smsNotifications = false;
  bool _orderAlerts = true;
  bool _locationSharing = true;
  bool _dataAnalytics = true;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));
    
    _animationController.forward();
    _currentPartner = widget.deliveryPartner;
    _loadPartnerStats();
  }

  Future<void> _loadPartnerStats() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final response = await _apiService.getDeliveryDashboardStats();
      if (response.isSuccess && response.data != null && mounted) {
        final stats = Map<String, dynamic>.from(response.data as Map);
        setState(() {
          _currentPartner = _currentPartner.copyWith(
            rating: (stats['rating'] as num?)?.toDouble() ?? _currentPartner.rating,
            totalDeliveries: (stats['deliveries'] as num?)?.toInt() ?? _currentPartner.totalDeliveries,
          );
        });
      }
    } catch (e) {
      debugPrint('Error loading partner stats: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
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
      body: RefreshIndicator(
        onRefresh: () => _loadPartnerStats(),
        color: Colors.blue,
        backgroundColor: Colors.white,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              _buildSliverAppBar(isSmallScreen),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      if (_isLoading)
                        _buildShimmerPlaceholder()
                      else ...[
                        _buildDeliveryInfo(),
                        const SizedBox(height: 16),
                        _buildVehicleInfo(),
                        const SizedBox(height: 16),
                        _buildProfileSettings(),
                        const SizedBox(height: 16),
                        _buildSupportSection(),
                      ],
                      const SizedBox(height: 100), // Space for bottom nav
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildShimmerPlaceholder() {
    return Column(
      children: List.generate(4, (index) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        height: 140,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(16),
        ),
      ).animate(onPlay: (controller) => controller.repeat())
     .shimmer(duration: const Duration(milliseconds: 1200), color: Colors.white54)
     .fadeOut(duration: const Duration(milliseconds: 600), curve: Curves.easeInOut)
     .fadeIn(duration: const Duration(milliseconds: 600), curve: Curves.easeInOut)),
    );
  }

  Widget _buildSliverAppBar(bool isSmallScreen) {
    return SliverAppBar(
      expandedHeight: isSmallScreen ? 200 : 240,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.blue,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.blue,
                Colors.blue.withValues(alpha:0.8),
              ],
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
                                color: Colors.black.withValues(alpha:0.2),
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
                                    : _currentPartner.profileImage.isNotEmpty
                                        ? AssetImage('assets/delivery/${_currentPartner.profileImage}') as ImageProvider
                                        : null,
                                child: _currentPartner.profileImage.isEmpty && _selectedImagePath == null
                                    ? Icon(
                                        Icons.delivery_dining,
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
                                    color: Colors.blue,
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
                              _currentPartner.name,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isSmallScreen ? 20 : 24,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.star,
                                  color: Colors.yellow[300],
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${_currentPartner.rating} Rating',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha:0.9),
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_currentPartner.totalDeliveries} Total Deliveries',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha:0.8),
                                fontSize: 12,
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

  Widget _buildDeliveryInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha:0.05),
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
              Icon(Icons.person, color: Colors.blue, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Personal Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildInfoItem(
            Icons.person_outline,
            'Full Name',
            widget.deliveryPartner.name,
            () => _showEditProfileDialog(),
          ),
          _buildInfoItem(
            Icons.email,
            'Email Address',
            _currentPartner.email,
            () => _showEditProfileDialog(),
          ),
          _buildInfoItem(
            Icons.phone,
            'Phone Number',
            _currentPartner.phone,
            () => _showEditProfileDialog(),
          ),
          _buildInfoItem(
            Icons.badge,
            'License Number',
            _currentPartner.licenseNumber ?? 'Not provided',
            () => _showEditProfileDialog(),
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha:0.05),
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
              Icon(Icons.motorcycle, color: Colors.blue, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Vehicle Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildInfoItem(
            Icons.motorcycle,
            'Vehicle Type',
            _currentPartner.vehicleType ?? 'Not provided',
            () => _showVehicleInfoDialog(),
          ),
          _buildInfoItem(
            Icons.confirmation_number,
            'Vehicle Number',
            _currentPartner.vehicleNumber ?? 'Not provided',
            () => _showVehicleInfoDialog(),
          ),
          _buildInfoItem(
            Icons.calendar_today,
            'Member Since',
            _formatDate(_currentPartner.joinDate),
            null,
          ),
          _buildInfoItem(
            _currentPartner.isOnline ? Icons.online_prediction : Icons.offline_bolt,
            'Status',
            _currentPartner.isOnline ? 'Online' : 'Offline',
            null,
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
            color: Colors.black.withValues(alpha:0.05),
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
              Icon(Icons.settings, color: Colors.blue, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Settings',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
          _buildSettingsItem(
            Icons.account_balance,
            'Payment Settings',
            'Manage payout methods',
            () => _showPaymentSettings(),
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
            color: Colors.black.withValues(alpha:0.05),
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
              Icon(Icons.help_outline, color: Colors.blue, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Support & Legal',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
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
          const SizedBox(height: 12),
          _buildDeleteAccountButton(),
        ],
      ),
    );
  }

  Widget _buildDeleteAccountButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _showDeleteAccountDialog,
        icon: const Icon(Icons.delete_forever, color: Colors.red),
        label: const Text('Delete Account', style: TextStyle(color: Colors.red)),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Colors.red),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String title, String value, VoidCallback? onTap) {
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
                      value,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.grey[400],
                  size: 16,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsItem(IconData icon, String title, String subtitle, VoidCallback onTap) {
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
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: Colors.grey[400],
                size: 16,
              ),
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
            color: Colors.black.withValues(alpha:0.1),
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
                builder: (context) => DeliveryHomeScreen(deliveryPartner: widget.deliveryPartner),
              ),
            );
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => DeliveryOrdersScreen(deliveryPartner: widget.deliveryPartner),
              ),
            );
          } else if (index == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => DeliveryEarningsScreen(deliveryPartner: widget.deliveryPartner),
              ),
            );
          }
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.blue,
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
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
          icon: Icon(Icons.stars_outlined),
          activeIcon: Icon(Icons.stars),
          label: 'Points',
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

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.year}';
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
                                _showSuccessSnackBar('Profile picture updated successfully!');
                              }
                            },
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Camera'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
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
                                _showSuccessSnackBar('Profile picture updated successfully!');
                              }
                            },
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Gallery'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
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

  void _showEditProfileDialog() {
    final nameController = TextEditingController(text: widget.deliveryPartner.name);
    final emailController = TextEditingController(text: widget.deliveryPartner.email);
    final phoneController = TextEditingController(text: widget.deliveryPartner.phone);
    final licenseController = TextEditingController(text: widget.deliveryPartner.licenseNumber);
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final auth = Provider.of<AuthProvider>(context, listen: false);

          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.person, color: Colors.blue),
                const SizedBox(width: 8),
                const Text('Edit Profile'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    enabled: !isLoading,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: emailController,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    enabled: !isLoading,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.phone),
                    ),
                    keyboardType: TextInputType.phone,
                    enabled: !isLoading,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: licenseController,
                    decoration: const InputDecoration(
                      labelText: 'License Number',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.badge),
                    ),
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
                          _showErrorSnackBar('Name cannot be empty');
                          return;
                        }

                        setDialogState(() => isLoading = true);

                        final result = await auth.updateProfile({
                          'name': nameController.text.trim(),
                          'email': emailController.text.trim(),
                          'phone': phoneController.text.trim(),
                          'license_number': licenseController.text.trim(),
                        });

                        if (context.mounted) {
                          setDialogState(() => isLoading = false);
                          Navigator.pop(context);

                          if (result['success'] == true) {
                            _showSuccessSnackBar('Profile updated successfully!');
                          } else {
                            _showErrorSnackBar(result['message'] ?? 'Failed to update profile');
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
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

  // Vehicle Info Dialog
  void _showVehicleInfoDialog() {
    final vehicleTypeController = TextEditingController(text: widget.deliveryPartner.vehicleType);
    final vehicleNumberController = TextEditingController(text: widget.deliveryPartner.vehicleNumber);
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final auth = Provider.of<AuthProvider>(context, listen: false);
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.motorcycle, color: Colors.blue),
                const SizedBox(width: 8),
                const Text('Vehicle Information'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: vehicleTypeController,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Type',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.motorcycle),
                  ),
                  enabled: !isLoading,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: vehicleNumberController,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Number',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.confirmation_number),
                  ),
                  enabled: !isLoading,
                ),
              ],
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
                        setDialogState(() => isLoading = true);
                        final result = await auth.updateProfile({
                          'vehicle_type': vehicleTypeController.text.trim(),
                          'vehicle_number': vehicleNumberController.text.trim(),
                        });
                        if (context.mounted) {
                          setDialogState(() => isLoading = false);
                          Navigator.pop(context);
                          if (result['success'] == true) {
                            _showSuccessSnackBar('Vehicle information updated successfully!');
                          } else {
                            _showErrorSnackBar(result['message'] ?? 'Failed to update vehicle info');
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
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

  // Change Password Dialog
  void _showChangePasswordDialog() {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool obscureCurrentPassword = true;
    bool obscureNewPassword = true;
    bool obscureConfirmPassword = true;
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final auth = Provider.of<AuthProvider>(context, listen: false);
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.lock, color: Colors.blue),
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
                  enabled: !isLoading,
                  decoration: InputDecoration(
                    labelText: 'Current Password',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(obscureCurrentPassword ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setDialogState(() => obscureCurrentPassword = !obscureCurrentPassword),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: newPasswordController,
                  obscureText: obscureNewPassword,
                  enabled: !isLoading,
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(obscureNewPassword ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setDialogState(() => obscureNewPassword = !obscureNewPassword),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: confirmPasswordController,
                  obscureText: obscureConfirmPassword,
                  enabled: !isLoading,
                  decoration: InputDecoration(
                    labelText: 'Confirm New Password',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(obscureConfirmPassword ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setDialogState(() => obscureConfirmPassword = !obscureConfirmPassword),
                    ),
                  ),
                ),
              ],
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
                        if (newPasswordController.text != confirmPasswordController.text) {
                          _showErrorSnackBar('Passwords do not match!');
                          return;
                        }
                        if (newPasswordController.text.length < 6) {
                          _showErrorSnackBar('Password must be at least 6 characters');
                          return;
                        }
                        setDialogState(() => isLoading = true);
                        final result = await auth.changePassword(
                          currentPassword: currentPasswordController.text,
                          newPassword: newPasswordController.text,
                        );
                        if (context.mounted) {
                          setDialogState(() => isLoading = false);
                          Navigator.pop(context);
                          if (result['success'] == true) {
                            _showSuccessSnackBar('Password changed successfully!');
                          } else {
                            _showErrorSnackBar(result['message'] ?? 'Failed to change password');
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Change Password'),
              ),
            ],
          );
        },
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
              Icon(Icons.notifications, color: Colors.blue),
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
                onChanged: (value) => setDialogState(() => _notificationsEnabled = value),
                activeColor: Colors.blue,
              ),
              SwitchListTile(
                title: const Text('Email Notifications'),
                subtitle: const Text('Receive email notifications'),
                value: _emailNotifications,
                onChanged: (value) => setDialogState(() => _emailNotifications = value),
                activeColor: Colors.blue,
              ),
              SwitchListTile(
                title: const Text('SMS Notifications'),
                subtitle: const Text('Receive SMS notifications'),
                value: _smsNotifications,
                onChanged: (value) => setDialogState(() => _smsNotifications = value),
                activeColor: Colors.blue,
              ),
              SwitchListTile(
                title: const Text('Order Alerts'),
                subtitle: const Text('Get notified of new orders'),
                value: _orderAlerts,
                onChanged: (value) => setDialogState(() => _orderAlerts = value),
                activeColor: Colors.blue,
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
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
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
              Icon(Icons.privacy_tip, color: Colors.blue),
              const SizedBox(width: 8),
              const Text('Privacy Settings'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Location Sharing'),
                subtitle: const Text('Share location while delivering'),
                value: _locationSharing,
                onChanged: (value) => setDialogState(() => _locationSharing = value),
                activeColor: Colors.blue,
              ),
              SwitchListTile(
                title: const Text('Data Analytics'),
                subtitle: const Text('Allow data collection for analytics'),
                value: _dataAnalytics,
                onChanged: (value) => setDialogState(() => _dataAnalytics = value),
                activeColor: Colors.blue,
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.download, color: Colors.green),
                title: const Text('Download My Data'),
                subtitle: const Text('Get a copy of your data'),
                onTap: () {
                  Navigator.pop(context);
                  _showSuccessSnackBar('Data export started. You will receive an email shortly.');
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
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              child: const Text('Save Settings'),
            ),
          ],
        ),
      ),
    );
  }

  // Payment Settings Dialog
  void _showPaymentSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.account_balance, color: Colors.blue),
            const SizedBox(width: 8),
            const Text('Payment Settings'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.account_balance, color: Colors.blue),
              title: const Text('Bank Account'),
              subtitle: const Text('Update bank details for payouts'),
              onTap: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Bank account settings updated!');
              },
            ),
            ListTile(
              leading: const Icon(Icons.phone_android, color: Colors.green),
              title: const Text('Mobile Money'),
              subtitle: const Text('Update mobile money details'),
              onTap: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Mobile money settings updated!');
              },
            ),
            ListTile(
              leading: const Icon(Icons.history, color: Colors.orange),
              title: const Text('Payout History'),
              subtitle: const Text('View previous payouts'),
              onTap: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Opening payout history...');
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

  // Help Center
  void _showHelpCenter() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.help, color: Colors.blue),
            const SizedBox(width: 8),
            const Text('Help Center'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.phone, color: Colors.green),
              title: const Text('Call Support'),
              subtitle: const Text('+233 30 123 4567'),
              onTap: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Calling support...');
              },
            ),
            ListTile(
              leading: const Icon(Icons.email, color: Colors.blue),
              title: const Text('Email Support'),
              subtitle: const Text('delivery@easyeat.com'),
              onTap: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Opening email app...');
              },
            ),
            ListTile(
              leading: const Icon(Icons.chat, color: Colors.purple),
              title: const Text('Live Chat'),
              subtitle: const Text('Chat with our support team'),
              onTap: () {
                Navigator.pop(context);
                _showSuccessSnackBar('Starting live chat...');
              },
            ),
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
              Icon(Icons.feedback, color: Colors.blue),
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
                      color: Colors.blue,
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
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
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
          child: Text(
            '''1. Acceptance of Terms
By using CampusDine delivery services, you agree to these terms.

2. Delivery Partner Responsibilities
- Provide timely and safe delivery services
- Maintain vehicle in good condition
- Follow traffic rules and safety guidelines
- Treat customers with respect

3. Payment Terms
- Delivery fees are calculated per order
- Payments are processed weekly
- Tips are paid directly to delivery partners

4. Account Termination
We reserve the right to terminate accounts that violate our terms.

5. Liability
Delivery partners are responsible for safe delivery of orders.

For complete terms, visit our website.''',
          ),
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
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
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
          child: Text(
            '''CampusDine Delivery Privacy Policy

1. Information We Collect
- Personal information and contact details
- Vehicle and license information
- Location data during deliveries
- Delivery performance data

2. How We Use Your Information
- To provide delivery services
- To process payments
- To improve our platform
- To ensure safety and security

3. Information Sharing
- We do not sell your personal information
- Data may be shared with vendors for delivery coordination
- Anonymous analytics may be used for research

4. Data Security
- We use industry-standard encryption
- Regular security audits are conducted
- Access is limited to authorized personnel

5. Your Rights
- Access your data
- Request data deletion
- Opt-out of marketing communications

Contact us at privacy@easyeat.com for questions.''',
          ),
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

  // Delete Account Dialog
  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'This action is irreversible. All your delivery history, earnings data, and profile information will be permanently removed.',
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
    final profileText = '''
${widget.deliveryPartner.name} - CampusDine Delivery Partner
Rating: ${widget.deliveryPartner.rating} ⭐
Total Deliveries: ${widget.deliveryPartner.totalDeliveries}
Join CampusDine for fast delivery!
''';
    
    Clipboard.setData(ClipboardData(text: profileText));
    _showSuccessSnackBar('Profile information copied to clipboard!');
  }

  // Export Data
  void _exportData() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Data'),
        content: const Text(
          'Your data export will include:\n\n'
          '• Personal information\n'
          '• Vehicle details\n'
          '• Delivery history\n'
          '• Earnings data\n'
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
              _showSuccessSnackBar('Data export started. Check your email in a few minutes.');
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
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