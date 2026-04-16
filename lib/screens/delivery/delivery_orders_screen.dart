import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/delivery_partner.dart';
import '../../models/order.dart';

import '../../services/api_service.dart';
import 'delivery_home_screen.dart';
import 'delivery_earnings_screen.dart';
import 'delivery_profile_screen.dart';

class DeliveryOrdersScreen extends StatefulWidget {
  final DeliveryPartner deliveryPartner;

  const DeliveryOrdersScreen({super.key, required this.deliveryPartner});

  @override
  State<DeliveryOrdersScreen> createState() => _DeliveryOrdersScreenState();
}

class _DeliveryOrdersScreenState extends State<DeliveryOrdersScreen>
    with TickerProviderStateMixin {
  final int _currentIndex = 1;
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  List<Order> _allOrders = [];
  List<Order> _availableOrders = [];
  List<Order> _assignedOrders = [];
  List<Order> _myOrders = [];
  List<Order> _completedOrders = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadOrders();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders({bool isRefresh = false}) async {
    if (_isLoading && !isRefresh) return;
    if (!isRefresh) setState(() => _isLoading = true);

    try {
      final apiService = ApiService();

      // 1. Fetch all available deliveries (all orders ready for delivery)
      final response = await apiService.getAvailableDeliveries();

      // 2. Fetch my deliveries (assigned and accepted orders)
      final myDeliveriesResponse = await apiService.getMyDeliveries();

      if (mounted) {
        List<Order> allAvailableOrders = [];
        List<Order> myDeliveries = [];

        // Process available deliveries
        if (response.data != null) {
          allAvailableOrders = (response.data as List)
              .map((orderData) => Order.fromJson(orderData))
              .where((order) => order.deliveryMethod == 'Delivery')
              .toList();
        }

        // Process my deliveries
        if (myDeliveriesResponse.isSuccess &&
            myDeliveriesResponse.data != null) {
          myDeliveries = (myDeliveriesResponse.data as List)
              .map((orderData) => Order.fromJson(orderData))
              .toList();
        }

        // Combine all orders for "All Orders" tab
        final allOrdersCombined = [...allAvailableOrders, ...myDeliveries];

        // Remove duplicates based on order ID
        final uniqueOrderIds = <String>{};
        final uniqueOrders = <Order>[];
        for (final order in allOrdersCombined) {
          if (!uniqueOrderIds.contains(order.id)) {
            uniqueOrderIds.add(order.id);
            uniqueOrders.add(order);
          }
        }

        setState(() {
          // Available: All orders that are ready for pickup (status: ready/prepared)
          _allOrders = uniqueOrders
              .where(
                (order) =>
                    order.status.toLowerCase() == 'ready' ||
                    order.status.toLowerCase() == 'prepared',
              )
              .toList();

          // Assigned: Orders assigned directly to this partner (status: pending, assigned, confirmed)
          _assignedOrders = myDeliveries
              .where(
                (order) =>
                    order.status.toLowerCase() == 'pending' ||
                    order.status.toLowerCase() == 'assigned' ||
                    order.status.toLowerCase() == 'confirmed',
              )
              .toList();

          // My Orders: Accepted deliveries in progress (status: out_for_delivery, picked_up)
          _myOrders = myDeliveries
              .where(
                (order) =>
                    order.status.toLowerCase() == 'out_for_delivery' ||
                    order.status.toLowerCase() == 'picked_up' ||
                    order.status.toLowerCase() == 'in_transit',
              )
              .toList();

          // Completed: All delivered/completed orders
          _completedOrders = myDeliveries
              .where(
                (order) =>
                    order.status.toLowerCase() == 'delivered' ||
                    order.status.toLowerCase() == 'completed',
              )
              .toList();

          // If no orders in specific categories, show all orders in Available
          if (_allOrders.isEmpty && uniqueOrders.isNotEmpty) {
            _allOrders = uniqueOrders;
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading orders: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<Order> get _filteredOrders {
    List<Order> orders;
    switch (_tabController.index) {
      case 0:
        // Available tab - show all orders ready for delivery (from allOrders)
        orders = _allOrders;
        break;
      case 1:
        // Assigned tab - show all assigned/pending/confirmed orders
        orders = _assignedOrders;
        break;
      case 2:
        // My Orders tab - show in-progress deliveries
        orders = _myOrders;
        break;
      case 3:
        // Completed tab - show delivered orders
        orders = _completedOrders;
        break;
      default:
        orders = [];
    }

    if (_searchController.text.isNotEmpty) {
      final searchTerm = _searchController.text.toLowerCase();
      orders = orders.where((order) {
        return order.customerName.toLowerCase().contains(searchTerm) ||
            order.id.toLowerCase().contains(searchTerm) ||
            order.address.toLowerCase().contains(searchTerm);
      }).toList();
    }

    return orders;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 360;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          '🚚 Delivery Orders',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: isSmallScreen ? 18 : 20,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.blue, Colors.blue.withValues(alpha: 0.8)],
            ),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: const Icon(Icons.refresh, size: 24),
              onPressed: () => _loadOrders(),
              tooltip: 'Refresh orders',
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(100),
          child: Column(children: [_buildSearchBar(), _buildTabBar()]),
        ),
      ),
      body: Column(
        children: [
          _buildStatsRow(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOrdersList('available'),
                _buildOrdersList('assigned'),
                _buildOrdersList('my_orders'),
                _buildOrdersList('completed'),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: TextField(
          controller: _searchController,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Search orders, customers...',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
            prefixIcon: Icon(
              Icons.search,
              color: Colors.white.withValues(alpha: 0.7),
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
          onChanged: (value) => setState(() {}),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white.withValues(alpha: 0.1),
      child: TabBar(
        controller: _tabController,
        indicatorColor: Colors.white,
        indicatorWeight: 3,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        isScrollable: false,
        onTap: (index) => setState(() {}),
        tabs: [
          Tab(text: 'Available (${_allOrders.length})'),
          Tab(text: 'Assigned (${_assignedOrders.length})'),
          Tab(text: 'My Orders (${_myOrders.length})'),
          Tab(text: 'Completed (${_completedOrders.length})'),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    final totalEarnings = _completedOrders.fold<double>(
      0,
      (sum, order) => sum + (order.totalAmount * 0.15),
    );
    final todayDeliveries = _completedOrders.where((order) {
      final today = DateTime.now();
      return order.orderTime.day == today.day &&
          order.orderTime.month == today.month &&
          order.orderTime.year == today.year;
    }).length;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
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
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            'Available',
            _allOrders.length.toString(),
            Icons.assignment,
            Colors.orange,
          ),
          _buildStatItem(
            'Assigned',
            _assignedOrders.length.toString(),
            Icons.assignment_turned_in,
            Colors.purple,
          ),
          _buildStatItem(
            'Active',
            _myOrders.length.toString(),
            Icons.local_shipping,
            Colors.blue,
          ),
          _buildStatItem(
            'Today',
            todayDeliveries.toString(),
            Icons.today,
            Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersList(String type) {
    if (_isLoading && _filteredOrders.isEmpty) {
      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: 3,
        itemBuilder: (context, index) => _buildShimmerPlaceholder(),
      );
    }

    final filteredOrders = _filteredOrders;

    if (filteredOrders.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _loadOrders(isRefresh: true),
        color: Colors.blue,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: _buildEmptyState(type),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadOrders(isRefresh: true),
      color: Colors.blue,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: filteredOrders.length,
        itemBuilder: (context, index) {
          final order = filteredOrders[index];
          return _buildOrderCard(order, type);
        },
      ),
    );
  }

  Widget _buildShimmerPlaceholder() {
    return Container(
          margin: const EdgeInsets.only(bottom: 16),
          height: 160,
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

  Widget _buildOrderCard(Order order, String type) {
    Color statusColor;
    IconData statusIcon;
    String actionText = '';
    VoidCallback? actionCallback;

    // Determine status color and icon based on order status
    final orderStatus = order.status.toLowerCase();

    switch (orderStatus) {
      case 'pending':
      case 'assigned':
      case 'confirmed':
        statusColor = Colors.purple;
        statusIcon = Icons.assignment_turned_in;
        actionText = 'Accept';
        actionCallback = () => _acceptOrder(order);
        break;
      case 'ready':
      case 'prepared':
        statusColor = Colors.orange;
        statusIcon = Icons.restaurant;
        actionText = 'Accept & Pickup';
        actionCallback = () => _acceptOrder(order);
        break;
      case 'out_for_delivery':
      case 'picked_up':
      case 'in_transit':
        statusColor = Colors.blue;
        statusIcon = Icons.local_shipping;
        actionText = 'Complete Delivery';
        actionCallback = () => _completeOrder(order);
        break;
      case 'delivered':
      case 'completed':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.help;
    }

    // Override based on tab type
    switch (type) {
      case 'available':
        if (orderStatus != 'ready' && orderStatus != 'prepared') {
          actionText = '';
          actionCallback = null;
        }
        break;
      case 'assigned':
        if (orderStatus == 'pending' ||
            orderStatus == 'assigned' ||
            orderStatus == 'confirmed') {
          actionText = 'Accept';
          actionCallback = () => _acceptOrder(order);
        }
        break;
      case 'my_orders':
        // Show appropriate action for in-progress orders
        break;
      case 'completed':
        actionText = '';
        actionCallback = null;
        break;
    }

    final deliveryFee = order.totalAmount * 0.15; // 15% delivery fee

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showOrderDetails(order),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(statusIcon, color: statusColor, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Order #${order.id.length > 4 ? order.id.substring(order.id.length - 4) : order.id}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  order.status.toUpperCase().replaceAll(
                                    '_',
                                    ' ',
                                  ),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: statusColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            order.customerName,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '${order.items.length} items • Order: GHS ${order.totalAmount}',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 16,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              order.address,
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.phone, size: 16, color: Colors.grey[600]),
                          const SizedBox(width: 8),
                          Text(
                            order.phoneNumber,
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 13,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.access_time,
                            size: 16,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatOrderTime(order.orderTime),
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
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
                                  order.paymentMethod.toLowerCase().contains(
                                    'cash',
                                  )
                                  ? Colors.orange.withValues(alpha: 0.1)
                                  : Colors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  order.paymentMethod.toLowerCase().contains(
                                        'cash',
                                      )
                                      ? Icons.payments
                                      : Icons.credit_card,
                                  size: 10,
                                  color:
                                      order.paymentMethod
                                          .toLowerCase()
                                          .contains('cash')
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
                                        order.paymentMethod
                                            .toLowerCase()
                                            .contains('cash')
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
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Delivery Fee: GHS ${deliveryFee.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.green,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (actionText.isNotEmpty && actionCallback != null) ...[
                      ElevatedButton(
                        onPressed: actionCallback,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: statusColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          minimumSize: const Size(0, 32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(actionText),
                      ),
                      const SizedBox(width: 8),
                    ],
                    OutlinedButton(
                      onPressed: () => _showOrderDetails(order),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: statusColor,
                        side: BorderSide(color: statusColor),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 32),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Details'),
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

  Widget _buildEmptyState(String type) {
    String message;
    String subtitle;
    IconData icon;

    if (_searchController.text.isNotEmpty) {
      message = 'No orders found';
      subtitle = 'Try adjusting your search terms';
      icon = Icons.search_off;
    } else {
      switch (type) {
        case 'available':
          message = 'No available orders';
          subtitle = 'New orders will appear here when ready for delivery';
          icon = Icons.assignment_outlined;
          break;
        case 'assigned':
          message = 'No assigned tasks';
          subtitle = 'Orders assigned directly to you will appear here';
          icon = Icons.assignment_turned_in_outlined;
          break;
        case 'my_orders':
          message = 'No active deliveries';
          subtitle = 'Accepted orders will appear here';
          icon = Icons.local_shipping_outlined;
          break;
        case 'completed':
          message = 'No completed deliveries';
          subtitle = 'Delivered orders will appear here';
          icon = Icons.check_circle_outline;
          break;
        default:
          message = 'No orders';
          subtitle = 'Orders will appear here';
          icon = Icons.inbox_outlined;
      }
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
          if (_searchController.text.isNotEmpty) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                _searchController.clear();
                setState(() {});
              },
              icon: const Icon(Icons.clear),
              label: const Text('Clear Search'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ],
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
                builder: (context) =>
                    DeliveryHomeScreen(deliveryPartner: widget.deliveryPartner),
              ),
            );
          } else if (index == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => DeliveryEarningsScreen(
                  deliveryPartner: widget.deliveryPartner,
                ),
              ),
            );
          } else if (index == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => DeliveryProfileScreen(
                  deliveryPartner: widget.deliveryPartner,
                ),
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

  Future<void> _acceptOrder(Order order) async {
    // Show loading indicator
    final snackBar = SnackBar(
      content: Row(
        children: [
          const CircularProgressIndicator(strokeWidth: 2),
          const SizedBox(width: 12),
          Text('Accepting order...'),
        ],
      ),
      duration: const Duration(seconds: 10),
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);

    try {
      final apiService = ApiService();
      final response = await apiService.acceptDelivery(order.id);

      if (response.isSuccess && mounted) {
        // Backup status update
        await apiService.updateOrderStatus(order.id, {
          'status': 'out_for_delivery',
        });

        setState(() {
          // Status might stay 'ready' but it's now 'mine'
          _availableOrders.remove(order);
          _assignedOrders.remove(order);
          _myOrders.add(order);
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Order #${order.id.length > 4 ? order.id.substring(order.id.length - 4) : order.id} accepted! Please pick it up from the vendor.',
              ),
              backgroundColor: Colors.green,
              action: SnackBarAction(
                label: 'Navigate',
                textColor: Colors.white,
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Opening navigation...')),
                  );
                },
              ),
            ),
          );
        }
        _loadOrders(); // Sync stats
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to accept order: ${response.message}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error accepting order: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _pickupOrder(Order order) async {
    final snackBar = SnackBar(
      content: Row(
        children: [
          const CircularProgressIndicator(strokeWidth: 2),
          const SizedBox(width: 12),
          Text('Marking as picked up...'),
        ],
      ),
      duration: const Duration(seconds: 10),
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);

    try {
      final apiService = ApiService();
      final response = await apiService.pickupDelivery(order.id);

      if (response.isSuccess && mounted) {
        // Backup status update
        await apiService.updateOrderStatus(order.id, {
          'status': 'out_for_delivery',
        });

        setState(() {
          order.updateStatus('out_for_delivery');
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Order picked up! Navigate to customer.'),
              backgroundColor: Colors.green,
            ),
          );
        }
        _loadOrders(); // Sync stats
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to pickup order: ${response.message}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking up order: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _completeOrder(Order order) async {
    // Show loading indicator
    final snackBar = SnackBar(
      content: Row(
        children: [
          const CircularProgressIndicator(strokeWidth: 2),
          const SizedBox(width: 12),
          Text('Completing order...'),
        ],
      ),
      duration: const Duration(seconds: 10),
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);

    // Calculate points to award (15% of order total as points)
    final int pointsToAward = (order.totalAmount * 0.15).toInt();

    try {
      final apiService = ApiService();
      final response = await apiService.markAsDelivered(order.id);

      if (response.isSuccess && mounted) {
        // CRITICAL: Ensure main order is marked as delivered for points/earnings
        await apiService.updateOrderStatus(order.id, {'status': 'delivered'});

        // Award points to the delivery partner
        await apiService.awardDeliveryPoints(order.id, pointsToAward);

        setState(() {
          order.updateStatus('delivered');
          _myOrders.remove(order);
          _completedOrders.add(order);
        });

        ScaffoldMessenger.of(context).clearSnackBars();
        _showPointsCelebration(order, pointsToAward);
        _loadOrders(); // Refresh lists

        final deliveryFee = order.totalAmount * 0.15;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Order completed! You earned GHS ${deliveryFee.toStringAsFixed(2)} and $pointsToAward points!',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to complete order: ${response.message}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error completing order: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showOrderDetails(Order order) {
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
                              // Navigation Logic (can be integrated with map)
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
}
