import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import '../../models/order.dart';
import '../../models/review.dart';
import '../../models/vendor.dart';
import '../../models/delivery_partner.dart';
import '../../services/api_service.dart';
import '../../models/auth_provider.dart';
import '../../models/navigation_provider.dart';
import '../../models/order_provider.dart';

class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key});

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  List<Review> _userReviews = [];
  bool _isLoadingReviews = true;
  final Map<String, Vendor> _vendorCache = {};
  final List<DeliveryPartner> _availablePartners = [];
  final ApiService _apiService = ApiService();
  late MapController _mapController;
  Timer? _refreshTimer;
  LatLng? _deliveryLocation;
  LatLng? _vendorLocation;
  LatLng _customerLocation = LatLng(
    5.17663,
    -0.29387,
  ); // Heritage Christian University, Amasaman

  // For route polyline
  List<LatLng> _routePoints = [];
  bool _isLoadingRoute = false;

  // Delivery partner info
  String? _driverName;
  String? _driverPhone;

  // Heritage Christian University, Amasaman Stadium Road coordinates
  final LatLng _center = LatLng(5.17663, -0.29387);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _mapController = MapController();
    _loadData();
    _startRefreshTimer();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _mapController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _startRefreshTimer() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadData(forceRefresh: true);
      }
    });
  }

  Future<void> _fetchDeliveryLocation(String orderId) async {
    try {
      final response = await _apiService.getDeliveryLocation(orderId);
      if (response.isSuccess && response.data != null) {
        final lat = response.data!['latitude'] as double?;
        final lng = response.data!['longitude'] as double?;
        final driverName = response.data!['driver_name'] as String?;
        final driverPhone = response.data!['driver_phone'] as String?;

        if (lat != null && lng != null) {
          setState(() {
            _deliveryLocation = LatLng(lat, lng);
            _driverName = driverName;
            _driverPhone = driverPhone;
          });

          // Generate route points for visualization
          _generateRoutePoints();

          // Fit map to show all markers
          _fitMapToBounds();
        }
      }
    } catch (e) {
      debugPrint('Error fetching delivery location: $e');
    }
  }

  void _generateRoutePoints() {
    if (_vendorLocation != null && _deliveryLocation != null) {
      // Generate simple straight-line route (in production, use routing API)
      setState(() {
        _routePoints = [_vendorLocation!, _deliveryLocation!];
      });
    }
  }

  void _fitMapToBounds() {
    try {
      final points = <LatLng>[];

      if (_vendorLocation != null) points.add(_vendorLocation!);
      if (_deliveryLocation != null) points.add(_deliveryLocation!);
      points.add(_customerLocation);

      if (points.length > 1) {
        final bounds = LatLngBounds.fromPoints(points);
        // Use the compatible method for flutter_map
        _mapController.move(bounds.center, 14.0);
      }
    } catch (e) {
      debugPrint('Error fitting map bounds: $e');
    }
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    setState(() => _isLoadingReviews = true);
    try {
      final orderProvider = Provider.of<OrderProvider>(context, listen: false);

      // Only hit the API if we have no orders yet OR a refresh is forced
      // This prevents wiping a just-placed order that hasn't propagated on the server yet
      if (forceRefresh || orderProvider.orders.isEmpty) {
        await orderProvider.loadOrders();
      }

      // If there's an active order out for delivery, fetch its location
      final activeOrders = orderProvider.getActiveOrders();
      if (activeOrders.isNotEmpty &&
          activeOrders.any((o) => o.status == 'out_for_delivery')) {
        final outForDeliveryOrder = activeOrders.firstWhere(
          (o) => o.status == 'out_for_delivery',
        );
        await _fetchDeliveryLocation(outForDeliveryOrder.id);
      }

      final reviewsResponse = await _apiService.getMyReviews();
      if (reviewsResponse.isSuccess && reviewsResponse.data != null) {
        _userReviews = reviewsResponse.data!
            .map((json) => Review.fromJson(json))
            .toList();
      }

      // Preload vendors for active orders to get their coordinates
      for (final order in orderProvider.getActiveOrders()) {
        await _getVendor(order.vendorId);
      }
    } catch (e) {
      debugPrint('Error loading data: $e');
    } finally {
      if (mounted) setState(() => _isLoadingReviews = false);
    }
  }

  List<Order> _getActiveOrders(List<Order> orders) => orders
      .where((o) => o.status != 'completed' && o.status != 'cancelled')
      .toList();

  List<Order> _getPastOrders(List<Order> orders) => orders
      .where((o) => o.status == 'completed' || o.status == 'cancelled')
      .toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Orders',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'Refresh orders',
            onPressed: () => _loadData(forceRefresh: true),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
          tabs: const [
            Tab(text: 'Active', icon: Icon(Icons.delivery_dining)),
            Tab(text: 'History', icon: Icon(Icons.history)),
          ],
        ),
      ),
      body: Consumer<OrderProvider>(
        builder: (context, orderProvider, child) {
          if (orderProvider.isLoading || _isLoadingReviews) {
            return const Center(child: CircularProgressIndicator());
          }

          final activeOrders = orderProvider.getActiveOrders();
          final pastOrders = orderProvider.getCompletedOrders();

          return TabBarView(
            controller: _tabController,
            children: [
              _buildActiveOrdersTab(activeOrders),
              _buildHistoryTab(pastOrders),
            ],
          );
        },
      ),
    );
  }

  Widget _buildActiveOrdersTab(List<Order> activeOrders) {
    if (activeOrders.isEmpty) {
      return _buildEmptyState(
        icon: Icons.fastfood,
        title: 'No Active Orders',
        message: 'Hungry? Place an order to track it here!',
        buttonText: 'Find Food',
        onButtonPressed: () {
          Provider.of<NavigationProvider>(context, listen: false).goToHome();
        },
      );
    }

    // If multiple active orders, maybe show a list or just the first one.
    // For simplicity, let's show the first active order content with a Map.
    final order = activeOrders.first;

    return Stack(
      children: [
        // Map View
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(center: _center, zoom: 15.0),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.easyeat.app',
            ),
            MarkerLayer(
              markers: [
                // Vendor Marker
                Marker(
                  point: LatLng(
                    _vendorCache[order.vendorId]?.latitude ?? 5.17663,
                    _vendorCache[order.vendorId]?.longitude ?? -0.29387,
                  ),
                  width: 50,
                  height: 50,
                  builder: (ctx) => Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(blurRadius: 10, color: Colors.black26),
                      ],
                    ),
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      Icons.store,
                      color: Theme.of(context).primaryColor,
                      size: 30,
                    ),
                  ),
                ),
                // Driver Marker (Live Tracking)
                if (order.status == 'out_for_delivery' &&
                    _deliveryLocation != null)
                  Marker(
                    point: _deliveryLocation!,
                    width: 50,
                    height: 50,
                    builder: (ctx) => Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(blurRadius: 10, color: Colors.black26),
                        ],
                      ),
                      padding: const EdgeInsets.all(8),
                      child: const Icon(
                        Icons.motorcycle,
                        color: Colors.blue,
                        size: 30,
                      ),
                    ),
                  ),
                // Customer Marker
                Marker(
                  point:
                      _customerLocation, // Heritage Christian University, Amasaman
                  width: 50,
                  height: 50,
                  builder: (ctx) => Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(blurRadius: 10, color: Colors.black26),
                      ],
                    ),
                    padding: const EdgeInsets.all(8),
                    child: const Icon(
                      Icons.person_pin_circle,
                      color: Colors.red,
                      size: 30,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),

        // Bottom Sheet for Order Details
        DraggableScrollableSheet(
          initialChildSize: 0.45,
          minChildSize: 0.2,
          maxChildSize: 0.8,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                controller: scrollController,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Handle
                      Center(
                        child: Container(
                          width: 40,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // ETA & Status
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Estimated Arrival',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _calculateETA(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 24,
                                ),
                              ),
                            ],
                          ),
                          _buildStatusChip(order.status),
                        ],
                      ),

                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 24),

                      // Timeline
                      const Text(
                        'Order Status',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildTimeline(order),

                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 24),

                      // Order Summary
                      const Text(
                        'Order Summary',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...order.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${item.quantity}x',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.meal.name,
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                              Text(
                                'GHS ${item.totalPrice.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Delivery Method',
                            style: TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                          Text(
                            order.deliveryMethod,
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Payment Method',
                            style: TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                          Text(
                            order.paymentMethod,
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          Text(
                            'GHS ${order.totalAmount.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildHistoryTab(List<Order> pastOrders) {
    if (pastOrders.isEmpty) {
      return _buildEmptyState(
        icon: Icons.history,
        title: 'No Past Orders',
        message: 'Your order history is empty',
        buttonText: 'Start Ordering',
        onButtonPressed: () {
          Provider.of<NavigationProvider>(context, listen: false).goToHome();
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: pastOrders.length,
      itemBuilder: (context, index) {
        final order = pastOrders[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey[200]!),
          ),
          margin: const EdgeInsets.only(bottom: 16),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.receipt, color: Theme.of(context).primaryColor),
            ),
            title: Text(
              'Order #${order.id}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            trailing: (order.status == 'completed' || order.status == 'delivered')
                ? IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.rate_review,
                        color: Colors.orange,
                        size: 20,
                      ),
                    ),
                    onPressed: () => _showReviewDialog(order),
                    tooltip: 'Review Order',
                  )
                : null,
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  '${order.items.length} items • GHS ${order.totalAmount.toStringAsFixed(2)}',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(height: 4),
                Text(
                  '${order.orderTime.day}/${order.orderTime.month}/${order.orderTime.year}',
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
              ],
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  children: [
                    const Divider(),
                    ...order.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Text(
                              '${item.quantity}x ',
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Expanded(child: Text(item.meal.name)),
                            Text('GHS ${item.totalPrice.toStringAsFixed(2)}'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (order.status == 'completed' || order.status == 'delivered')
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                // Feature coming soon
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Reorder coming soon!'),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.refresh),
                              label: const Text('Reorder'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _showReviewDialog(order),
                              icon: const Icon(Icons.rate_review, size: 18),
                              label: const Text('Review'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).primaryColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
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
        ).animate().fadeIn(delay: (index * 50).ms).slideY(begin: 0.1, end: 0);
      },
    );
  }

  Widget _buildTimeline(Order order) {
    final statuses = order.deliveryMethod == 'Pickup'
        ? ['pending', 'preparing', 'ready', 'completed']
        : ['pending', 'preparing', 'ready', 'out_for_delivery', 'completed'];
    final currentStep = statuses.indexOf(order.status);

    return Column(
      children: List.generate(statuses.length - 1, (index) {
        // Exclude completed from simplified view if active
        if (index > 3) {
          return const SizedBox.shrink(); // Don't show 'completed' step if we only want active steps, but actually we want all.
        }

        final status = statuses[index];
        final isCompleted = index <= currentStep;
        final isCurrent = index == currentStep;
        final isLast =
            index ==
            3; // 'out_for_delivery' is the last active step usually shown before completion

        return IntrinsicHeight(
          child: Row(
            children: [
              Column(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isCompleted
                          ? Theme.of(context).primaryColor
                          : Colors.grey[200],
                      border: Border.all(
                        color: isCurrent
                            ? Theme.of(context).primaryColor
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      _getStatusIcon(status),
                      size: 16,
                      color: isCompleted ? Colors.white : Colors.grey[400],
                    ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: index < currentStep
                            ? Theme.of(context).primaryColor
                            : Colors.grey[200],
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getStatusLabel(status),
                        style: TextStyle(
                          fontWeight: isCompleted
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: isCompleted
                              ? Colors.black87
                              : Colors.grey[500],
                          fontSize: 16,
                        ),
                      ),
                      if (isCurrent)
                        Text(
                          'Working on it...',
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontSize: 12,
                          ),
                        ).animate().fadeIn(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'pending':
        return Icons.receipt_long;
      case 'preparing':
        return Icons.kitchen;
      case 'ready':
        return Icons.check_circle;
      case 'out_for_delivery':
        return Icons.delivery_dining;
      case 'completed':
        return Icons.home;
      default:
        return Icons.circle;
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Order Placed';
      case 'preparing':
        return 'Preparing Food';
      case 'ready':
        return 'Ready for Pickup';
      case 'out_for_delivery':
        return 'Out for Delivery';
      case 'completed':
        return 'Delivered';
      default:
        return status;
    }
  }

  Widget _buildStatusChip(String status) {
    Color color;
    switch (status) {
      case 'pending':
        color = Colors.grey;
        break;
      case 'preparing':
        color = Colors.orange;
        break;
      case 'ready':
        color = Colors.blue;
        break;
      case 'out_for_delivery':
        color = Colors.purple;
        break;
      case 'completed':
        color = Colors.green;
        break;
      case 'cancelled':
        color = Colors.red;
        break;
      default:
        color = Colors.black;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        status.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
    required String buttonText,
    required VoidCallback onButtonPressed,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 48, color: Colors.grey[400]),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: onButtonPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: Text(buttonText),
          ),
        ],
      ),
    );
  }

  void _showRatingDialog(DeliveryPartner? deliveryPartner) {
    if (deliveryPartner == null) return;

    double rating = 0;
    final TextEditingController commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Rate Your Experience'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return IconButton(
                      onPressed: () => setState(() => rating = index + 1.0),
                      icon: Icon(
                        index < rating ? Icons.star : Icons.star_border,
                        color: Colors.orange,
                        size: 32,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: commentController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Share your delivery experience (optional)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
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
                onPressed: rating > 0
                    ? () {
                        _submitReview(
                          targetId: deliveryPartner.id,
                          targetType: 'delivery',
                          rating: rating,
                          comment: commentController.text,
                        );
                        Navigator.pop(context);
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Submit Review'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showReviewDialog(Order order) {
    double vendorRating = 0;
    double deliveryRating = 0;
    final TextEditingController vendorCommentController =
        TextEditingController();
    final TextEditingController deliveryCommentController =
        TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Review Your Order'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Vendor Review Section
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange[200]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.store,
                              color: Colors.orange[700],
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Review Vendor',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.orange[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          order.vendorName,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (index) {
                            return IconButton(
                              onPressed: () =>
                                  setState(() => vendorRating = index + 1.0),
                              icon: Icon(
                                index < vendorRating
                                    ? Icons.star
                                    : Icons.star_border,
                                color: Colors.orange,
                                size: 28,
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: vendorCommentController,
                          maxLines: 2,
                          decoration: InputDecoration(
                            hintText:
                                'Share your experience with the vendor (optional)',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.all(12),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Delivery Partner Review Section (only for delivery orders)
                  if (order.deliveryMethod == 'Delivery' &&
                      order.deliveryPartnerId != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue[200]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.delivery_dining,
                                color: Colors.blue[700],
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Review Delivery Partner',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: Colors.blue[700],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            order.deliveryPartnerName ?? 'Delivery Partner',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(5, (index) {
                              return IconButton(
                                onPressed: () => setState(
                                  () => deliveryRating = index + 1.0,
                                ),
                                icon: Icon(
                                  index < deliveryRating
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: Colors.orange,
                                  size: 28,
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: deliveryCommentController,
                            maxLines: 2,
                            decoration: InputDecoration(
                              hintText:
                                  'Share your delivery experience (optional)',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.all(12),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: (vendorRating > 0 || deliveryRating > 0)
                    ? () {
                        // Submit vendor review if rating provided
                        if (vendorRating > 0) {
                          _submitReview(
                            orderId: order.id,
                            targetId: order.vendorId,
                            targetType: 'vendor',
                            rating: vendorRating,
                            comment: vendorCommentController.text,
                          );
                        }

                        // Submit delivery review if rating provided
                        if (deliveryRating > 0 &&
                            order.deliveryPartnerId != null) {
                          _submitReview(
                            orderId: order.id,
                            targetId: order.deliveryPartnerId!,
                            targetType: 'delivery',
                            rating: deliveryRating,
                            comment: deliveryCommentController.text,
                          );
                        }

                        Navigator.pop(context);

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Thank you for your review!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Submit Reviews'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _submitReview({
    String? orderId,
    required String targetId,
    required String targetType,
    required double rating,
    required String comment,
    List<String>? images,
  }) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.userId ?? 'anonymous';
    final userName = authProvider.userName ?? 'Anonymous User';

    final reviewData = {
      'order_id': orderId,
      'target_id': targetId,
      'target_type': targetType,
      'rating': rating,
      'comment': comment,
      'reviewer_id': userId,
      'reviewer_name': userName,
      if (images != null) 'images': images,
    };

    try {
      final response = await _apiService.submitReview(reviewData);
      
      if (response.isSuccess) {
        // Add to local list for immediate UI update
        final review = Review(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          orderId: orderId,
          reviewerId: userId,
          reviewerName: userName,
          targetId: targetId,
          targetType: targetType,
          rating: rating,
          comment: comment,
          createdAt: DateTime.now(),
          images: images,
        );

        setState(() {
          _userReviews.add(review);
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${targetType == 'vendor' ? 'Vendor' : 'Delivery'} review submitted successfully!',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to submit review: ${response.message}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error submitting review: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting review: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<Vendor> _getVendor(String vendorId) async {
    // Check cache first
    if (_vendorCache.containsKey(vendorId)) {
      return _vendorCache[vendorId]!;
    }

    try {
      final response = await _apiService.getVendorById(vendorId);
      if (response.isSuccess && response.data != null) {
        final vendor = Vendor.fromJson(response.data!);
        _vendorCache[vendorId] = vendor;
        return vendor;
      }
    } catch (e) {}

    // Return placeholder vendor if API fails
    return Vendor(
      id: vendorId,
      name: 'Unknown Vendor',
      description: '',
      image: '',
      distance: 0.0,
      meals: [],
    );
  }

  // Helper method to build custom marker widgets
  Widget _buildMarkerWidget({
    required IconData icon,
    required Color color,
    required String label,
    bool isAnimated = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                blurRadius: isAnimated ? 15 : 10,
                color: isAnimated
                    ? color.withValues(alpha: 0.4)
                    : Colors.black26,
              ),
            ],
          ),
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                blurRadius: 4,
                color: Colors.black.withValues(alpha: 0.1),
              ),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  // Build map control buttons
  Widget _buildMapButton({
    required IconData icon,
    required VoidCallback onPressed,
    required String tooltip,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(blurRadius: 8, color: Colors.black.withValues(alpha: 0.1)),
        ],
      ),
      child: Tooltip(
        message: tooltip,
        child: IconButton(
          icon: Icon(icon, size: 20),
          onPressed: onPressed,
          color: Theme.of(context).primaryColor,
        ),
      ),
    );
  }

  // Build driver info card
  Widget _buildDriverInfoCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.blue[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.person, color: Colors.blue, size: 30),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _driverName ?? 'Your Driver',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.orange, size: 14),
                      const SizedBox(width: 2),
                      Text(
                        '4.9 • On the way',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_driverPhone != null)
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.phone, color: Colors.green, size: 20),
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Calling driver...')),
                  );
                },
              ),
          ],
        ),
      ),
    ).animate().fadeIn().slideY(begin: -0.5, end: 0);
  }

  // Calculate and display ETA based on distance
  String _calculateETA() {
    if (_deliveryLocation == null) return '15-20 Mins';

    // Simple distance calculation (in production, use proper routing API)
    const Distance distance = Distance();
    final km = distance.as(
      LengthUnit.Kilometer,
      _deliveryLocation!,
      _customerLocation,
    );

    // Assume average speed of 30 km/h in Accra
    final minutes = (km / 30 * 60).round();

    if (minutes < 1) return 'Arriving';
    if (minutes <= 5) return '1-5 Mins';
    if (minutes <= 10) return '5-10 Mins';
    if (minutes <= 20) return '10-20 Mins';
    if (minutes <= 30) return '20-30 Mins';
    return '$minutes+ Mins';
  }

  DeliveryPartner? _getAvailableDeliveryPartner() {
    if (_availablePartners.isNotEmpty) {
      return _availablePartners.first;
    }
    return null;
  }
}
