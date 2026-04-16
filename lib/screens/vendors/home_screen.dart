// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/vendor.dart';
import '../../models/order.dart';
import '../../models/meal.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';
import 'menu_screen.dart';
import '../../widgets/mode_switch_button.dart';
import '../../services/api_service.dart';
import '../../models/api_response.dart';
import '../../models/order_provider.dart';
import 'package:provider/provider.dart';
import '../customer/notifications_screen.dart';
import '../../widgets/vendor/stat_card.dart';
import 'analytics_screen.dart';

class VendorHomeScreen extends StatefulWidget {
  final Vendor vendor;

  const VendorHomeScreen({super.key, required this.vendor});

  @override
  State<VendorHomeScreen> createState() => _VendorHomeScreenState();
}

class _VendorHomeScreenState extends State<VendorHomeScreen>
    with TickerProviderStateMixin {
  bool _isOpen = true;
  List<Meal> _popularItems = [];
  final int _currentNavIndex = 0;
  bool _isLoading = true;
  final ApiService _apiService = ApiService();
  Timer? _refreshTimer;

  late AnimationController _statsAnimationController;
  late AnimationController _cardAnimationController;
  late Animation<double> _statsAnimation;
  late Animation<double> _cardAnimation;

  // Dynamic stats calculated from real data
  Map<String, dynamic> _todayStats = {};
  List<Map<String, dynamic>> _recentActivities = [];

  late final Vendor _vendor;

  @override
  void initState() {
    super.initState();

    // Use the vendor passed from main.dart
    _vendor = widget.vendor;

    _loadData();
    _initAnimations();
    _startRefreshTimer();
  }

  void _initAnimations() {
    _statsAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _cardAnimationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _statsAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _statsAnimationController,
        curve: Curves.easeOutBack,
      ),
    );

    _cardAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _cardAnimationController, curve: Curves.easeOut),
    );

    // Start animations
    Future.delayed(const Duration(milliseconds: 300), () {
      _statsAnimationController.forward();
    });

    Future.delayed(const Duration(milliseconds: 500), () {
      _cardAnimationController.forward();
    });
  }

  @override
  void dispose() {
    _statsAnimationController.dispose();
    _cardAnimationController.dispose();
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _startRefreshTimer() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadData(isRefresh: true);
      }
    });
  }

  Future<void> _loadData({bool isRefresh = false}) async {
    print('VendorHomeScreen: Starting _loadData...');
    if (!mounted) return;
    
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);
    
    // Only show the full loading screen if we have no data at all
    final bool isInitialLoad = orderProvider.orders.isEmpty && _todayStats.isEmpty;
    if (isInitialLoad && !isRefresh && !_isLoading) {
      print('VendorHomeScreen: Setting initial loading state');
      setState(() => _isLoading = true);
    }

    try {
      print('VendorHomeScreen: Fetching stats and products in parallel...');
      // Fetch everything BUT orders in parallel (orders come from OrderProvider)
      final results = await Future.wait([
        _apiService.getVendorDashboardStats(),
        _apiService.getProducts(vendorId: _vendor.id),
        orderProvider.loadVendorOrders(_vendor.id),
      ]);

      print('VendorHomeScreen: API calls completed.');

      if (!mounted) {
        print('VendorHomeScreen: Component unmounted during load.');
        return;
      }

      final statsResponse = results[0] as ApiResponse<Map<String, dynamic>>;
      final productsResponse = results[1] as ApiResponse<List<dynamic>>;

      print('VendorHomeScreen: Processing responses: Stats=${statsResponse.status}, Products=${productsResponse.status}');

      setState(() {
        // 1. Process Stats
        if (statsResponse.isSuccess && statsResponse.data != null) {
          final stats = statsResponse.data!;
          _todayStats = {
            'orders': stats['orders'] ?? 0,
            'revenue': (stats['revenue'] ?? 0.0).toDouble(),
            'avgOrderValue': (stats['avgOrderValue'] ?? 0.0).toDouble(),
            'rating': (stats['rating'] ?? 4.5).toDouble(),
            'newCustomers': stats['newCustomers'] ?? 0,
            'completionRate': stats['completionRate'] ?? 0,
            'revenueChange': stats['revenueChange']?.toString() ?? '0.0',
            'orderChange': stats['orderChange']?.toString() ?? '0.0',
          };
        } else {
          print('VendorHomeScreen: Stats API failed, using fallback.');
          _todayStats = {
            'orders': 0, 'revenue': 0.0, 'avgOrderValue': 0.0,
            'rating': 4.5, 'newCustomers': 0, 'completionRate': 0,
            'revenueChange': '0.0', 'orderChange': '0.0',
          };
        }

        // 3. Process Products
        if (productsResponse.isSuccess && productsResponse.data != null) {
          final List<dynamic> products = productsResponse.data!;
          _popularItems = products.map((p) => Meal.fromJson(p)).take(3).toList();
        } else {
          print('VendorHomeScreen: Products API failed, using vendor meals.');
          _popularItems = _vendor.meals.take(3).toList();
        }
        
        print('VendorHomeScreen: Data loading complete, hiding loading state.');
        _isLoading = false;
      });
    } catch (e) {
      print('VendorHomeScreen: Critical error during _loadData: $e');
      if (mounted) {
        setState(() {
          // Initialize empty stats to stop the loading screen even on error
          if (_todayStats.isEmpty) {
            _todayStats = {
              'orders': 0, 'revenue': 0.0, 'avgOrderValue': 0.0,
              'rating': 0.0, 'newCustomers': 0, 'completionRate': 0,
              'revenueChange': '0.0', 'orderChange': '0.0',
            };
          }
          _isLoading = false;
        });
      }
    }
  }



  @override
  Widget build(BuildContext context) {
    return Consumer<OrderProvider>(
      builder: (context, orderProvider, child) {
        if (_isLoading && orderProvider.orders.isEmpty && _todayStats.isEmpty) {
          return Scaffold(
            backgroundColor: Theme.of(context).primaryColor,
            body: const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          );
        }

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              _buildSliverAppBar(),
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    _buildQuickActions(orderProvider),
                    _buildStatsGrid(orderProvider),
                    _buildRecentActivity(),
                    _buildQuickInsights(),
                    _buildRecentOrders(orderProvider),
                    _buildPopularItems(),
                    const SizedBox(height: 100), // Space for bottom nav
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomNavBar(),
          floatingActionButton: _buildFloatingActionButton(),
        );
      },
    );
  }

  Widget _buildSliverAppBar() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;

       return SliverAppBar(
      expandedHeight: isSmallScreen ? 180 : 220,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: Theme.of(context).primaryColor,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).primaryColor,
                Theme.of(context).primaryColor.withValues(alpha: 0.7),
                Colors.deepPurple.withValues(alpha: 0.8)
              ]
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 16 : 20,
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Hero(
                        tag: 'vendor-avatar-${_vendor.id}',
                        child: Container(
                          width: isSmallScreen ? 60 : 70,
                          height: isSmallScreen ? 60 : 70,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 15,
                                spreadRadius: 2,
                              ),
                            ],
                            gradient: LinearGradient(
                              colors: [Colors.white, Colors.white.withValues(alpha: 0.9)],
                            ),
                          ),
                          child: CircleAvatar(
                            radius: isSmallScreen ? 27 : 32,
                            backgroundColor: Theme.of(context).primaryColor,
                            backgroundImage: _vendor.image.isNotEmpty
                                ? (_vendor.image.startsWith('http') 
                                    ? NetworkImage(_vendor.image) as ImageProvider
                                    : AssetImage(_vendor.image.contains('/') ? _vendor.image : 'assets/vendors/${_vendor.image}'))
                                : const AssetImage('assets/vendors/1.png'),
                            onBackgroundImageError: (_, __) {},
                          ),
                        ),
                      ),
                      SizedBox(width: isSmallScreen ? 12 : 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _vendor.name,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isSmallScreen ? 20 : 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.3),
                                    blurRadius: 4,
                                    offset: Offset(1, 1),
                                  ),
                                ],
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: isSmallScreen ? 6 : 8),
                            _buildStatusToggle(),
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
        const ModeSwitchButton(isDashboardMode: true),
        Container(
          margin: const EdgeInsets.only(right: 4),
          child: IconButton(
            icon: Stack(
              children: [
                const Icon(
                  Icons.notifications_outlined,
                  color: Colors.white,
                  size: 24,
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 12,
                      minHeight: 12,
                    ),
                    child: Text(
                      '${_recentActivities.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const NotificationsScreen()),
              );
            },
            tooltip: 'Notifications',
          ),
        ),
        Container(
          margin: const EdgeInsets.only(right: 8),
          child: IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white, size: 24),
            onPressed: _showMoreOptions,
            tooltip: 'More options',
          ),
        ),
      ],
    );
  }

  Widget _buildStatusToggle() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 10 : 12,
        vertical: isSmallScreen ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _isOpen ? Icons.store : Icons.store_mall_directory_outlined,
            color: Colors.white,
            size: isSmallScreen ? 14 : 16,
          ),
          SizedBox(width: isSmallScreen ? 6 : 8),
          Text(
            _isOpen ? 'OPEN' : 'CLOSED',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: isSmallScreen ? 10 : 12,
            ),
          ),
          SizedBox(width: isSmallScreen ? 6 : 8),
          Transform.scale(
            scale: isSmallScreen ? 0.8 : 1.0,
            child: Switch(
              value: _isOpen,
              onChanged: (value) {
                setState(() {
                  _isOpen = value;
                });
                _showStatusChangeSnackBar(value);
              },
              activeColor: Colors.green,
              inactiveThumbColor: Colors.red,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(OrderProvider orderProvider) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;
    final isSmallScreen = screenWidth < 360;

    final actions = [
      {
        'title': 'Add Item',
        'icon': Icons.add_circle_outline,
        'color': Colors.green,
        'gradient': [Colors.green, Colors.lightGreen],
        'onTap': () => _navigateToAddItem(),
      },
      {
        'title': 'View Orders',
        'icon': Icons.receipt_long,
        'color': Colors.blue,
        'gradient': [Colors.blue, Colors.lightBlue],
        'onTap': () => _navigateToOrders(),
      },
      {
        'title': 'Analytics',
        'icon': Icons.analytics_outlined,
        'color': Colors.purple,
        'gradient': [Colors.purple, Colors.deepPurple],
        'onTap': () => _showAnalytics(),
      },
      {
        'title': 'Settings',
        'icon': Icons.settings_outlined,
        'color': Colors.orange,
        'gradient': [Colors.orange, Colors.deepOrange],
        'onTap': () => _navigateToSettings(),
      },
    ];

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: isTablet ? 32 : 16,
        vertical: isSmallScreen ? 12 : 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Actions',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 12),
          GridView.count(
            crossAxisCount: isTablet ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: isTablet
                ? 1.1
                : (isSmallScreen ? 1.2 : 1.3),
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            children: actions
                .map((action) => _buildActionCard(action, isSmallScreen))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(Map<String, dynamic> action, bool isSmallScreen) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: action['onTap'] as VoidCallback,
        child: Container(
          constraints: BoxConstraints(
            minHeight: isSmallScreen ? 70 : 85,
          ),
          padding: EdgeInsets.all(isSmallScreen ? 6 : 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: action['gradient'] as List<Color>,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: (action['color'] as Color).withValues(alpha: 0.3),
                blurRadius: 8,
                spreadRadius: 1,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                action['icon'] as IconData,
                color: Colors.white,
                size: isSmallScreen ? 18 : 20,
              ),
              SizedBox(height: isSmallScreen ? 2 : 4),
              Flexible(
                child: Text(
                  action['title'] as String,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: isSmallScreen ? 9 : 11,
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsGrid(OrderProvider orderProvider) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;
    final isSmallScreen = screenWidth < 360;

    // Use provider for most accurate counts
    final ordersCount = orderProvider.orders.length.toString();
    final revenue = 'GHS ${orderProvider.totalRevenue.toStringAsFixed(2)}';

    return AnimatedBuilder(
      animation: _statsAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _statsAnimation.value,
          child: Opacity(
            opacity: _statsAnimation.value.clamp(0.0, 1.0),
            child: Container(
              margin: EdgeInsets.symmetric(
                horizontal: isTablet ? 32 : 16,
                vertical: isSmallScreen ? 8 : 12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Today\'s Stats',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: isTablet ? 4 : 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: isTablet
                        ? 1.2
                        : (isSmallScreen ? 1.3 : 1.4),
                    mainAxisSpacing: isSmallScreen ? 5 : 10,
                    crossAxisSpacing: isSmallScreen ? 5 : 10,
                    children: [
                      _buildStatCard(
                        'Today\'s Orders',
                        orderProvider.todayOrdersCount.toString(),
                        Icons.shopping_cart_outlined,
                        Colors.blue,
                        '+${_todayStats['orderChange'] ?? '0'}%',
                        isSmallScreen,
                      ),
                      _buildStatCard(
                        'Revenue',
                        'GHS ${orderProvider.todayRevenue.toStringAsFixed(2)}',
                        Icons.attach_money,
                        Colors.green,
                        '+${_todayStats['revenueChange'] ?? '0'}%',
                        isSmallScreen,
                      ),
                      _buildStatCard(
                        'Avg Rating',
                        _todayStats['rating']?.toStringAsFixed(1) ?? '0.0',
                        Icons.star_outline,
                        Colors.orange,
                        '+0.2',
                        isSmallScreen,
                      ),
                      _buildStatCard(
                        'Completion Rate',
                        '${_todayStats['completionRate']?.toString() ?? '0'}%',
                        Icons.check_circle_outline,
                        Colors.purple,
                        '+3%',
                        isSmallScreen,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
    String change,
    bool isSmallScreen,
  ) {
    return StatCard(
      title: title,
      value: value,
      icon: icon,
      color: color,
      change: change,
      isSmallScreen: isSmallScreen,
    );
  }

  Widget _buildRecentActivity() {
    return Container(
      margin: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Activity',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () => _showAllActivity(),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_recentActivities.isEmpty)
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.notifications_none_outlined,
                    size: 48,
                    color: Colors.grey[400],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'No recent activity',
                    style: TextStyle(color: Colors.grey[600], fontSize: 16),
                  ),
                ],
              ),
            )
          else
            ..._recentActivities.map(
              (activity) => _buildActivityItem(activity),
            ),
        ],
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> activity) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (activity['color'] as Color).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              activity['icon'] as IconData,
              color: activity['color'] as Color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity['message'] as String,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  activity['time'] as String,
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios, color: Colors.grey[400], size: 16),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideX(begin: 0.2, end: 0);
  }

  Widget _buildQuickInsights() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.indigo,
            Colors.purple,
            Colors.deepPurple,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.indigo.withValues(alpha: 0.3),
            blurRadius: 20,
            spreadRadius: 2,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.lightbulb_outline, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              const Text(
                'Quick Insights',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildInsightItem('Peak hours: 12PM - 2PM', Icons.schedule),
          _buildInsightItem(
            _popularItems.isNotEmpty
                ? 'Top item: ${_popularItems.first.name}'
                : 'No items in menu',
            Icons.star,
          ),
          _buildInsightItem(
            '${_todayStats['newCustomers'] ?? 0} new customers today',
            Icons.person_add,
          ),
        ],
      ),
    );
  }

  Widget _buildInsightItem(String text, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentOrders(OrderProvider orderProvider) {
    return AnimatedBuilder(
      animation: _cardAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 50 * (1 - _cardAnimation.value)),
          child: Opacity(
            opacity: _cardAnimation.value.clamp(0.0, 1.0),
            child: Container(
              margin: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Recent Orders',
                        style: Theme.of(context).textTheme.titleLarge!.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () => _navigateToOrders(),
                        child: const Text('View All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (orderProvider.orders.isEmpty)
                    Container(
                      padding: EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 48,
                            color: Colors.grey[400],
                          ),
                          SizedBox(height: 8),
                          Text(
                            'No orders yet today',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...orderProvider.orders.take(3).map((order) => _buildOrderCard(order)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOrderCard(Order order) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _navigateToOrderDetail(order),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _getStatusColor(order.status).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.receipt,
                    color: _getStatusColor(order.status),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order #${_getShortId(order.id)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${order.items.length} items • GHS ${order.totalAmount.toStringAsFixed(2)}',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              order.deliveryMethod == 'Pickup' ? Icons.store : Icons.delivery_dining,
                              size: 10,
                              color: Colors.blue,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              order.deliveryMethod,
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getStatusColor(order.status).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          order.status.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: _getStatusColor(order.status),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPopularItems() {
    return Container(
      margin: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Popular Items',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: _navigateToMenu,
                child: const Text('View Menu'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_popularItems.isEmpty)
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.restaurant_menu_outlined,
                    size: 48,
                    color: Colors.grey[400],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'No items in menu',
                    style: TextStyle(color: Colors.grey[600], fontSize: 16),
                  ),
                ],
              ),
            )
          else
            ..._popularItems.map((item) => _buildPopularItemCard(item)),
        ],
      ),
    );
  }

  Widget _buildPopularItemCard(Meal meal) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
                image: meal.image.isNotEmpty
                    ? DecorationImage(
                        image: AssetImage('assets/food/${meal.image}'),
                        fit: BoxFit.cover,
                        onError: (_, __) {},
                      )
                    : null,
              ),
              child: meal.image.isEmpty
                  ? Icon(Icons.fastfood, color: Colors.grey[400])
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meal.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${meal.orderCount} orders today',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            ),
            Text(
              'GHS ${meal.price.toStringAsFixed(2)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildBottomNavBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentNavIndex,
          onTap: _onNavTap,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: Theme.of(context).primaryColor,
          unselectedItemColor: Colors.grey[400],
          showSelectedLabels: true,
          showUnselectedLabels: true,
          elevation: 0,
          backgroundColor: Colors.white,
          selectedLabelStyle: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
          unselectedLabelStyle: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 11,
          ),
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
      ),
    );
  }

  Widget _buildFloatingActionButton() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).primaryColor.withValues(alpha: 0.4),
            blurRadius: 15,
            spreadRadius: 2,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: FloatingActionButton.extended(
        onPressed: _navigateToAddItem,
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        icon: Container(
          padding: EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.add, size: 20),
        ),
        label: const Text(
          'Add Item',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'preparing':
        return Colors.blue;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      case 'ready':
        return Colors.purple;
      case 'out_for_delivery':
        return Colors.indigo;
      default:
        return Colors.grey;
    }
  }

  void _onNavTap(int index) {
    if (index == _currentNavIndex) {
      return; // Don't navigate if already on the same tab
    }

    switch (index) {
      case 0:
        // Already on home
        break;
      case 1:
        _navigateToMenu();
        break;
      case 2:
        _navigateToOrders();
        break;
      case 3:
        _navigateToProfile();
        break;
    }
  }

  void _navigateToMenu() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => VendorMenuScreen(vendor: _vendor),
      ),
    );
  }

  String _getShortId(String id) {
    if (id.length <= 4) return id;
    return id.substring(id.length - 4);
  }

  void _navigateToOrders() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            VendorOrdersScreen(vendor: _vendor),
      ),
    );
  }

  void _navigateToProfile() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => VendorProfileScreen(vendor: _vendor),
      ),
    );
  }

  void _navigateToOrderDetail(Order order) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Order #${_getShortId(order.id)} details',
        ),
      ),
    );
  }

  void _navigateToAddItem() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VendorMenuScreen(vendor: _vendor),
      ),
    ).then((_) {
      // Refresh data when returning from menu screen
      _loadData();
    });
  }

  void _navigateToSettings() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings feature coming soon!')),
    );
  }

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
                leading: const Icon(Icons.storefront),
                title: const Text('Store Profile'),
                onTap: () {
                  Navigator.pop(context);
                  _navigateToProfile();
                },
              ),
              ListTile(
                leading: const Icon(Icons.restaurant_menu),
                title: const Text('Menu Management'),
                onTap: () {
                  Navigator.pop(context);
                  _navigateToMenu();
                },
              ),
              ListTile(
                leading: const Icon(Icons.history),
                title: const Text('Order History'),
                onTap: () {
                  Navigator.pop(context);
                  _navigateToOrders();
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.analytics),
                title: const Text('Analytics'),
                onTap: () {
                  Navigator.pop(context);
                  _showAnalytics();
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings),
                title: const Text('Settings'),
                onTap: () {
                  Navigator.pop(context);
                  _navigateToSettings();
                },
              ),
              ListTile(
                leading: const Icon(Icons.help_outline),
                title: const Text('Help & Support'),
                onTap: () {
                  Navigator.pop(context);
                  _showHelp();
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text('Logout', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _showLogoutDialog();
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _showAnalytics() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AnalyticsScreen(vendor: _vendor),
      ),
    );
  }

  void _showAllActivity() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Activity history feature coming soon!')),
    );
  }

  void _showHelp() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Help & Support feature coming soon!')),
    );
  }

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
              Navigator.of(context).pushReplacementNamed('/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }


  void _showStatusChangeSnackBar(bool isOpen) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isOpen
              ? 'Your store is now OPEN for orders'
              : 'Your store is now CLOSED',
        ),
        backgroundColor: isOpen ? Colors.green : Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
