import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/delivery_partner.dart';
import '../../services/api_service.dart';
import 'delivery_home_screen.dart';
import 'delivery_orders_screen.dart';
import 'delivery_profile_screen.dart';

class DeliveryEarningsScreen extends StatefulWidget {
  final DeliveryPartner deliveryPartner;

  const DeliveryEarningsScreen({super.key, required this.deliveryPartner});

  @override
  State<DeliveryEarningsScreen> createState() => _DeliveryEarningsScreenState();
}

class _DeliveryEarningsScreenState extends State<DeliveryEarningsScreen>
    with TickerProviderStateMixin {
  final int _currentIndex = 2;
  String _selectedPeriod = 'Today';
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final List<String> _periods = [
    'Today',
    'This Week',
    'This Month',
    'All Time',
  ];

  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  // Points data initialized with empty/zero values
  Map<String, Map<String, dynamic>> _pointsData = {
    'Today': {
      'totalEarnings': 0.0,
      'deliveries': 0,
      'avgPerDelivery': 0.0,
      'distance': 0.0,
      'onlineTime': '0h 0m',
      'tips': 0.0,
    },
    'This Week': {
      'totalEarnings': 0.0,
      'deliveries': 0,
      'avgPerDelivery': 0.0,
      'distance': 0.0,
      'onlineTime': '0h 0m',
      'tips': 0.0,
    },
    'This Month': {
      'totalEarnings': 0.0,
      'deliveries': 0,
      'avgPerDelivery': 0.0,
      'distance': 0.0,
      'onlineTime': '0h 0m',
      'tips': 0.0,
    },
    'All Time': {
      'totalEarnings': 0.0,
      'deliveries': 0,
      'avgPerDelivery': 0.0,
      'distance': 0.0,
      'onlineTime': '0h 0m',
      'tips': 0.0,
    },
  };

  // Fallback points data (mock data for demo)
  final Map<String, Map<String, dynamic>> _fallbackPointsData = {
    'Today': {
      'totalEarnings': 45.0,
      'deliveries': 8,
      'avgPerDelivery': 5.6,
      'distance': 12.4,
      'onlineTime': '4h 30m',
      'tips': 10.0,
    },
    'This Week': {
      'totalEarnings': 280.0,
      'deliveries': 42,
      'avgPerDelivery': 6.7,
      'distance': 85.2,
      'onlineTime': '28h 15m',
      'tips': 45.0,
    },
    'This Month': {
      'totalEarnings': 1250.0,
      'deliveries': 185,
      'avgPerDelivery': 6.8,
      'distance': 342.5,
      'onlineTime': '112h 45m',
      'tips': 180.0,
    },
    'All Time': {
      'totalEarnings': 5420.0,
      'deliveries': 824,
      'avgPerDelivery': 6.6,
      'distance': 1520.8,
      'onlineTime': '450h 20m',
      'tips': 750.0,
    },
  };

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
    _loadEarnings();
  }

  Future<void> _loadEarnings() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final response = await _apiService.getDeliveryEarnings();
      if (response.isSuccess && response.data != null && mounted) {
        setState(() {
          // Assuming API returns a map with period keys
          final data = response.data as Map<String, dynamic>;
          data.forEach((key, value) {
            if (_pointsData.containsKey(key)) {
              _pointsData[key] = Map<String, dynamic>.from(value as Map);
            }
          });
          _isLoading = false;
        });
      } else {
        // Fallback to mock data if API fails (e.g. 404)
        if (mounted) {
          setState(() {
            _pointsData = _fallbackPointsData;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _pointsData = _fallbackPointsData;
          _isLoading = false;
        });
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
        onRefresh: () => _loadEarnings(),
        color: Colors.orange,
        backgroundColor: Colors.white,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              _buildSliverAppBar(isSmallScreen),
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    _buildPeriodSelector(),
                    if (_isLoading)
                      _buildShimmerPlaceholder()
                    else ...[
                      _buildPointsOverview(),
                      _buildPointsBreakdown(),
                      _buildPerformanceMetrics(),
                      _buildRecentPoints(),
                      _buildRedemptionInfo(),
                    ],
                    const SizedBox(height: 100), // Space for bottom nav
                  ],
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
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        height: 120,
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
      expandedHeight: isSmallScreen ? 160 : 180,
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
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.stars,
                          color: Colors.white,
                          size: isSmallScreen ? 28 : 32,
                        ),
                      ),
                      SizedBox(width: isSmallScreen ? 16 : 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Points Dashboard',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isSmallScreen ? 20 : 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Track your delivery points',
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
          icon: const Icon(Icons.share, color: Colors.white),
          onPressed: _downloadStatement,
          tooltip: 'Share points status',
        ),
        IconButton(
          icon: const Icon(Icons.more_vert, color: Colors.white),
          onPressed: _showMoreOptions,
          tooltip: 'More options',
        ),
      ],
    );
  }

  Widget _buildPeriodSelector() {
    return Container(
      margin: const EdgeInsets.all(20),
      child: Row(
        children: _periods.map((period) {
          final isSelected = period == _selectedPeriod;
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _selectedPeriod = period),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.orange : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? Colors.orange : Colors.grey[300]!,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: Colors.orange.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      period,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey[700],
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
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

  Widget _buildPointsOverview() {
    final data = _pointsData[_selectedPeriod]!;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.orange, Colors.orange.shade700],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.stars_rounded, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Text(
                '$_selectedPeriod Points',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${data['totalEarnings'].toStringAsFixed(0)} Points',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.trending_up,
                          color: Colors.white70,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${data['deliveries']} deliveries',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      '${data['avgPerDelivery'].toStringAsFixed(1)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Per Delivery',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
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
    );
  }

  Widget _buildPointsBreakdown() {
    final data = _pointsData[_selectedPeriod]!;
    final baseEarnings = data['totalEarnings'] - data['tips'];

    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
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
              const Icon(Icons.toll, color: Colors.orange, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Points Breakdown',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildBreakdownItem(
            'Delivery Points',
            '${baseEarnings.toStringAsFixed(0)} pts',
            Icons.local_shipping,
            Colors.blue,
            data['totalEarnings'] > 0 ? (baseEarnings / data['totalEarnings']) * 100 : 0.0,
          ),
          const SizedBox(height: 12),
          _buildBreakdownItem(
            'Bonus Points',
            '${data['tips'].toStringAsFixed(0)} pts',
            Icons.emoji_events,
            Colors.orange,
            data['totalEarnings'] > 0 ? (data['tips'] / data['totalEarnings']) * 100 : 0.0,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.stars,
                  color: Colors.orange,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Total: ${data['totalEarnings'].toStringAsFixed(0)} Points',
                  style: const TextStyle(
                    color: Colors.orange,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownItem(
    String title,
    String amount,
    IconData icon,
    Color color,
    double percentage,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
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
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: (percentage / 100).clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${percentage.toStringAsFixed(1)}%',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          amount,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildPerformanceMetrics() {
    final data = _pointsData[_selectedPeriod]!;

    return Container(
      margin: const EdgeInsets.all(20),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        children: [
          _buildMetricCard(
            'Distance',
            '${data['distance']} km',
            Icons.route,
            Colors.purple,
            'Total covered',
          ),
          _buildMetricCard(
            'Online Time',
            data['onlineTime'],
            Icons.access_time,
            Colors.blue,
            'Active hours',
          ),
          _buildMetricCard(
            'Deliveries',
            '${data['deliveries']}',
            Icons.local_shipping,
            Colors.orange,
            'Completed',
          ),
          _buildMetricCard(
            'Bonus Earned',
            '${data['tips'].toStringAsFixed(0)} pts',
            Icons.emoji_events,
            Colors.orange,
            'Delivery bonuses',
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color color,
    String subtitle,
  ) {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Icon(Icons.trending_up, color: Colors.orange, size: 16),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 4),
          Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 10, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentPoints() {
    final recentEarnings = [
      {'date': 'Today', 'amount': 120.50, 'deliveries': 8, 'tips': 25.00},
      {'date': 'Yesterday', 'amount': 95.75, 'deliveries': 6, 'tips': 18.50},
      {'date': '2 days ago', 'amount': 110.25, 'deliveries': 7, 'tips': 22.00},
      {'date': '3 days ago', 'amount': 88.00, 'deliveries': 5, 'tips': 15.75},
    ];

    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.history, color: Colors.orange, size: 24),
                  const SizedBox(width: 8),
                  const Text(
                    'Points Activity',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              TextButton(
                onPressed: _showFullHistory,
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...recentEarnings.map((earning) => _buildEarningItem(earning)),
        ],
      ),
    );
  }

  Widget _buildEarningItem(Map<String, dynamic> earning) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.stars, color: Colors.orange, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  earning['date'],
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${earning['deliveries']} deliveries • Bonus: ${earning['tips'].toStringAsFixed(0)} pts',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            '${earning['amount'].toStringAsFixed(0)} pts',
            style: const TextStyle(
              color: Colors.orange,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRedemptionInfo() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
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
              const Icon(Icons.card_membership, color: Colors.blue, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Redemption Info',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.schedule, color: Colors.blue, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Next Redemption Eligible',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'Friday, Dec 15',
                      style: TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.account_balance_wallet,
                      color: Colors.blue,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Pending Points',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      '680 Points',
                      style: TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _showRedemptionHistory,
                  icon: const Icon(Icons.history),
                  label: const Text('History'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.blue,
                    side: const BorderSide(color: Colors.blue),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _updateRedemptionMethod,
                  icon: const Icon(Icons.edit),
                  label: const Text('Redeem'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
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
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => DeliveryOrdersScreen(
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

  void _downloadStatement() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Downloading points statement...'),
        backgroundColor: Colors.orange,
      ),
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
                leading: const Icon(Icons.download),
                title: const Text('Download Statement'),
                onTap: () {
                  Navigator.pop(context);
                  _downloadStatement();
                },
              ),
              ListTile(
                leading: const Icon(Icons.share),
                title: const Text('Share Points'),
                onTap: () {
                  Navigator.pop(context);
                  _sharePoints();
                },
              ),
              ListTile(
                leading: const Icon(Icons.help_outline),
                title: const Text('Points Help'),
                onTap: () {
                  Navigator.pop(context);
                  _showPointsHelp();
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _showFullHistory() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Full points history feature coming soon!'),
      ),
    );
  }

  void _showRedemptionHistory() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Redemption history feature coming soon!')),
    );
  }

  void _updateRedemptionMethod() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Update redemption method feature coming soon!'),
      ),
    );
  }

  void _sharePoints() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sharing points summary...')),
    );
  }

  void _showPointsHelp() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Points help feature coming soon!')),
    );
  }
}
