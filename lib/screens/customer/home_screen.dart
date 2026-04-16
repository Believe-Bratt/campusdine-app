import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../models/vendor.dart';
import '../../models/auth_provider.dart';
import '../../models/newsletter.dart';
import '../../models/notification.dart';
import 'vendor_details_screen.dart';
import 'notifications_screen.dart';
import 'newsletter_screen.dart';
// Removed unused imports

import '../../widgets/mode_switch_button.dart';
import '../../services/api_service.dart';
import '../../services/database_helper.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  List<Vendor> _vendors = [];
  List<Vendor> _filteredVendors = [];
  Set<String> _favoriteVendorIds = {}; // Track favorite vendor IDs
  late MapController _mapController;
  LatLng? _currentLocation;
  final List<Marker> _markers = [];
  bool _locationLoaded = false;
  bool _isLoadingLocation = false;
  final ApiService _apiService = ApiService();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // Newsletters state
  final PageController _pageController = PageController();
  int _currentPageIndex = 0;
  List<Newsletter> _newsletters = []; // Will be populated from API
  Timer? _timer;
  Timer? _apiRefreshTimer;
  
  // Categories state
  List<Map<String, dynamic>> _categories = []; // Will be populated from API
  
  // Search bar state
  final TextEditingController _searchController = TextEditingController();

  // Notification data
  List<AppNotification> _notifications = [];

  @override
  void initState() {
    super.initState();
    _loadVendors();
    _loadNewsletters();
    _loadCategories();
    _mapController = MapController();
    _getCurrentLocation();
    _loadNotifications();
    _startAnnouncementTimer();
    _startApiRefreshTimer();
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    _pageController.dispose();
    _timer?.cancel();
    _apiRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    try {
      final response = await _apiService.getNotifications();
      if (response.isSuccess && response.data != null) {
        setState(() {
          _notifications = (response.data!)
              .map((json) => AppNotification.fromJson(json as Map<String, dynamic>))
              .toList();
        });
      }
    } catch (e) {
      // Fallback to empty notifications
      setState(() {
        _notifications = [];
      });
    }
  }

  Future<void> _loadVendors() async {
    try {
      final response = await _apiService.getVendors();
      if (response.isSuccess && response.data != null) {
        final List<dynamic> vendorsList = response.data!;
        
        // Cache in background
        _dbHelper.saveVendors(vendorsList.cast<Map<String, dynamic>>());
        
        final vendors = vendorsList.map((v) => Vendor.fromJson(v as Map<String, dynamic>)).toList();
        setState(() {
          _vendors = vendors;
          _filteredVendors = _vendors;
        });
        _updateMarkers();
        _loadFavorites(); // Load favorites after vendors
      } else {
        // Fallback to cache
        final cachedData = await _dbHelper.getVendors();
        if (cachedData.isNotEmpty) {
          final vendors = cachedData.map((v) => Vendor.fromJson(v)).toList();
          setState(() {
            _vendors = vendors;
            _filteredVendors = _vendors;
          });
          _updateMarkers();
          _loadFavorites();
        }
      }
    } catch (e) {
      // Fallback to cache on exception
      final cachedData = await _dbHelper.getVendors();
      if (cachedData.isNotEmpty) {
        final vendors = cachedData.map((v) => Vendor.fromJson(v)).toList();
        setState(() {
          _vendors = vendors;
          _filteredVendors = _vendors;
        });
         _updateMarkers();
         _loadFavorites();
      }
    }
  }

  Future<void> _loadFavorites() async {
    try {
      final response = await _apiService.getFavorites();
      if (response.isSuccess && response.data != null) {
        final favoriteVendors = response.data!.map((json) => Vendor.fromJson(json)).toList();
        setState(() {
          _favoriteVendorIds = favoriteVendors.map((v) => v.id).toSet();
        });
      }
    } catch (e) {
      debugPrint('Error loading favorites: $e');
    }
  }

  Future<void> _toggleFavorite(Vendor vendor) async {
    final isFavorite = _favoriteVendorIds.contains(vendor.id);
    
    try {
      if (isFavorite) {
        // Remove from favorites
        final response = await _apiService.removeFavorite(vendor.id);
        if (response.isSuccess) {
          setState(() {
            _favoriteVendorIds.remove(vendor.id);
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${vendor.name} removed from favorites'),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }
      } else {
        // Add to favorites
        final response = await _apiService.addFavorite(vendor.id);
        if (response.isSuccess) {
          setState(() {
            _favoriteVendorIds.add(vendor.id);
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${vendor.name} added to favorites'),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error toggling favorite: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to update favorites. Please try again.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    if (_isLoadingLocation) return;

    setState(() {
      _isLoadingLocation = true;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      if (permission == LocationPermission.deniedForever) return;

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
        _locationLoaded = true;
        _isLoadingLocation = false;
        _updateMarkers();
      });

      _mapController.move(_currentLocation!, 15.0);
        } catch (e) {
      setState(() {
        _isLoadingLocation = false;
      });
    }
  }

  void _updateMarkers() {
    if (_currentLocation == null) return;

    final markers = <Marker>[];

    // Add current location marker
    markers.add(
      Marker(
        width: 40,
        height: 40,
        point: _currentLocation ?? LatLng(5.6037, -0.1870),
        builder: (ctx) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
          child: const Icon(
            Icons.location_on,
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );

    // Add vendor markers
    for (var vendor in _filteredVendors) {
      markers.add(
        Marker(
          width: 30,
          height: 30,
          point: LatLng(vendor.latitude ?? 5.6037, vendor.longitude ?? -0.1870),
          builder: (ctx) => GestureDetector(
            onTap: () => _showVendorDetails(vendor),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(
                Icons.restaurant,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ),
      );
    }

    setState(() {
      _markers.clear();
      _markers.addAll(markers);
    });
  }

  void _showVendorDetails(Vendor vendor) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VendorDetailsScreen(vendor: vendor),
      ),
    );
  }

  Future<void> _refreshData() async {
    await Future.wait([
      _loadVendors(),
      _loadNewsletters(),
      _loadCategories(),
      _loadNotifications(),
      Future.delayed(const Duration(milliseconds: 500)), // Smooth animation
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, child) {
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Custom Sliver App Bar
                SliverAppBar(
                  floating: true,
                  pinned: true,
                  snap: false,
                  backgroundColor: Colors.white,
                  elevation: 0,
                  toolbarHeight: 90,
                  expandedHeight: 90.0,
                  flexibleSpace: FlexibleSpaceBar(
                    background: Container(color: Colors.white),
                    titlePadding: EdgeInsets.zero,
                    title: _buildCustomAppBar(context),
                  ),
                ),
                
                // No Search Bar here anymore

                // Main Content
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Map Section
                      _buildMapSection(),
                      const SizedBox(height: 16),

                      // Hero Banner
                      _buildHeroBanner(),
                      const SizedBox(height: 16),

                      // Categories
                      _buildCategoriesCarousel(),

                      // Search Bar moved here
                      _buildSearchBar(),
                      const SizedBox(height: 16),
                      
                      // Popular Vendors Title
                       Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'All Vendors',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            TextButton(
                              onPressed: () {},
                              child: Text('See All'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Vendors List
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final vendor = _filteredVendors[index];
                        return _buildVendorCard(vendor);
                      },
                      childCount: _filteredVendors.length,
                    ),
                  ),
                ),

                // Bottom Padding for Nav Bar
                const SliverToBoxAdapter(
                  child: SizedBox(height: 80), 
                ),
              ],
            ),
          ),
          floatingActionButton: _buildFloatingActionButton(),
        );
      },
    );
  }

  Widget _buildCustomAppBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
           bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.1), width: 1),
        ),
      ),
      child: Row(
        children: [
          // Branding Logo instead of just menu icon
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Image.asset(
              'assets/logo.png',
              height: 28,
              width: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Delivering to',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[500],
                  ),
                ),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Current Location',
                        style: TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(Icons.keyboard_arrow_down, size: 18, color: Theme.of(context).primaryColor),
                  ],
                ),
              ],
            ),
          ),
          const ModeSwitchButton(),
          // Notification with improved Badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.grey[50],
                  padding: const EdgeInsets.all(10),
                ),
                icon: Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.black87,
                  size: 26,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const NotificationsScreen()),
                  );
                },
              ),
              if (_notifications.where((n) => !n.isRead).isNotEmpty)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.redAccent.withValues(alpha: 0.3),
                          blurRadius: 4,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper to build vendor card (refactored from previous implementation or newly added)
  Widget _buildVendorCard(Vendor vendor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showVendorDetails(vendor),
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    child: vendor.image.startsWith('http') 
                      ? Image.network(
                          vendor.image,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Image.asset(
                            'assets/vendors/1.png',
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Image.asset(
                          vendor.image.isNotEmpty ? 'assets/vendors/${vendor.image}' : 'assets/vendors/1.png',
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Image.asset(
                            'assets/vendors/1.png',
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: GestureDetector(
                      onTap: () => _toggleFavorite(vendor),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
                        ),
                        child: Icon(
                          _favoriteVendorIds.contains(vendor.id)
                              ? Icons.favorite
                              : Icons.favorite_border,
                          size: 20,
                          color: _favoriteVendorIds.contains(vendor.id)
                              ? Colors.red
                              : Colors.grey,
                        ),
                      ),
                    ),
                  ),
                  if (vendor.isOpen == false)
                     Positioned.fill(
                      child: Container(
                        color: Colors.white.withValues(alpha: 0.6),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black87,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text('CLOSED', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              
              // Info
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            vendor.name,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Text(
                                '${vendor.rating}', 
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.green[800]),
                              ),
                              const SizedBox(width: 2),
                              Icon(Icons.star, size: 12, color: Colors.green[800]),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                       // Simple fallback for category or description
                      'Fast Food • Burgers • \$',
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 14, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text('15-25 min', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                        const SizedBox(width: 12),
                         Icon(Icons.delivery_dining, size: 14, color: Colors.grey[500]),
                        const SizedBox(width: 4),
                        Text('Free Delivery', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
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


  Future<void> _loadNewsletters() async {
    try {
      final response = await _apiService.getNewsletters();
      if (response.isSuccess && response.data != null) {
        final List<dynamic> data = response.data!;
        
        // Cache in background
        _dbHelper.saveNewsletters(data.cast<Map<String, dynamic>>());
        
        setState(() {
          _newsletters = data
              .map((item) => Newsletter.fromJson(item as Map<String, dynamic>))
              .toList();
        });
      } else {
        // Fallback to cache
        final cachedData = await _dbHelper.getNewsletters();
        if (cachedData.isNotEmpty) {
          setState(() {
            _newsletters = cachedData.map((item) => Newsletter.fromJson(item)).toList();
          });
        }
      }
    } catch (e) {
      // Fallback to cache
      final cachedData = await _dbHelper.getNewsletters();
      if (cachedData.isNotEmpty) {
        setState(() {
          _newsletters = cachedData.map((item) => Newsletter.fromJson(item)).toList();
        });
      }
    }
  }
  
  Future<void> _loadCategories() async {
    try {
      final response = await _apiService.getCategories();
      if (response.isSuccess && response.data != null) {
        final List<dynamic> data = response.data!;
        
        // Cache in background
        _dbHelper.saveCategories(data.cast<Map<String, dynamic>>());
        
        setState(() {
          _categories = data.map((item) => _mapCategory(item)).toList();
        });
      } else {
        // Fallback to cache
        final cachedData = await _dbHelper.getCategories();
        if (cachedData.isNotEmpty) {
          setState(() {
            _categories = cachedData.map((item) => _mapCategory(item)).toList();
          });
        }
      }
    } catch (e) {
      // Fallback to cache
      final cachedData = await _dbHelper.getCategories();
      if (cachedData.isNotEmpty) {
        setState(() {
          _categories = cachedData.map((item) => _mapCategory(item)).toList();
        });
      }
    }
  }

  Map<String, dynamic> _mapCategory(Map<String, dynamic> item) {
    final colorStr = item['color']?.toString() ?? '#8B4513';
    final cleanedColorStr = colorStr.replaceAll('#', '0xFF');
    return {
      'id': item['id']?.toString() ?? '',
      'emoji': item['emoji'] ?? '🍽️',
      'name': item['name'] ?? 'Category',
      'color': Color(int.tryParse(cleanedColorStr) ?? 0xFF8B4513),
    };
  }


  
  void _startAnnouncementTimer() {
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!mounted || _newsletters.isEmpty) return;
      
      setState(() {
        _currentPageIndex = (_currentPageIndex + 1) % _newsletters.length;
      });
      
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPageIndex,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  void _startApiRefreshTimer() {
    _apiRefreshTimer = Timer.periodic(const Duration(seconds: 20), (timer) {
      if (mounted) {
        _refreshData();
      }
    });
  }
  
  Widget _buildHeroBanner() {
    return Container(
      height: 180,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 15,
            spreadRadius: 1,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // Newsletter content
            if (_newsletters.isNotEmpty)
              PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPageIndex = index;
                  });
                },
                itemCount: _newsletters.length,
                itemBuilder: (context, index) {
                  final newsletter = _newsletters[index];
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => NewsletterScreen(newsletter: newsletter),
                        ),
                      );
                    },
                    child: Stack(
                      children: [
                        // Background gradient
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Theme.of(context).primaryColor, 
                                Theme.of(context).primaryColor.withValues(alpha: 0.7)
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: _buildBannerFallback(),
                        ),
                        // Background image if available
                        if (newsletter.imageUrl != null)
                          Positioned.fill(
                            child: Image.network(
                              newsletter.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container();
                              },
                            ),
                          ),
                        // Gradient overlay
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.black.withValues(alpha: 0.6),
                                  Colors.black.withValues(alpha: 0.3),
                                ],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                            ),
                          ),
                        ),
                        // Decorative elements
                        Positioned(
                          top: -20,
                          right: -20,
                          child: Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: -30,
                          left: -30,
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        // Content
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                newsletter.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              /*
                              const SizedBox(height: 6),
                              Text(
                                newsletter.content,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 14,
                                  height: 1.3,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              */
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.article, color: Colors.deepOrange.shade700, size: 16),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Read More',
                                      style: TextStyle(
                                        color: Colors.deepOrange.shade700,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              )
            else
              Container(
                width: double.infinity, // Make it match device width
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Theme.of(context).primaryColor, Theme.of(context).primaryColor.withValues(alpha: 0.9)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(
                  children: [
                    // Decorative elements
                    Positioned(
                      top: -20,
                      right: -20,
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -30,
                      left: -30,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    // Default content
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Hungry on Campus?',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Order food from campus vendors & shops',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 14,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.school, color: Colors.deepOrange.shade700, size: 16,),
                                const SizedBox(width: 6),
                                Text(
                                  'Campus Delivery',
                                  style: TextStyle(
                                    color: Colors.deepOrange.shade700,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            // Page indicator
            if (_newsletters.isNotEmpty)
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _newsletters.length,
                    (index) => Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _currentPageIndex == index ? 12 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _currentPageIndex == index
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        decoration: InputDecoration(
          hintText: 'Search for food, vendors...',
          hintStyle: TextStyle(
            color: Colors.grey[500],
            fontSize: 14,
          ),
          prefixIcon: Icon(Icons.search, color: Colors.grey[500]),
          fillColor: Colors.transparent,
          filled: true,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 1.5),
          ),
        ),
      ),
    );
  }

  void _onSearchChanged(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredVendors = _vendors;
      } else {
        _filteredVendors = _vendors.where((vendor) {
          final name = vendor.name.toLowerCase();
          final description = vendor.description.toLowerCase();
          final q = query.toLowerCase();
          return name.contains(q) || description.contains(q);
        }).toList();
      }
    });
    // Update map markers when search changes
    _updateMarkers();
  }

  Widget _buildBannerFallback() {
    return Stack(
      children: [
        Positioned(
          top: -20,
          right: -20,
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          bottom: -30,
          left: -30,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildQuickActionItem(Icons.restaurant, 'Campus Vendors', () {
            // Filter by campus vendors
          }),
          _buildQuickActionItem(Icons.local_drink, 'Campus Shops', () {
            // Filter by campus shops
          }),
          _buildQuickActionItem(Icons.local_offer, 'Campus Deals', () {
            // Show campus deals
          }),
          _buildQuickActionItem(Icons.favorite, 'Favorites', () {
            // Show favorites
          }),
        ],
      ),
    );
  }
  
  Widget _buildQuickActionItem(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  spreadRadius: 1,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: Theme.of(context).primaryColor,
              size: 24,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSearchSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  spreadRadius: 0.5,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                // Handle search filtering
              },
              style: const TextStyle(fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Search for restaurants, cuisines, or dishes...',
                hintStyle: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 14,
                ),
                prefixIcon: Container(
                  padding: const EdgeInsets.all(12),
                  child: Icon(
                    Icons.search,
                    color: Theme.of(context).primaryColor,
                    size: 20,
                  ),
                ),
                suffixIcon: Container(
                  padding: const EdgeInsets.all(12),
                  child: Icon(
                    Icons.tune,
                    color: Theme.of(context).primaryColor,
                    size: 20,
                  ),
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Recent searches chips
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildSearchChip('Burgers'),
                _buildSearchChip('Pizza'),
                _buildSearchChip('Sushi'),
                _buildSearchChip('Vegetarian'),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSearchChip(String label) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey[300]!, width: 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.grey[700],
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
  
  Widget _buildCategoriesCarousel() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Campus Categories',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 100,
            child: _categories.isEmpty
                ? const Center(child: Text('Loading categories...'))
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    itemBuilder: (context, index) {
                      final category = _categories[index];
                      return Container(
                        width: 80,
                        margin: const EdgeInsets.only(right: 16),
                        child: Column(
                          children: [
                            Container(
                              width: 70,
                              height: 70,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    category['color'] as Color,
                                    (category['color'] as Color).withOpacity(0.7),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(35),
                                boxShadow: [
                                  BoxShadow(
                                    color: (category['color'] as Color).withValues(alpha: 0.3),
                                    blurRadius: 10,
                                    spreadRadius: 1,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  category['emoji'] as String,
                                  style: const TextStyle(fontSize: 32),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              category['name'] as String,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildPopularVendorsSection() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Campus Vendors',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () {
                  // View all restaurants
                },
                child: const Text('See All'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _filteredVendors.take(5).length,
              itemBuilder: (context, index) {
                final vendor = _filteredVendors.elementAt(index);
                return Container(
                  width: 280,
                  margin: const EdgeInsets.only(right: 16),
                  child: _buildVendorCard(vendor),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
  

  
  Widget _buildTrendingItems() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Campus Favorites',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 110,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 6,
              itemBuilder: (context, index) {
                return Container(
                  width: 90,
                  margin: const EdgeInsets.only(right: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 70,
                        width: 90,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(12),
                          image: const DecorationImage(
                            image: AssetImage('assets/food/burger.jpg'),
                            fit: BoxFit.cover,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Deluxe Burger',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        '₵25.00',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildPromoBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.deepOrange.withValues(alpha: 0.2),
            blurRadius: 15,
            spreadRadius: 1,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: [Colors.deepOrange.shade400, Colors.orange.shade500],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Campus Special!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Exclusive deals for campus community',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'USE CODE: FIRST30',
                        style: TextStyle(
                          color: Colors.deepOrange,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Center(
                  child: Icon(
                    Icons.local_offer,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildNearbyVendors() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Campus Vendors Near You',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _filteredVendors.length,
            itemBuilder: (context, index) {
              final vendor = _filteredVendors[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                child: _buildNearbyVendorItem(vendor),
              );
            },
          ),
        ],
      ),
    );
  }
  
  Widget _buildNearbyVendorItem(Vendor vendor) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            spreadRadius: 0.5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Vendor image
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              image: DecorationImage(
                image: AssetImage(vendor.image.isNotEmpty ? 'assets/vendors/${vendor.image}' : 'assets/vendors/1.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Vendor info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vendor.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  vendor.category ?? 'Restaurant',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.star, color: Colors.amber, size: 14),
                    const SizedBox(width: 4),
                    Text('${vendor.rating.toStringAsFixed(1)}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                    const SizedBox(width: 12),
                    Icon(Icons.access_time, color: Colors.grey[500], size: 14),
                    const SizedBox(width: 4),
                    Text('${'25-35'} min', style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          // Action button
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: IconButton(
              onPressed: () => _showVendorDetails(vendor),
              icon: Icon(Icons.arrow_forward_ios, size: 16, color: Theme.of(context).primaryColor,),
              padding: const EdgeInsets.all(8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapSection() {
    return Container(
      height: 250,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            center: _currentLocation ?? LatLng(5.6037, -0.1870),
            zoom: 15.0,
            maxZoom: 18.0,
            minZoom: 12.0,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
              subdomains: const ['a', 'b', 'c'],
              userAgentPackageName: 'com.easyeat.app',
            ),
            MarkerLayer(markers: _markers),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingActionButton() {
    return FloatingActionButton(
      heroTag: 'location',
      backgroundColor: _locationLoaded
          ? Theme.of(context).primaryColor
          : Colors.grey,
      onPressed: _isLoadingLocation ? null : _getCurrentLocation,
      child: _isLoadingLocation
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Icon(
              _locationLoaded
                  ? Icons.my_location
                  : Icons.location_searching,
              color: Colors.white,
              size: 24,
            ),
    );
  }
}

class _SearchBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _SearchBarDelegate({required this.child});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: child,
    );
  }

  @override
  double get maxExtent => 80.0; // Adjust height as needed

  @override
  double get minExtent => 80.0;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    return true;
  }
}
