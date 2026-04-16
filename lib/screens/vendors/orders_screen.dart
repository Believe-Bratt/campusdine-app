import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/order_provider.dart';
import '../../models/order.dart';
import '../../models/vendor.dart';
import 'order_detail_screen.dart';
import 'home_screen.dart';
import 'menu_screen.dart';
import 'profile_screen.dart';

class VendorOrdersScreen extends StatefulWidget {
  final Vendor vendor;

  const VendorOrdersScreen({
    super.key,
    required this.vendor,
  });

  @override
  State<VendorOrdersScreen> createState() => _VendorOrdersScreenState();
}

class _VendorOrdersScreenState extends State<VendorOrdersScreen>
    with TickerProviderStateMixin {
  final int _currentIndex = 2;
  final TextEditingController _searchController = TextEditingController();
  late TabController _tabController;

  // Mock delivery partners data
  final List<Map<String, dynamic>> _deliveryPartners = [
    {
      'id': 'd1',
      'name': 'Kwame Delivery',
      'phone': '0244123456',
      'rating': 4.8,
      'isAvailable': true,
      'currentOrders': 2,
      'avatar': 'assets/delivery/kwame.png',
    },
    {
      'id': 'd2',
      'name': 'Ama Express',
      'phone': '0209876543',
      'rating': 4.9,
      'isAvailable': true,
      'currentOrders': 1,
      'avatar': 'assets/delivery/ama.png',
    },
    {
      'id': 'd3',
      'name': 'Kofi Fast',
      'phone': '0551234567',
      'rating': 4.7,
      'isAvailable': false,
      'currentOrders': 3,
      'avatar': 'assets/delivery/kofi.png',
    },
    {
      'id': 'd4',
      'name': 'Akosua Quick',
      'phone': '0277654321',
      'rating': 4.6,
      'isAvailable': true,
      'currentOrders': 0,
      'avatar': 'assets/delivery/akosua.png',
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<Order> _getFilteredOrders(List<Order> orders) {
    List<Order> filtered = List.from(orders);

    // Filter by tab
    switch (_tabController.index) {
      case 0: // All
        break;
      case 1: // Pending
        filtered = filtered
            .where((order) => order.status.toLowerCase() == 'pending')
            .toList();
        break;
      case 2: // Preparing
        filtered = filtered
            .where((order) => order.status.toLowerCase() == 'preparing')
            .toList();
        break;
      case 3: // Ready
        filtered = filtered
            .where((order) => order.status.toLowerCase() == 'ready')
            .toList();
        break;
      case 4: // Completed
        filtered = filtered
            .where((order) => order.status.toLowerCase() == 'completed')
            .toList();
        break;
    }

    // Filter by search
    if (_searchController.text.isNotEmpty) {
      filtered = filtered.where((order) {
        final searchTerm = _searchController.text.toLowerCase();
        return order.customerName.toLowerCase().contains(searchTerm) ||
            order.id.toLowerCase().contains(searchTerm) ||
            order.phoneNumber.contains(searchTerm);
      }).toList();
    }

    return filtered;
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'preparing':
        return Colors.orange;
      case 'pending':
        return Colors.blue;
      case 'ready':
        return Colors.purple;
      case 'out_for_delivery':
        return Colors.indigo;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Icons.check_circle;
      case 'preparing':
        return Icons.restaurant;
      case 'pending':
        return Icons.schedule;
      case 'ready':
        return Icons.delivery_dining;
      case 'out_for_delivery':
        return Icons.local_shipping;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.help;
    }
  }

  String _getShortId(String id) {
    if (id.length <= 4) return id;
    return id.substring(id.length - 4);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<OrderProvider>(
      builder: (context, orderProvider, child) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = constraints.maxWidth;
            final isSmallScreen = screenWidth < 400;

            return Scaffold(
              backgroundColor: Colors.grey[50],
              appBar: AppBar(
                title: Text(
                  '📋 Orders Management',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: isSmallScreen ? 18 : 20,
                    color: Colors.white,
                  ),
                ),
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                elevation: 0,
                automaticallyImplyLeading: false,
                centerTitle: true,
                flexibleSpace: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.orange, Colors.orange.withOpacity(0.8)],
                    ),
                  ),
                ),
                actions: [
                  IconButton(
                    icon: Icon(Icons.refresh, size: isSmallScreen ? 20 : 24),
                    onPressed: () => orderProvider.loadVendorOrders(widget.vendor.id),
                    tooltip: 'Refresh orders',
                  ),
                ],
                bottom: PreferredSize(
                  preferredSize: Size.fromHeight(isSmallScreen ? 80 : 100),
                  child: Column(
                    children: [
                      _buildSearchBar(isSmallScreen),
                      _buildTabBar(isSmallScreen, orderProvider),
                    ],
                  ),
                ),
              ),
              body: Column(
                children: [
                  _buildStatsRow(isSmallScreen, orderProvider),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildOrdersList(isSmallScreen, orderProvider), // All
                        _buildOrdersList(isSmallScreen, orderProvider), // Pending
                        _buildOrdersList(isSmallScreen, orderProvider), // Preparing
                        _buildOrdersList(isSmallScreen, orderProvider), // Ready
                        _buildOrdersList(isSmallScreen, orderProvider), // Completed
                      ],
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: _buildBottomNavBar(),
            );
          },
        );
      },
    );
  }

  Widget _buildSearchBar(bool isSmallScreen) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 12 : 16,
        vertical: isSmallScreen ? 6 : 8,
      ),
      child: Container(
        height: isSmallScreen ? 40 : 50,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: TextField(
          controller: _searchController,
          style: TextStyle(
            color: Colors.white,
            fontSize: isSmallScreen ? 13 : 16,
          ),
          decoration: InputDecoration(
            hintText: 'Search orders, customers...',
            hintStyle: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: isSmallScreen ? 13 : 16,
            ),
            prefixIcon: Icon(
              Icons.search,
              color: Colors.white.withOpacity(0.7),
              size: isSmallScreen ? 18 : 24,
            ),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(
              vertical: isSmallScreen ? 8 : 12,
              horizontal: isSmallScreen ? 12 : 16,
            ),
          ),
          onChanged: (value) => setState(() {}),
        ),
      ),
    );
  }

  Widget _buildTabBar(bool isSmallScreen, OrderProvider orderProvider) {
    return Container(
      height: isSmallScreen ? 40 : 50,
      color: Colors.white.withOpacity(0.1),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        indicatorColor: Colors.white,
        indicatorWeight: 3,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withOpacity(0.7),
        labelStyle: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: isSmallScreen ? 11 : 13,
        ),
        onTap: (index) => setState(() {}),
        tabs: [
          Tab(text: 'All (${orderProvider.orders.length})'),
          Tab(text: 'Pending (${orderProvider.pendingOrdersCount})'),
          Tab(text: 'Preparing (${orderProvider.preparingOrdersCount})'),
          Tab(text: 'Ready (${orderProvider.readyOrdersCount})'),
          Tab(text: 'Completed (${orderProvider.completedOrdersCount})'),
        ],
      ),
    );
  }

  Widget _buildStatsRow(bool isSmallScreen, OrderProvider orderProvider) {
    return Container(
      margin: EdgeInsets.all(isSmallScreen ? 12 : 16),
      padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildStatItem('Total', orderProvider.orders.length.toString(), Icons.receipt_long, Colors.blue, isSmallScreen),
          _buildStatItem('Pending', orderProvider.pendingOrdersCount.toString(), Icons.schedule, Colors.orange, isSmallScreen),
          _buildStatItem('Preparing', orderProvider.preparingOrdersCount.toString(), Icons.restaurant, Colors.purple, isSmallScreen),
          _buildStatItem('Revenue', 'GHS ${orderProvider.totalRevenue.toStringAsFixed(0)}', Icons.attach_money, Colors.green, isSmallScreen),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color, bool isSmallScreen) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: isSmallScreen ? 18 : 24),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: isSmallScreen ? 12 : 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: isSmallScreen ? 9 : 12,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersList(bool isSmallScreen, OrderProvider orderProvider) {
    final filteredOrders = _getFilteredOrders(orderProvider.orders);

    if (filteredOrders.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
      itemCount: filteredOrders.length,
      itemBuilder: (context, index) {
        final order = filteredOrders[index];
        return _buildOrderCard(order, isSmallScreen, orderProvider);
      },
    );
  }

  Widget _buildOrderCard(Order order, bool isSmallScreen, OrderProvider orderProvider) {
    final statusColor = _getStatusColor(order.status);
    
    return Container(
      margin: EdgeInsets.only(bottom: isSmallScreen ? 8 : 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _navigateToOrderDetail(order),
          child: Padding(
            padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: isSmallScreen ? 50 : 60,
                      height: isSmallScreen ? 50 : 60,
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(_getStatusIcon(order.status), color: statusColor, size: isSmallScreen ? 20 : 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Order #${_getShortId(order.id)}',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: isSmallScreen ? 14 : 16),
                          ),
                          Text(order.customerName, style: TextStyle(color: Colors.grey[600], fontSize: isSmallScreen ? 11 : 13)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('GHS ${order.totalAmount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            order.status.toUpperCase(),
                            style: TextStyle(color: statusColor, fontSize: isSmallScreen ? 9 : 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 16, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Text(_formatOrderTime(order.orderTime), style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                    const Spacer(),
                    if (order.status.toLowerCase() == 'pending')
                      _buildActionButton('Accept', Colors.green, Icons.check, () async {
                        try {
                          await orderProvider.acceptOrder(order.id);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Order accepted successfully'), backgroundColor: Colors.green),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Failed to accept order: $e'), backgroundColor: Colors.red),
                            );
                          }
                        }
                      }),
                    if (order.status.toLowerCase() == 'preparing')
                      _buildActionButton('Ready', Colors.blue, Icons.restaurant, () async {
                        try {
                          await orderProvider.markOrderReady(order.id);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Order marked as ready'), backgroundColor: Colors.blue),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Failed to update status: $e'), backgroundColor: Colors.red),
                            );
                          }
                        }
                      }),
                    if (order.status.toLowerCase() == 'ready' && order.deliveryMethod != 'Pickup')
                      _buildActionButton('Assign', Colors.purple, Icons.delivery_dining, () => _showDeliveryPartnerDialog(order, orderProvider)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(String label, Color color, IconData icon, VoidCallback onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 14),
      label: Text(label, style: const TextStyle(fontSize: 11)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
        minimumSize: const Size(0, 30),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text('No orders found', style: TextStyle(color: Colors.grey[600], fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildBottomNavBar() {
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      onTap: (index) {
        if (index == 0) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => VendorHomeScreen(vendor: widget.vendor)));
        } else if (index == 1) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => VendorMenuScreen(vendor: widget.vendor)));
        } else if (index == 3) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => VendorProfileScreen(vendor: widget.vendor)));
        }
      },
      type: BottomNavigationBarType.fixed,
      selectedItemColor: Colors.orange,
      unselectedItemColor: Colors.grey,
      showSelectedLabels: true,
      showUnselectedLabels: true,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.restaurant_menu_outlined), activeIcon: Icon(Icons.restaurant_menu), label: 'Menu'),
        BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), activeIcon: Icon(Icons.receipt_long), label: 'Orders'),
        BottomNavigationBarItem(icon: Icon(Icons.person_outlined), activeIcon: Icon(Icons.person), label: 'Profile'),
      ],
    );
  }

  String _formatOrderTime(DateTime orderTime) {
    final now = DateTime.now();
    final difference = now.difference(orderTime);
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }

  void _navigateToOrderDetail(Order order) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => VendorOrderDetailScreen(order: order, vendor: widget.vendor)));
  }

  void _showDeliveryPartnerDialog(Order order, OrderProvider orderProvider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(margin: const EdgeInsets.only(top: 12, bottom: 8), width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
            const Padding(padding: EdgeInsets.all(20), child: Text('Assign Delivery Partner', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _deliveryPartners.length,
                itemBuilder: (context, index) {
                  final partner = _deliveryPartners[index];
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text(partner['name']),
                    subtitle: Text('${partner['rating']} ★ • ${partner['currentOrders']} orders'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.pop(context);
                      orderProvider.markOrderOutForDelivery(order.id);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Order assigned to ${partner['name']}'), backgroundColor: Colors.green));
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
