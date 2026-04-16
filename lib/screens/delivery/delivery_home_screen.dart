import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import '../../models/delivery_partner.dart';
import '../../models/order.dart';
import 'delivery_orders_screen.dart';
import 'delivery_profile_screen.dart';
import 'delivery_earnings_screen.dart';
import 'delivery_map_screen.dart';
import '../../widgets/mode_switch_button.dart';
import '../../services/api_service.dart';
import '../customer/notifications_screen.dart';

class DeliveryHomeScreen extends StatefulWidget {
  final DeliveryPartner deliveryPartner;

  const DeliveryHomeScreen({super.key, required this.deliveryPartner});

  @override
  State<DeliveryHomeScreen> createState() => _DeliveryHomeScreenState();
}

class _DeliveryHomeScreenState extends State<DeliveryHomeScreen>
    with TickerProviderStateMixin {
  bool _isOnline = false;
  List<Order> _availableOrders = [];
  List<Order> _assignedOrders = [];
  List<Order> _myOrders = [];
  final int _currentNavIndex = 0;
  bool _isLoading = false;
  final ApiService _apiService = ApiService();
  Timer? _refreshTimer;
  Timer? _locationTimer;
  Position? _currentPosition;

  late AnimationController _statsAnimationController;
  late AnimationController _cardAnimationController;
  late Animation<double> _statsAnimation;
  late Animation<double> _cardAnimation;

  // Dynamic data from API
  Map<String, dynamic> _stats = {
    'deliveries': 0,
    'earnings': 0.0,
    'distance': 0.0,
    'rating': 5.0,
    'onlineTime': '0h 0m',
    'avgDeliveryTime': '0 min',
  };
  List<Map<String, dynamic>> _recentActivities = [];

  @override
  void initState() {
    super.initState();
    _loadData();
    _initAnimations();
    _startRefreshTimer();
    _startLocationTimer();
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
    _refreshTimer?.cancel();
    _locationTimer?.cancel();
    super.dispose();
  }

  void _startRefreshTimer() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 20), (timer) {
      if (mounted) {
        _loadData();
      }
    });
  }

  void _startLocationTimer() {
    _locationTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      if (_isOnline && _myOrders.isNotEmpty && mounted) {
        _shareLocationWithServer();
      }
    });
  }

  Future<void> _shareLocationWithServer() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      _currentPosition = position;
      for (var order in _myOrders) {
        await _apiService.updateDeliveryLocation(
          order.id,
          position.latitude,
          position.longitude,
        );
      }
    } catch (e) {
      debugPrint('Error sharing location: $e');
    }
  }

  Future<void> _loadData({bool isRefresh = false}) async {
    if (_isLoading && !isRefresh) return;
    if (!isRefresh) setState(() => _isLoading = true);

    try {
      // 1. Fetch Dashboard Stats
      final statsResponse = await _apiService.getDeliveryDashboardStats();

      // 2. Fetch My Deliveries (all orders assigned to this delivery partner)
      final deliveriesResponse = await _apiService.getMyDeliveries();

      // 3. Fetch completed/delivered orders for recent activity
      final completedResponse = await _apiService.getMyDeliveries();

      if (mounted) {
        setState(() {
          if (statsResponse.isSuccess && statsResponse.data != null) {
            _stats = Map<String, dynamic>.from(statsResponse.data as Map);
          }

          if (deliveriesResponse.isSuccess && deliveriesResponse.data != null) {
            final allDeliveries = deliveriesResponse.data!
                .map((orderData) => Order.fromJson(orderData))
                .toList();

            // Split into assigned (waiting to accept) and active (accepted/in progress)
            _assignedOrders = allDeliveries.where((order) {
              final status = order.status.toLowerCase();
              return status == 'pending' ||
                  status == 'assigned' ||
                  status == 'confirmed';
            }).toList();

            _myOrders = allDeliveries.where((order) {
              final status = order.status.toLowerCase();
              return status == 'out_for_delivery' ||
                  status == 'picked_up' ||
                  status == 'preparing';
            }).toList();
          }

          // Build recent activities from completed/delivered orders
          if (completedResponse.isSuccess && completedResponse.data != null) {
            final completedOrders = completedResponse.data!
                .map((orderData) => Order.fromJson(orderData))
                .where((order) {
                  final status = order.status.toLowerCase();
                  return status == 'delivered' || status == 'completed';
                })
                .toList();

            if (completedOrders.isNotEmpty) {
              _recentActivities = completedOrders
                  .map(
                    (order) => {
                      'type': 'order_completed',
                      'message': 'Delivered to ${order.customerName}',
                      'time': _formatOrderTime(order.orderTime),
                      'icon': Icons.check_circle,
                      'color': Colors.green,
                      'amount':
                          'GHS ${(order.totalAmount * 0.15).toStringAsFixed(2)}',
                    },
                  )
                  .toList();
            } else {
              // If no completed orders, show assigned orders as activity
              _recentActivities = _assignedOrders
                  .take(3)
                  .map(
                    (order) => {
                      'type': 'order_assigned',
                      'message': 'New order from ${order.vendorName}',
                      'time': _formatOrderTime(order.orderTime),
                      'icon': Icons.assignment_turned_in,
                      'color': Colors.purple,
                      'amount':
                          'GHS ${(order.totalAmount * 0.15).toStringAsFixed(2)}',
                    },
                  )
                  .toList();
            }
          } else {
            // Fallback: show assigned orders if no completed
            _recentActivities = _assignedOrders
                .take(3)
                .map(
                  (order) => {
                    'type': 'order_assigned',
                    'message': 'New order from ${order.vendorName}',
                    'time': _formatOrderTime(order.orderTime),
                    'icon': Icons.assignment_turned_in,
                    'color': Colors.purple,
                    'amount':
                        'GHS ${(order.totalAmount * 0.15).toStringAsFixed(2)}',
                  },
                )
                .toList();
          }

          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => _loadData(isRefresh: true),
        color: Colors.blue,
        backgroundColor: Colors.white,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildSliverAppBar(),
            SliverToBoxAdapter(
              child: Column(
                children: [
                  _buildOnlineToggle(),
                  if (_isLoading && _assignedOrders.isEmpty)
                    _buildShimmerPlaceholder()
                  else
                    _buildPriorityAssignedTasks(),
                  _buildQuickActions(),
                  _buildStatsGrid(),
                  if (_isLoading && _recentActivities.isEmpty)
                    _buildShimmerPlaceholder()
                  else
                    _buildRecentActivity(),
                  _buildAvailableOrders(), // Shows assigned orders (waiting to be accepted)
                  _buildMyDeliveries(), // Shows active deliveries (accepted orders in progress)
                  const SizedBox(height: 100), // Space for bottom nav
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(),
      floatingActionButton: _isOnline ? _buildFloatingActionButton() : null,
    );
  }

  Widget _buildShimmerPlaceholder() {
    return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          height: 120,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(16),
          ),
        )
        .animate(onPlay: (controller) => controller.repeat())
        .shimmer(
          duration: const Duration(milliseconds: 1200),
          color: Colors.white54,
        )
        .fadeOut(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        )
        .fadeIn(
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
  }

  Widget _buildSliverAppBar() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;

    return SliverAppBar(
      expandedHeight: isSmallScreen ? 160 : 180,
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
              colors: [Colors.blue, Colors.blue.withValues(alpha: 0.8)],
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
                        tag: 'delivery-avatar-${widget.deliveryPartner.id}',
                        child: Container(
                          width: isSmallScreen ? 50 : 60,
                          height: isSmallScreen ? 50 : 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: isSmallScreen ? 22 : 27,
                            backgroundImage:
                                widget.deliveryPartner.profileImage.isNotEmpty
                                ? (widget.deliveryPartner.profileImage
                                          .startsWith('http')
                                      ? NetworkImage(
                                              widget
                                                  .deliveryPartner
                                                  .profileImage,
                                            )
                                            as ImageProvider
                                      : AssetImage(
                                          widget.deliveryPartner.profileImage
                                                  .contains('/')
                                              ? widget
                                                    .deliveryPartner
                                                    .profileImage
                                              : 'assets/delivery/${widget.deliveryPartner.profileImage}',
                                        ))
                                : null,
                            onBackgroundImageError:
                                widget.deliveryPartner.profileImage.isNotEmpty
                                ? (_, __) {}
                                : null,
                            child: widget.deliveryPartner.profileImage.isEmpty
                                ? Icon(
                                    Icons.delivery_dining,
                                    color: Colors.white,
                                    size: isSmallScreen ? 24 : 30,
                                  )
                                : null,
                          ),
                        ),
                      ),
                      SizedBox(width: isSmallScreen ? 12 : 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hello, ${widget.deliveryPartner.name.split(' ').first}!',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isSmallScreen ? 18 : 22,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: isSmallScreen ? 4 : 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.star,
                                  color: Colors.yellow[300],
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${widget.deliveryPartner.rating} Rating',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Icon(
                                  Icons.local_shipping,
                                  color: Colors.white.withValues(alpha: 0.8),
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${widget.deliveryPartner.totalDeliveries} deliveries',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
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
                if (_availableOrders.isNotEmpty)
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
                        '${_availableOrders.length}',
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
                MaterialPageRoute(
                  builder: (context) => const NotificationsScreen(),
                ),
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

  Widget _buildOnlineToggle() {
    return Container(
      margin: const EdgeInsets.all(16),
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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _isOnline
                  ? Colors.green.withValues(alpha: 0.1)
                  : Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _isOnline ? Icons.online_prediction : Icons.offline_bolt,
              color: _isOnline ? Colors.green : Colors.grey,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isOnline ? 'You\'re Online' : 'You\'re Offline',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _isOnline ? Colors.green : Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isOnline
                      ? 'Ready to receive delivery requests'
                      : 'Go online to start receiving orders',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
          // Using a GestureDetector with a custom toggle for more reliable state
          GestureDetector(
            onTap: () {
              setState(() {
                _isOnline = !_isOnline;
              });
              _showStatusChangeSnackBar(_isOnline);
              // Also notify the API about status change
              _updateOnlineStatus(_isOnline);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 52,
              height: 28,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: _isOnline ? Colors.green : Colors.grey[400],
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment: _isOnline
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isOnline ? Icons.check : Icons.remove,
                    size: 16,
                    color: _isOnline ? Colors.green : Colors.grey,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _updateOnlineStatus(bool isOnline) async {
    try {
      // Call API to update delivery partner online status
      // This would typically be an API call to notify the server
      debugPrint('Delivery partner online status: $isOnline');
    } catch (e) {
      debugPrint('Error updating online status: $e');
    }
  }

  Widget _buildQuickActions() {
    final actions = [
      {
        'title': 'Assigned',
        'subtitle': 'Orders',
        'count':
            '${_assignedOrders.length}', // Orders assigned to the delivery partner
        'icon': Icons.assignment_turned_in,
        'color': Colors.purple,
        'onTap': () => _navigateToOrders(),
      },
      {
        'title': 'Active',
        'subtitle': 'Deliveries',
        'count': '${_myOrders.length}', // Orders accepted and in progress
        'icon': Icons.local_shipping,
        'color': Colors.blue,
        'onTap': () => _navigateToOrders(),
      },
      {
        'title': 'Completed',
        'subtitle': 'Today',
        'count': '${_stats['completedToday'] ?? 0}', // Orders completed today
        'icon': Icons.check_circle,
        'color': Colors.green,
        'onTap': () => _navigateToOrders(),
      },
      {
        'title': 'Map',
        'subtitle': 'View',
        'count': 'Navigate',
        'icon': Icons.map,
        'color': Colors.orange,
        'onTap': () => _navigateToMap(),
      },
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: actions.map((action) {
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: action['onTap'] as VoidCallback,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 8,
                    ),
                    decoration: BoxDecoration(
                      color: (action['color'] as Color).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (action['color'] as Color).withValues(
                          alpha: 0.3,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          action['icon'] as IconData,
                          color: action['color'] as Color,
                          size: 20,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          action['count'] as String,
                          style: TextStyle(
                            color: action['color'] as Color,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          action['title'] as String,
                          style: TextStyle(
                            color: action['color'] as Color,
                            fontWeight: FontWeight.w500,
                            fontSize: 9,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                        ),
                        Text(
                          action['subtitle'] as String,
                          style: TextStyle(
                            color: action['color'] as Color,
                            fontWeight: FontWeight.w500,
                            fontSize: 9,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStatsGrid() {
    // Calculate completed orders count from the delivered orders in stats
    final completedToday = _stats['completedToday'] ?? 0;
    final distanceCovered = _stats['distanceCovered'] ?? 0.0;
    final avgDeliveryTime = _stats['avgDeliveryTime'] ?? 0;
    final onlineTime = _stats['onlineTime'] ?? '0h 0m';

    return AnimatedBuilder(
      animation: _statsAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _statsAnimation.value,
          child: Opacity(
            opacity: _statsAnimation.value.clamp(0.0, 1.0),
            child: Container(
              margin: const EdgeInsets.all(16),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: [
                  _buildStatCard(
                    'Orders Completed',
                    completedToday.toString(),
                    Icons.check_circle_outline,
                    Colors.green,
                    'Today\'s deliveries',
                  ),
                  _buildStatCard(
                    'Distance Covered',
                    '${distanceCovered.toStringAsFixed(1)} km',
                    Icons.route,
                    Colors.blue,
                    'Total distance today',
                  ),
                  _buildStatCard(
                    'Avg Delivery Time',
                    '$avgDeliveryTime min',
                    Icons.timer,
                    Colors.orange,
                    'Per delivery',
                  ),
                  _buildStatCard(
                    'Online Time',
                    onlineTime.toString(),
                    Icons.access_time,
                    Colors.purple,
                    'Time online today',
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
    String subtitle,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            spreadRadius: 1,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 16),
              ),
              const Icon(Icons.trending_up, color: Colors.green, size: 14),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(fontSize: 9, color: Colors.grey[500]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Activity',
                style: Theme.of(context).textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              TextButton(
                onPressed: () => _showAllActivity(),
                child: const Text('View All', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._recentActivities
              .take(2)
              .map((activity) => _buildActivityItem(activity)),
        ],
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> activity) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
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
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: (activity['color'] as Color).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              activity['icon'] as IconData,
              color: activity['color'] as Color,
              size: 16,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity['message'] as String,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      activity['time'] as String,
                      style: TextStyle(color: Colors.grey[600], fontSize: 10),
                    ),
                    if (activity['amount'] != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          activity['amount'] as String,
                          style: const TextStyle(
                            color: Colors.green,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios, color: Colors.grey[400], size: 12),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideX(begin: 0.2, end: 0);
  }

  Widget _buildAvailableOrders() {
    // Shows orders that have been assigned to the delivery partner (waiting to be accepted)
    return AnimatedBuilder(
      animation: _cardAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 50 * (1 - _cardAnimation.value)),
          child: Opacity(
            opacity: _cardAnimation.value,
            child: Container(
              margin: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Available Orders',
                        style: Theme.of(context).textTheme.titleLarge!.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      TextButton(
                        onPressed: _navigateToOrders,
                        child: const Text(
                          'View All',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_assignedOrders.isEmpty)
                    _buildEmptyState(
                      'No available orders',
                      Icons.assignment_outlined,
                    )
                  else
                    ..._assignedOrders
                        .take(2)
                        .map(
                          (order) => _buildOrderCard(order, true),
                        ), // true = show Accept button
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMyDeliveries() {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'My Deliveries',
                style: Theme.of(context).textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              TextButton(
                onPressed: _navigateToOrders,
                child: const Text('View All', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_myOrders.isEmpty)
            _buildEmptyState(
              'No active deliveries',
              Icons.local_shipping_outlined,
            )
          else
            ..._myOrders.map(
              (order) => _buildOrderCard(order, false),
            ), // Show all accepted orders (in progress)
        ],
      ),
    );
  }

  Widget _buildOrderCard(Order order, bool isAvailable) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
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
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isAvailable
                            ? Colors.orange.withValues(alpha: 0.1)
                            : Colors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        isAvailable ? Icons.assignment : Icons.local_shipping,
                        color: isAvailable ? Colors.orange : Colors.blue,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Order #${order.id.length > 4 ? order.id.substring(order.id.length - 4) : order.id}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            order.customerName,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            '${order.items.length} items • GHS ${order.totalAmount}',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isAvailable)
                      ElevatedButton(
                        onPressed: () => _acceptOrder(order),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          minimumSize: const Size(0, 28),
                        ),
                        child: const Text(
                          'Accept',
                          style: TextStyle(fontSize: 11),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'In Progress',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.location_on, size: 12, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        order.address,
                        style: TextStyle(color: Colors.grey[500], fontSize: 10),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(Icons.access_time, size: 12, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Text(
                      _formatOrderTime(order.orderTime),
                      style: TextStyle(color: Colors.grey[500], fontSize: 10),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            order.deliveryMethod == 'Pickup'
                                ? Icons.store
                                : Icons.delivery_dining,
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
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color:
                            order.paymentMethod.toLowerCase().contains('cash')
                            ? Colors.orange.withValues(alpha: 0.1)
                            : Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            order.paymentMethod.toLowerCase().contains('cash')
                                ? Icons.payments
                                : Icons.credit_card,
                            size: 10,
                            color:
                                order.paymentMethod.toLowerCase().contains(
                                  'cash',
                                )
                                ? Colors.orange
                                : Colors.green,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            order.paymentMethod,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color:
                                  order.paymentMethod.toLowerCase().contains(
                                    'cash',
                                  )
                                  ? Colors.orange
                                  : Colors.green,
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
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 40, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text(
              message,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ],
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
        currentIndex: _currentNavIndex,
        onTap: _onNavTap,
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
            icon: Icon(Icons.map_outlined),
            activeIcon: Icon(Icons.map),
            label: 'Map',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.attach_money_outlined),
            activeIcon: Icon(Icons.attach_money),
            label: 'Earnings',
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

  Widget _buildPriorityAssignedTasks() {
    if (_assignedOrders.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple.shade700, Colors.purple.shade900],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.assignment_turned_in,
                color: Colors.white,
                size: 24,
              ),
              const SizedBox(width: 10),
              const Text(
                'Priority Task Assigned!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_assignedOrders.length} New',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ..._assignedOrders
              .take(1)
              .map(
                (order) => Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'From: ${order.vendorName}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Deliver to: ${order.customerName}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                'Earnings: GHS ${(order.totalAmount * 0.15).toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Colors.greenAccent,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => _acceptOrder(order),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.purple.shade900,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'ACCEPT TASK',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(color: Colors.white24),
                    TextButton(
                      onPressed: () => _navigateToOrderDetail(order),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'View All Assigned Tasks',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward,
                            color: Colors.white70,
                            size: 14,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    ).animate().shimmer(duration: 2.seconds).fadeIn();
  }

  Widget _buildFloatingActionButton() {
    return FloatingActionButton.extended(
      onPressed: _navigateToOrders,
      backgroundColor: Colors.blue,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.assignment),
      label: Text('${_availableOrders.length} Orders'),
    );
  }

  String _formatOrderTime(DateTime orderTime) {
    final now = DateTime.now();
    final difference = now.difference(orderTime);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  void _onNavTap(int index) {
    if (index == _currentNavIndex) return;

    switch (index) {
      case 0:
        // Already on home
        break;
      case 1:
        _navigateToMap();
        break;
      case 2:
        _navigateToOrders();
        break;
      case 3:
        _navigateToEarnings();
        break;
      case 4:
        _navigateToProfile();
        break;
    }
  }

  void _navigateToMap() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            DeliveryMapScreen(deliveryPartner: widget.deliveryPartner),
      ),
    );
  }

  void _navigateToOrders() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            DeliveryOrdersScreen(deliveryPartner: widget.deliveryPartner),
      ),
    );
  }

  void _navigateToEarnings() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            DeliveryEarningsScreen(deliveryPartner: widget.deliveryPartner),
      ),
    );
  }

  void _navigateToProfile() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            DeliveryProfileScreen(deliveryPartner: widget.deliveryPartner),
      ),
    );
  }

  void _navigateToOrderDetail(Order order) {
    _showOrderDetailsSheet(order);
  }

  Future<void> _acceptOrder(Order order) async {
    // Show loading
    final snackBar = SnackBar(
      content: Row(
        children: [
          const CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          const SizedBox(width: 12),
          Text(
            'Accepting Order #${order.id.length > 4 ? order.id.substring(order.id.length - 4) : order.id}...',
          ),
        ],
      ),
      duration: const Duration(seconds: 10),
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);

    try {
      final response = await _apiService.acceptDelivery(order.id);

      if (response.isSuccess && mounted) {
        // Also update the main order status as a backup/sync measure
        await _apiService.updateOrderStatus(order.id, {
          'status': 'out_for_delivery',
        });

        setState(() {
          _availableOrders.remove(order);
          _assignedOrders.remove(order);
          _myOrders.add(order);
        });

        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Order #${order.id.length > 4 ? order.id.substring(order.id.length - 4) : order.id} accepted! Go to the vendor to pickup.',
            ),
            backgroundColor: Colors.green,
            action: SnackBarAction(
              label: 'NAVIGATE',
              textColor: Colors.white,
              onPressed: () => _navigateToMap(),
            ),
          ),
        );
        _loadData(); // Ensure stats are refreshed
      } else {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: ${response.message}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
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
                leading: const Icon(Icons.map),
                title: const Text('Navigation'),
                onTap: () {
                  Navigator.pop(context);
                  _navigateToMap();
                },
              ),
              ListTile(
                leading: const Icon(Icons.history),
                title: const Text('Delivery History'),
                onTap: () {
                  Navigator.pop(context);
                  _showHistory();
                },
              ),
              ListTile(
                leading: const Icon(Icons.help_outline),
                title: const Text('Help & Support'),
                onTap: () {
                  Navigator.pop(context);
                  _showSupport();
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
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

  void _showAllActivity() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Activity history feature coming soon!')),
    );
  }

  void _showHistory() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Delivery history feature coming soon!')),
    );
  }

  void _showSupport() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Support feature coming soon!')),
    );
  }

  void _showOrderDetailsSheet(Order order) {
    final deliveryFee = order.totalAmount * 0.15;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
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
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order #${order.id.length > 4 ? order.id.substring(order.id.length - 4) : order.id}',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              _formatOrderTime(order.orderTime),
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                        _buildStatusBadge(order.status),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildDetailSection('Delivery Information', [
                      _buildDetailRow(
                        Icons.person,
                        'Customer',
                        order.customerName,
                      ),
                      _buildDetailRow(Icons.phone, 'Phone', order.phoneNumber),
                      _buildDetailRow(
                        Icons.location_on,
                        'Drop-off',
                        order.address,
                      ),
                      _buildDetailRow(Icons.store, 'Pick-up', order.vendorName),
                    ]),
                    const SizedBox(height: 20),
                    _buildDetailSection('Order Summary', [
                      ...order.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Text(
                                '${item.quantity}x',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Text(item.meal.name)),
                              Text('GHS ${item.meal.price.toStringAsFixed(2)}'),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Item Total',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Text('GHS ${order.totalAmount.toStringAsFixed(2)}'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Your Earnings (15%)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                          Text(
                            'GHS ${deliveryFee.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ]),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    if (order.status.toLowerCase() == 'ready' ||
                        order.status.toLowerCase() == 'prepared')
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _pickupOrder(order);
                          },
                          icon: const Icon(Icons.shopping_bag),
                          label: const Text('MARK AS PICKED UP'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      )
                    else if (order.status.toLowerCase() == 'out_for_delivery')
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _completeOrder(order);
                          },
                          icon: const Icon(Icons.check_circle),
                          label: const Text('MARK AS DELIVERED'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Calling ${order.customerName}...',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.phone),
                            label: const Text('Call'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              _navigateToMap();
                            },
                            icon: const Icon(Icons.navigation),
                            label: const Text('Navigate'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color = Colors.grey;
    String label = status.toUpperCase();

    switch (status.toLowerCase()) {
      case 'ready':
      case 'prepared':
        color = Colors.orange;
        label = 'READY FOR PICKUP';
        break;
      case 'out_for_delivery':
        color = Colors.blue;
        label = 'OUT FOR DELIVERY';
        break;
      case 'delivered':
      case 'completed':
        color = Colors.green;
        label = 'DELIVERED';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildDetailSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(color: Colors.grey[500], fontSize: 11),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickupOrder(Order order) async {
    final snackBar = SnackBar(
      content: const Text('Updating status...'),
      duration: const Duration(seconds: 10),
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);

    try {
      final response = await _apiService.pickupDelivery(order.id);
      if (response.isSuccess && mounted) {
        // Backup status update
        await _apiService.updateOrderStatus(order.id, {
          'status': 'out_for_delivery',
        });

        setState(() {
          order.updateStatus('out_for_delivery');
          _loadData();
        });
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order picked up!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _completeOrder(Order order) async {
    final snackBar = SnackBar(
      content: const Text('Completing delivery...'),
      duration: const Duration(seconds: 10),
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);

    // Calculate points to award (15% of order total as points)
    final int pointsToAward = (order.totalAmount * 0.15).toInt();

    try {
      final response = await _apiService.markAsDelivered(order.id);
      if (response.isSuccess && mounted) {
        // CRITICAL: Ensure main order is marked as delivered to award points/earnings
        await _apiService.updateOrderStatus(order.id, {'status': 'delivered'});

        // Award points to the delivery partner
        await _apiService.awardDeliveryPoints(order.id, pointsToAward);

        setState(() {
          order.updateStatus('delivered');
          _myOrders.remove(order);
        });

        ScaffoldMessenger.of(context).clearSnackBars();
        _showPointsCelebration(order, pointsToAward);
        _loadData(); // Refresh stats and lists
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _showPointsCelebration(Order order, int points) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.stars,
              color: Colors.orange,
              size: 80,
            ).animate().scale(delay: 200.ms).shimmer(),
            const SizedBox(height: 20),
            const Text(
              'Great Job!',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              'You successfully delivered Order #${order.id.length > 4 ? order.id.substring(order.id.length - 4) : order.id}',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '+$points Points',
                style: const TextStyle(
                  color: Colors.green,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('CONTINUE'),
              ),
            ),
          ],
        ),
      ),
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
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  void _showStatusChangeSnackBar(bool isOnline) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isOnline
              ? 'You\'re now online and ready for deliveries'
              : 'You\'re now offline',
        ),
        backgroundColor: isOnline ? Colors.green : Colors.grey,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
