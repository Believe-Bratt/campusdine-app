import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../customer/home_screen.dart';

class LocationPermissionScreen extends StatefulWidget {
  const LocationPermissionScreen({super.key});

  @override
  State<LocationPermissionScreen> createState() =>
      _LocationPermissionScreenState();
}

class _LocationPermissionScreenState extends State<LocationPermissionScreen> {
  bool _isLoading = false;
  bool _isCheckingPermission = true;

  @override
  void initState() {
    super.initState();
    _checkLocationPermission();
  }

  Future<void> _checkLocationPermission() async {
    setState(() {
      _isCheckingPermission = true;
    });

    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      // Check current permission status
      LocationPermission permission = await Geolocator.checkPermission();

      // Always show the permission screen after login
      setState(() {
        _isCheckingPermission = false;
      });
    } catch (e) {
      setState(() {
        _isCheckingPermission = false;
      });
    }
  }

  Future<void> _requestLocationPermission() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // First check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showLocationServiceDialog();
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Request permission
      LocationPermission permission = await Geolocator.requestPermission();

      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        // Permission granted, navigate to home
        _navigateToHome();
      } else if (permission == LocationPermission.denied) {
        // Permission denied, show explanation
        _showPermissionDeniedDialog();
      } else if (permission == LocationPermission.deniedForever) {
        // Permission permanently denied, show settings dialog
        _showPermissionPermanentlyDeniedDialog();
      }
    } catch (e) {
      _showErrorDialog('Error requesting location permission: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _navigateToHome() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const HomeScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(1.0, 0.0),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(parent: animation, curve: Curves.easeInOut),
                  ),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 800),
      ),
    );
  }

  void _showLocationServiceDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.location_off, color: Colors.red, size: 28),
            const SizedBox(width: 12),
            const Expanded(child: Text('Location Services Disabled')),
          ],
        ),
        content: const Text(
          'Location services are disabled on your device. Please enable location services in your device settings to continue.',
          style: TextStyle(fontSize: 16, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _navigateToHomeWithoutLocation();
            },
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await Geolocator.openLocationSettings();
              // Recheck after user returns from settings
              Future.delayed(const Duration(seconds: 1), () {
                _checkLocationPermission();
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.location_disabled, color: Colors.orange, size: 28),
            const SizedBox(width: 12),
            const Expanded(child: Text('Location Permission Denied')),
          ],
        ),
        content: const Text(
          'Location permission is required to show nearby food vendors and provide the best experience. Would you like to try again?',
          style: TextStyle(fontSize: 16, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _navigateToHomeWithoutLocation();
            },
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _requestLocationPermission();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  void _showPermissionPermanentlyDeniedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.block, color: Colors.red, size: 28),
            const SizedBox(width: 12),
            const Expanded(child: Text('Permission Permanently Denied')),
          ],
        ),
        content: const Text(
          'Location permission has been permanently denied. To enable location features, please go to app settings and grant location permission.',
          style: TextStyle(fontSize: 16, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _navigateToHomeWithoutLocation();
            },
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await Geolocator.openAppSettings();
              // Recheck after user returns from settings
              Future.delayed(const Duration(seconds: 1), () {
                _checkLocationPermission();
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red, size: 28),
            const SizedBox(width: 12),
            const Text('Error'),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(fontSize: 16, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _navigateToHomeWithoutLocation();
            },
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _requestLocationPermission();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  void _navigateToHomeWithoutLocation() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.info_outline, color: Colors.white),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Location features will be limited without permission',
              ),
            ),
          ],
        ),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
      ),
    );
    _navigateToHome();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.height < 700;
    final isLandscape = screenSize.width > screenSize.height;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).primaryColor,
              Theme.of(context).primaryColor.withValues(alpha: 0.8),
            ],
          ),
        ),
        child: SafeArea(
          child: _isCheckingPermission
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 3,
                        ),
                      ),
                      SizedBox(height: isSmallScreen ? 16 : 24),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          'Checking location permission...',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isSmallScreen ? 16 : 18,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: IntrinsicHeight(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isLandscape ? 48 : 24,
                              vertical: isSmallScreen ? 16 : 24,
                            ),
                            child: Column(
                              children: [
                                // Header Section
                                Flexible(
                                  flex: isLandscape ? 1 : 2,
                                  child: Container(
                                    constraints: BoxConstraints(
                                      minHeight: isSmallScreen ? 120 : 200,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        // App Logo
                                        Container(
                                              padding: EdgeInsets.all(
                                                isSmallScreen ? 16 : 24,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                shape: BoxShape.circle,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(alpha: 0.2),
                                                    blurRadius: isSmallScreen
                                                        ? 15
                                                        : 20,
                                                    spreadRadius: isSmallScreen
                                                        ? 3
                                                        : 5,
                                                  ),
                                                ],
                                              ),
                                              child: Image.asset(
                                                'assets/logo.png',
                                                width: isSmallScreen ? 60 : 80,
                                                height: isSmallScreen ? 60 : 80,
                                                errorBuilder:
                                                    (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) => Icon(
                                                      Icons.restaurant,
                                                      size: isSmallScreen
                                                          ? 60
                                                          : 80,
                                                      color: Colors.orange,
                                                    ),
                                              ),
                                            )
                                            .animate()
                                            .scale(
                                              duration: 600.ms,
                                              curve: Curves.elasticOut,
                                            )
                                            .fadeIn(duration: 400.ms),

                                        SizedBox(
                                          height: isSmallScreen ? 16 : 24,
                                        ),

                                        Text(
                                              'Campus Dish',
                                              style: TextStyle(
                                                fontSize: isSmallScreen
                                                    ? 24
                                                    : isLandscape
                                                    ? 28
                                                    : 32,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                                letterSpacing: 1.2,
                                              ),
                                              textAlign: TextAlign.center,
                                            )
                                            .animate()
                                            .fadeIn(
                                              delay: 200.ms,
                                              duration: 600.ms,
                                            )
                                            .slideY(begin: 0.3, end: 0),

                                        SizedBox(
                                          height: isSmallScreen ? 8 : 12,
                                        ),

                                        Text(
                                              'Your campus dining companion',
                                              style: TextStyle(
                                                fontSize: isSmallScreen
                                                    ? 14
                                                    : 16,
                                                color: Colors.white70,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              textAlign: TextAlign.center,
                                            )
                                            .animate()
                                            .fadeIn(
                                              delay: 400.ms,
                                              duration: 600.ms,
                                            )
                                            .slideY(begin: 0.3, end: 0),
                                      ],
                                    ),
                                  ),
                                ),

                                // Location Permission Content
                                Flexible(
                                  flex: isLandscape ? 2 : 3,
                                  child: Container(
                                    constraints: BoxConstraints(
                                      minHeight: isSmallScreen ? 300 : 400,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        // Location Icon
                                        Container(
                                              padding: EdgeInsets.all(
                                                isSmallScreen ? 16 : 20,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(alpha: 0.2),
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(
                                                Icons.location_on,
                                                size: isSmallScreen ? 40 : 60,
                                                color: Colors.white,
                                              ),
                                            )
                                            .animate()
                                            .scale(
                                              delay: 600.ms,
                                              duration: 600.ms,
                                              curve: Curves.elasticOut,
                                            )
                                            .fadeIn(
                                              delay: 600.ms,
                                              duration: 400.ms,
                                            ),

                                        SizedBox(
                                          height: isSmallScreen ? 20 : 32,
                                        ),

                                        Text(
                                              'Enable Location Access',
                                              style: TextStyle(
                                                fontSize: isSmallScreen
                                                    ? 20
                                                    : isLandscape
                                                    ? 22
                                                    : 24,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                              textAlign: TextAlign.center,
                                            )
                                            .animate()
                                            .fadeIn(
                                              delay: 800.ms,
                                              duration: 600.ms,
                                            )
                                            .slideY(begin: 0.3, end: 0),

                                        SizedBox(
                                          height: isSmallScreen ? 12 : 16,
                                        ),

                                        Padding(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: isLandscape
                                                    ? 40
                                                    : 0,
                                              ),
                                              child: Text(
                                                'We need your location to show nearby food vendors and provide personalized recommendations.',
                                                style: TextStyle(
                                                  fontSize: isSmallScreen
                                                      ? 14
                                                      : 16,
                                                  color: Colors.white70,
                                                  height: 1.5,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                            )
                                            .animate()
                                            .fadeIn(
                                              delay: 1000.ms,
                                              duration: 600.ms,
                                            )
                                            .slideY(begin: 0.3, end: 0),

                                        SizedBox(
                                          height: isSmallScreen ? 24 : 40,
                                        ),

                                        // Benefits List
                                        Column(
                                          children: [
                                            _buildBenefitItem(
                                              Icons.restaurant_menu,
                                              'Find nearby food vendors',
                                              1200,
                                              isSmallScreen,
                                            ),
                                            SizedBox(
                                              height: isSmallScreen ? 8 : 12,
                                            ),
                                            _buildBenefitItem(
                                              Icons.delivery_dining,
                                              'Get accurate delivery estimates',
                                              1300,
                                              isSmallScreen,
                                            ),
                                            SizedBox(
                                              height: isSmallScreen ? 8 : 12,
                                            ),
                                            _buildBenefitItem(
                                              Icons.star,
                                              'Receive personalized recommendations',
                                              1400,
                                              isSmallScreen,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                // Action Buttons
                                Container(
                                  constraints: BoxConstraints(
                                    minHeight: isSmallScreen ? 100 : 120,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      SizedBox(
                                            width: double.infinity,
                                            height: isSmallScreen ? 48 : 56,
                                            child: ElevatedButton(
                                              onPressed: _isLoading
                                                  ? null
                                                  : _requestLocationPermission,
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.white,
                                                foregroundColor: Theme.of(
                                                  context,
                                                ).primaryColor,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        isSmallScreen ? 12 : 16,
                                                      ),
                                                ),
                                                elevation: 8,
                                                shadowColor: Colors.black
                                                    .withValues(alpha: 0.3),
                                              ),
                                              child: _isLoading
                                                  ? SizedBox(
                                                      width: isSmallScreen
                                                          ? 20
                                                          : 24,
                                                      height: isSmallScreen
                                                          ? 20
                                                          : 24,
                                                      child:
                                                          const CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                          ),
                                                    )
                                                  : Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Icon(
                                                          Icons.location_on,
                                                          size: isSmallScreen
                                                              ? 20
                                                              : 24,
                                                        ),
                                                        SizedBox(
                                                          width: isSmallScreen
                                                              ? 8
                                                              : 12,
                                                        ),
                                                        Text(
                                                          'Allow Location Access',
                                                          style: TextStyle(
                                                            fontSize:
                                                                isSmallScreen
                                                                ? 16
                                                                : 18,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                            ),
                                          )
                                          .animate()
                                          .fadeIn(
                                            delay: 1600.ms,
                                            duration: 600.ms,
                                          )
                                          .slideY(begin: 0.3, end: 0),

                                      SizedBox(height: isSmallScreen ? 12 : 16),

                                      TextButton(
                                        onPressed: _isLoading
                                            ? null
                                            : _navigateToHomeWithoutLocation,
                                        style: TextButton.styleFrom(
                                          foregroundColor: Colors.white70,
                                          padding: EdgeInsets.symmetric(
                                            horizontal: isSmallScreen ? 16 : 24,
                                            vertical: isSmallScreen ? 8 : 12,
                                          ),
                                        ),
                                        child: Text(
                                          'Skip for now',
                                          style: TextStyle(
                                            fontSize: isSmallScreen ? 14 : 16,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ).animate().fadeIn(
                                        delay: 1800.ms,
                                        duration: 600.ms,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildBenefitItem(
    IconData icon,
    String text,
    int delayMs,
    bool isSmallScreen,
  ) {
    return Row(
          children: [
            Container(
              padding: EdgeInsets.all(isSmallScreen ? 6 : 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(isSmallScreen ? 6 : 8),
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: isSmallScreen ? 16 : 20,
              ),
            ),
            SizedBox(width: isSmallScreen ? 12 : 16),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isSmallScreen ? 14 : 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        )
        .animate()
        .fadeIn(delay: delayMs.ms, duration: 600.ms)
        .slideX(begin: -0.3, end: 0);
  }
}
