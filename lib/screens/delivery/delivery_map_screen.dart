import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/delivery_partner.dart';
import '../../models/order.dart';
import '../../services/api_service.dart';
import 'delivery_home_screen.dart';
import 'delivery_orders_screen.dart';
import 'delivery_earnings_screen.dart';
import 'delivery_profile_screen.dart';

/// Extended Order class with location and distance info
class OrderWithDistance {
  final Order order;
  final double? distanceKm;
  final int? etaMinutes;

  OrderWithDistance({required this.order, this.distanceKm, this.etaMinutes});
}

class DeliveryMapScreen extends StatefulWidget {
  final DeliveryPartner deliveryPartner;

  const DeliveryMapScreen({super.key, required this.deliveryPartner});

  @override
  State<DeliveryMapScreen> createState() => _DeliveryMapScreenState();
}

class _DeliveryMapScreenState extends State<DeliveryMapScreen>
    with TickerProviderStateMixin {
  final int _currentIndex = 1;
  bool _isNavigating = false;
  bool _isLoading = true;
  bool _locationError = false;
  Order? _activeOrder;
  List<Order> _assignedOrders = [];
  List<Order> _nearbyOrders = [];

  // Order filtering
  String _orderFilter = 'all'; // 'all', 'nearby', 'high_earnings'

  // Map controller and location
  late MapController _mapController;
  LatLng? _currentLocation;
  bool _locationLoaded = false;

  // Real-time location tracking
  StreamSubscription<Position>? _positionStreamSubscription;

  // Markers
  final List<Marker> _markers = [];
  List<LatLng> _routePoints = [];

  // Timer for location updates
  Timer? _locationTimer;
  Timer? _refreshTimer;

  // Session timer
  final Stopwatch _sessionStopwatch = Stopwatch();
  String _sessionTime = '0h 0m';
  int _todayDeliveries = 0;
  int _todayPoints = 0;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _sessionStopwatch.start();
    _loadActiveOrder();
    _getCurrentLocation();
    _startRealTimeLocationTracking();
    _startSessionTimer();
    _startRefreshTimer();
  }

  // Start real-time location tracking using position stream
  void _startRealTimeLocationTracking() {
    try {
      const locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // Update every 10 meters
      );

      _positionStreamSubscription =
          Geolocator.getPositionStream(
            locationSettings: locationSettings,
          ).listen(
            (Position position) {
              if (mounted) {
                setState(() {
                  _currentLocation = LatLng(
                    position.latitude,
                    position.longitude,
                  );
                  _locationLoaded = true;
                  _locationError = false;
                });
                _updateMarkers();
                _updateRoute();
              }
            },
            onError: (error) {
              if (mounted) {
                setState(() {
                  _locationError = true;
                });
                debugPrint('Location stream error: $error');
              }
            },
          );
    } catch (e) {
      debugPrint('Error starting location stream: $e');
      setState(() {
        _locationError = true;
      });
    }
  }

  void _startRefreshTimer() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadActiveOrder();
      }
    });
  }

  Future<void> _getCurrentLocation() async {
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

      if (mounted) {
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
          _locationLoaded = true;
        });
        _updateMarkers();
      }
    } catch (e) {
      debugPrint('Error getting location: $e');
    }
  }

  // Calculate distance between two points in kilometers
  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const Distance distance = Distance();
    return distance.as(
      LengthUnit.Kilometer,
      LatLng(lat1, lon1),
      LatLng(lat2, lon2),
    );
  }

  // Estimate ETA in minutes based on distance (assuming average speed of 30 km/h in city)
  int _estimateETA(double distanceKm) {
    return (distanceKm * 2).round(); // 2 minutes per km average
  }

  void _startSessionTimer() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(minutes: 1));
      if (!mounted) return false;
      final elapsed = _sessionStopwatch.elapsed;
      setState(() {
        _sessionTime = '${elapsed.inHours}h ${elapsed.inMinutes % 60}m';
      });
      return mounted;
    });
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    _refreshTimer?.cancel();
    _positionStreamSubscription?.cancel();
    _sessionStopwatch.stop();
    super.dispose();
  }

  void _updateMarkers() {
    if (_currentLocation == null) return;

    final markers = <Marker>[];

    // Current location marker
    markers.add(
      Marker(
        width: 50,
        height: 50,
        point: _currentLocation!,
        builder: (context) => _buildCurrentLocationMarker(),
      ),
    );

    // Active delivery destination marker
    if (_activeOrder != null &&
        _activeOrder!.latitude != null &&
        _activeOrder!.longitude != null) {
      markers.add(
        Marker(
          width: 40,
          height: 40,
          point: LatLng(_activeOrder!.latitude!, _activeOrder!.longitude!),
          builder: (context) => _buildDestinationMarker(),
        ),
      );
    }

    // Nearby order markers
    for (var order in _nearbyOrders) {
      if (order.latitude != null && order.longitude != null) {
        markers.add(
          Marker(
            width: 40,
            height: 40,
            point: LatLng(order.latitude!, order.longitude!),
            builder: (context) => _buildOrderMarker(order, false),
          ),
        );
      }
    }

    // Assigned order markers
    for (var order in _assignedOrders) {
      if (order.latitude != null && order.longitude != null) {
        markers.add(
          Marker(
            width: 40,
            height: 40,
            point: LatLng(order.latitude!, order.longitude!),
            builder: (context) => _buildOrderMarker(order, true),
          ),
        );
      }
    }

    setState(() {
      _markers.clear();
      _markers.addAll(markers);
    });
  }

  Widget _buildCurrentLocationMarker() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Pulsing animation ring
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
        ).animate(onPlay: (controller) => controller.repeat()).scale(
          begin: const Offset(0.8, 0.8),
          end: const Offset(1.2, 1.2),
          duration: 1500.ms,
        ).fade(begin: 0.5, end: 0),
        // Inner circle
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: Colors.blue,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withValues(alpha: 0.4),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
        ),
        // Direction indicator
        const Icon(
          Icons.navigation,
          color: Colors.white,
          size: 12,
        ),
      ],
    );
  }

  Widget _buildDestinationMarker() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.red,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Icon(Icons.flag, color: Colors.white, size: 18),
        ),
        Container(
          width: 3,
          height: 12,
          color: Colors.red,
        ),
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: Colors.red,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderMarker(Order order, bool isAssigned) {
    final color = isAssigned ? Colors.purple : Colors.orange;
    final points = (order.totalAmount * 0.15).toInt();
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Points badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            '$points pts',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Container(
          width: 2,
          height: 6,
          color: color,
        ),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            isAssigned ? Icons.assignment_turned_in : Icons.restaurant,
            color: color,
            size: 14,
          ),
        ),
      ],
    );
  }

  Future<void> _loadActiveOrder() async {
    setState(() => _isLoading = true);
    try {
      final apiService = ApiService();
      // Fetch all deliveries for this partner
      final response = await apiService.getMyDeliveries();

      if (mounted && response.isSuccess && response.data != null) {
        final allOrders = (response.data as List)
            .map((o) => Order.fromJson(o))
            .toList();

        // Filter orders by status
        final activeOrders = allOrders
            .where(
              (o) =>
                  o.status.toLowerCase() == 'out_for_delivery' ||
                  o.status.toLowerCase() == 'picked_up',
            )
            .toList();

        final assignedOrders = allOrders
            .where(
              (o) =>
                  o.status.toLowerCase() == 'pending' ||
                  o.status.toLowerCase() == 'assigned' ||
                  o.status.toLowerCase() == 'confirmed',
            )
            .toList();

        final availableOrders = allOrders
            .where(
              (o) =>
                  o.status.toLowerCase() == 'ready' &&
                  o.deliveryMethod == 'Delivery',
            )
            .toList();

        setState(() {
          _activeOrder = activeOrders.isNotEmpty ? activeOrders.first : null;
          _assignedOrders = assignedOrders;
          _nearbyOrders = availableOrders;
          _todayDeliveries = widget.deliveryPartner.totalDeliveries;
          _todayPoints = _todayDeliveries * 15;
          _isLoading = false;
        });

        // Update route if there's an active order
        if (_activeOrder != null && _currentLocation != null) {
          _updateRoute();
        }

        _updateMarkers();
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _updateRoute() {
    if (_activeOrder == null || _currentLocation == null) return;
    if (_activeOrder!.latitude == null || _activeOrder!.longitude == null) {
      return;
    }

    setState(() {
      _routePoints = [
        _currentLocation!,
        LatLng(_activeOrder!.latitude!, _activeOrder!.longitude!),
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          _buildMapView(),
          _buildTopStatusBar(),
          _buildFloatingButtons(),
          _buildBottomSheet(),
          if (_isLoading)
            Container(
              color: Colors.black.withValues(alpha: 0.2),
              child: const Center(
                child: CircularProgressIndicator(color: Colors.blue),
              ),
            ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  // ─────────────────────────── REAL MAP ───────────────────────────

  Widget _buildMapView() {
    // Default location (Accra, Ghana)
    final defaultLocation = _currentLocation ?? LatLng(5.6037, -0.1870);

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        center: defaultLocation,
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
        // Route polyline with better visualization
        if (_routePoints.isNotEmpty)
          PolylineLayer(
            polylines: [
              // Main route line
              Polyline(
                points: _routePoints,
                strokeWidth: 5.0,
                color: Colors.blue.withValues(alpha: 0.9),
                borderStrokeWidth: 2.0,
                borderColor: Colors.white.withValues(alpha: 0.5),
              ),
              // Direction arrow indicators (simulated with dotted pattern)
              if (_routePoints.length >= 2)
                Polyline(
                  points: _routePoints,
                  strokeWidth: 2.0,
                  color: Colors.white.withValues(alpha: 0.6),
                  isDotted: true,
                ),
            ],
          ),
        // Markers layer
        MarkerLayer(markers: _markers),
      ],
    );
  }

  // ─────────────────────────── TOP STATUS BAR ───────────────────────────

  Widget _buildTopStatusBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Row(
          children: [
            // Online/offline pill with location status
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Location status indicator
                  if (_locationError)
                    const Tooltip(
                      message: 'Location error - tap to retry',
                      child: Icon(Icons.location_off, size: 14, color: Colors.red),
                    )
                  else if (_locationLoaded)
                    const Tooltip(
                      message: 'Location active',
                      child: Icon(Icons.location_on, size: 14, color: Colors.green),
                    )
                  else
                    const Tooltip(
                      message: 'Getting location...',
                      child: SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: widget.deliveryPartner.isOnline
                          ? Colors.green
                          : Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.deliveryPartner.isOnline ? 'Online' : 'Offline',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Stats pill
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatChip(
                      Icons.access_time,
                      _sessionTime,
                      Colors.blue,
                    ),
                    Container(width: 1, height: 18, color: Colors.grey[200]),
                    _buildStatChip(
                      Icons.local_shipping_outlined,
                      '$_todayDeliveries',
                      Colors.orange,
                    ),
                    Container(width: 1, height: 18, color: Colors.grey[200]),
                    _buildStatChip(
                      Icons.stars_rounded,
                      '$_todayPoints pts',
                      Colors.amber.shade700,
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

  Widget _buildStatChip(IconData icon, String value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.grey[800],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────── FLOATING BUTTONS ───────────────────────────

  Widget _buildFloatingButtons() {
    return Positioned(
      right: 16,
      bottom: 300,
      child: Column(
        children: [
          _buildFAB(
            heroTag: 'location',
            icon: Icons.my_location,
            color: Colors.blue,
            onPressed: _centerOnLocation,
          ),
          const SizedBox(height: 8),
          _buildFAB(
            heroTag: 'refresh',
            icon: Icons.refresh_rounded,
            color: Colors.orange,
            onPressed: _refreshOrders,
          ),
          if (_activeOrder != null) ...[
            const SizedBox(height: 8),
            _buildFAB(
              heroTag: 'delivered',
              icon: Icons.check_circle_outline,
              color: Colors.green,
              onPressed: _markAsDelivered,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFAB({
    required String heroTag,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: 4,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onPressed,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }

  // ─────────────────────────── BOTTOM SHEET ───────────────────────────

  Widget _buildBottomSheet() {
    return DraggableScrollableSheet(
      initialChildSize: _activeOrder != null ? 0.38 : 0.28,
      minChildSize: 0.18,
      maxChildSize: 0.85,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 16,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Drag handle
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 4),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    if (_activeOrder != null) ...[
                      _buildActiveDeliveryCard(),
                      const SizedBox(height: 16),
                    ],
                    _buildNearbyOrdersSection(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActiveDeliveryCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade700, Colors.blue.shade500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.local_shipping,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Active Delivery',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '#${_activeOrder!.id.length > 5 ? _activeOrder!.id.substring(_activeOrder!.id.length - 5) : _activeOrder!.id}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Customer & address
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _activeOrder!.customerName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            color: Colors.white70,
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _activeOrder!.address,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${(_activeOrder!.totalAmount * 0.15).toStringAsFixed(0)} pts',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Points',
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Items preview
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.fastfood, color: Colors.white70, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _activeOrder!.items.isNotEmpty
                        ? _activeOrder!.items
                              .map((i) => i.meal.name)
                              .take(3)
                              .join(', ')
                        : 'Order items',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${_activeOrder!.items.length} item${_activeOrder!.items.length != 1 ? 's' : ''}',
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
          ),
          // Action buttons
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _buildActionButton(
                  icon: Icons.phone_rounded,
                  label: 'Call',
                  color: Colors.blue,
                  onTap: _callCustomer,
                ),
                const SizedBox(width: 8),
                _buildActionButton(
                  icon: _isNavigating
                      ? Icons.stop_rounded
                      : Icons.navigation_rounded,
                  label: _isNavigating ? 'Stop' : 'Navigate',
                  color: Colors.green,
                  onTap: _startNavigation,
                ),
                const SizedBox(width: 8),
                _buildActionButton(
                  icon: _activeOrder!.status.toLowerCase() == 'ready'
                      ? Icons.shopping_bag_rounded
                      : Icons.check_circle_rounded,
                  label: _activeOrder!.status.toLowerCase() == 'ready'
                      ? 'Pickup'
                      : 'Delivered',
                  color: _activeOrder!.status.toLowerCase() == 'ready'
                      ? Colors.orange
                      : Colors.green,
                  onTap: _activeOrder!.status.toLowerCase() == 'ready'
                      ? _pickupDelivery
                      : _markAsDelivered,
                  flex: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    int flex = 1,
  }) {
    return Expanded(
      flex: flex,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNearbyOrdersSection() {
    // Apply filter to nearby orders
    List<Order> filteredOrders = _nearbyOrders;
    if (_orderFilter == 'nearby' && _currentLocation != null) {
      // Sort by distance
      filteredOrders = List.from(_nearbyOrders)
        ..sort((a, b) {
          if (a.latitude == null || b.latitude == null) return 0;
          final distA = _calculateDistance(
            _currentLocation!.latitude,
            _currentLocation!.longitude,
            a.latitude!,
            a.longitude!,
          );
          final distB = _calculateDistance(
            _currentLocation!.latitude,
            _currentLocation!.longitude,
            b.latitude!,
            b.longitude!,
          );
          return distA.compareTo(distB);
        });
    } else if (_orderFilter == 'high_earnings') {
      // Sort by earnings (points)
      filteredOrders = List.from(_nearbyOrders)
        ..sort((a, b) {
          final pointsA = (a.totalAmount * 0.15).toInt();
          final pointsB = (b.totalAmount * 0.15).toInt();
          return pointsB.compareTo(pointsA);
        });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Filter buttons
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.near_me_rounded,
                color: Colors.orange,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Available Orders',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            if (filteredOrders.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${filteredOrders.length} orders',
                  style: TextStyle(
                    color: Colors.orange.shade800,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        // Filter options
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip('All', 'all'),
              const SizedBox(width: 8),
              _buildFilterChip('Nearest', 'nearby'),
              const SizedBox(width: 8),
              _buildFilterChip('Highest Earnings', 'high_earnings'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (filteredOrders.isEmpty)
          _buildEmptyNearbyCard()
        else
          ...filteredOrders.map((order) => _buildNearbyOrderCard(order)),
      ],
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _orderFilter == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _orderFilter = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue : Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.grey[300]!,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey[700],
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyNearbyCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, size: 40, color: Colors.grey[400]),
          const SizedBox(height: 8),
          Text(
            'No orders nearby right now',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Pull down to refresh',
            style: TextStyle(color: Colors.grey[400], fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildNearbyOrderCard(Order order) {
    final fee = (order.totalAmount * 0.15).toStringAsFixed(0);

    // Calculate actual distance if we have location
    String distanceText = '~-- km';
    String etaText = '-- min';
    if (_currentLocation != null &&
        order.latitude != null &&
        order.longitude != null) {
      final distance = _calculateDistance(
        _currentLocation!.latitude,
        _currentLocation!.longitude,
        order.latitude!,
        order.longitude!,
      );
      final eta = _estimateETA(distance);
      distanceText = distance < 1.0
          ? '~${(distance * 1000).round()}m'
          : '~${distance.toStringAsFixed(1)} km';
      etaText = '$eta min';
    }

    return GestureDetector(
      onTap: () => _showOrderDetailsSheet(order),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[100]!),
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
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.restaurant_rounded,
                color: Colors.orange,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.vendorName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 13,
                        color: Colors.grey[500],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        order.customerName,
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 13,
                        color: Colors.grey[500],
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          order.address,
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$fee pts',
                    style: TextStyle(
                      color: Colors.green.shade700,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.straighten,
                        size: 10,
                        color: Colors.blue,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        distanceText,
                        style: const TextStyle(
                          color: Colors.blue,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.timer_outlined,
                        size: 10,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        etaText,
                        style: const TextStyle(
                          color: Colors.orange,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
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
    );
  }

  // ─────────────────────────── ORDER DETAILS SHEET ───────────────────────────

  void _showOrderDetailsSheet(Order order) {
    final fee = (order.totalAmount * 0.15).toStringAsFixed(0);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.92,
        minChildSize: 0.4,
        builder: (context, controller) => Container(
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
                margin: const EdgeInsets.only(top: 12, bottom: 4),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.restaurant_rounded,
                            color: Colors.orange,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.vendorName,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Order #${order.id.length > 6 ? order.id.substring(order.id.length - 6) : order.id}',
                                style: TextStyle(
                                  color: Colors.grey[500],
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$fee pts',
                            style: TextStyle(
                              color: Colors.green.shade700,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Quick info row
                    Row(
                      children: [
                        _buildInfoChip(
                          Icons.person,
                          'Customer',
                          order.customerName,
                          Colors.blue,
                        ),
                        const SizedBox(width: 10),
                        _buildInfoChip(
                          Icons.route,
                          'Distance',
                          '~1.2 km',
                          Colors.purple,
                        ),
                        const SizedBox(width: 10),
                        _buildInfoChip(
                          Icons.timer_outlined,
                          'Est.',
                          '15 min',
                          Colors.orange,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Delivery address
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.blue.withValues(alpha: 0.15),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.blue.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.blue,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Delivery Address',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                    color: Colors.blue,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  order.address,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Items
                    const Text(
                      'Order Items',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...order.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(
                                Icons.fastfood,
                                size: 14,
                                color: Colors.orange,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item.meal.name,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            Text(
                              'x${item.quantity}',
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'GHS ${item.meal.price.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Order Total',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'GHS ${order.totalAmount.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Accept button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _acceptOrder(order);
                        },
                        icon: const Icon(Icons.check_circle_outline),
                        label: Text('Accept — Earn $fee Points'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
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

  Widget _buildInfoChip(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              label,
              style: TextStyle(fontSize: 10, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────── BOTTOM NAV ───────────────────────────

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
                builder: (_) =>
                    DeliveryHomeScreen(deliveryPartner: widget.deliveryPartner),
              ),
            );
          } else if (index == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => DeliveryOrdersScreen(
                  deliveryPartner: widget.deliveryPartner,
                ),
              ),
            );
          } else if (index == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => DeliveryEarningsScreen(
                  deliveryPartner: widget.deliveryPartner,
                ),
              ),
            );
          } else if (index == 4) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => DeliveryProfileScreen(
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

  // ─────────────────────────── ACTIONS ───────────────────────────

  void _callCustomer() async {
    if (_activeOrder?.phoneNumber == null ||
        _activeOrder!.phoneNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Customer phone number not available'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final Uri phoneUri = Uri(scheme: 'tel', path: _activeOrder!.phoneNumber);
    try {
      if (await canLaunchUrl(phoneUri)) {
        await launchUrl(phoneUri);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not launch phone app'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _startNavigation() async {
    if (_activeOrder == null) return;

    // Get destination coordinates
    double? destLat = _activeOrder!.latitude;
    double? destLng = _activeOrder!.longitude;

    // If no coordinates in order, try to get from address (geocoding would be needed)
    // For now, open Google Maps with the address
    final address = _activeOrder!.address.replaceAll(' ', '+');
    final Uri mapsUri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$address',
    );

    try {
      if (await canLaunchUrl(mapsUri)) {
        await launchUrl(mapsUri, mode: LaunchMode.externalApplication);
        setState(() => _isNavigating = true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open maps'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _markAsDelivered() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            SizedBox(width: 8),
            Text('Mark as Delivered?'),
          ],
        ),
        content: Text(
          'Confirm that you have delivered the order to ${_activeOrder?.customerName ?? 'the customer'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _completeDelivery();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Confirm Delivered',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _completeDelivery() async {
    if (_activeOrder == null) return;
    
    // Calculate points to award (15% of order total as points)
    final int pointsToAward = (_activeOrder!.totalAmount * 0.15).toInt();
    
    try {
      final api = ApiService();
      final response = await api.markAsDelivered(_activeOrder!.id);
      if (mounted) {
        if (response.isSuccess) {
          // Also update the main order status
          await api.updateOrderStatus(_activeOrder!.id, {'status': 'delivered'});
          
          // Award points to the delivery partner
          await api.awardDeliveryPoints(_activeOrder!.id, pointsToAward);
          
          setState(() {
            _todayDeliveries++;
            _todayPoints += pointsToAward;
            _isNavigating = false;
          });
          ScaffoldMessenger.of(context).clearSnackBars();
          _showPointsCelebration(_activeOrder!, pointsToAward);
          setState(() {
            _activeOrder = null;
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                response.message ?? 'Failed to update delivery status',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Network error. Please try again.')),
        );
      }
    }
  }

  Future<void> _pickupDelivery() async {
    if (_activeOrder == null) return;
    try {
      final api = ApiService();
      final response = await api.pickupDelivery(_activeOrder!.id);
      if (mounted) {
        if (response.isSuccess) {
          setState(() {
            _activeOrder!.updateStatus('out_for_delivery');
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.local_shipping, color: Colors.white, size: 18),
                  SizedBox(width: 8),
                  Text('Order picked up! Navigate to customer.'),
                ],
              ),
              backgroundColor: Colors.blue,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response.message ?? 'Failed to pickup delivery'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Network error. Please try again.')),
        );
      }
    }
  }

  void _centerOnLocation() {
    if (_currentLocation != null) {
      _mapController.move(_currentLocation!, 15.0);
    } else {
      _getCurrentLocation();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.my_location, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              _currentLocation != null
                  ? 'Centered on your location'
                  : 'Getting your location...',
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.blue,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _refreshOrders() {
    _loadActiveOrder();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.refresh, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text('Refreshing orders...'),
          ],
        ),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _acceptOrder(Order order) async {
    try {
      final api = ApiService();
      final response = await api.acceptDelivery(order.id);
      if (mounted) {
        if (response.isSuccess) {
          setState(() {
            _activeOrder = order;
            _nearbyOrders.remove(order);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Order #${order.id.length > 4 ? order.id.substring(order.id.length - 4) : order.id} accepted!',
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response.message ?? 'Failed to accept order'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Network error. Please try again.')),
        );
      }
    }
  }

  void _showPointsCelebration(Order order, int points) {
    if (!mounted) return;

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
