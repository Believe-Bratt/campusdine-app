import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/vendor.dart';
import '../../models/meal.dart';
import '../../models/cart_provider.dart';
import '../../services/api_service.dart';
import '../../services/database_helper.dart';
import 'cart_screen.dart';
import '../../models/navigation_provider.dart';

class VendorDetailsScreen extends StatefulWidget {
  final Vendor vendor;

  const VendorDetailsScreen({super.key, required this.vendor});

  @override
  State<VendorDetailsScreen> createState() => _VendorDetailsScreenState();
}

class _VendorDetailsScreenState extends State<VendorDetailsScreen> {
  List<dynamic> _products = [];
  bool _isLoading = true;
  final DatabaseHelper _dbHelper = DatabaseHelper();


  @override
  void initState() {
    super.initState();

    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final apiService = ApiService();
      var response = await apiService.getVendorProducts(widget.vendor.id);
      
      if (!response.isSuccess || (response.data?.isEmpty ?? true)) {
        response = await apiService.getProducts(vendorId: widget.vendor.id);
      }

      if (response.isSuccess && response.data != null) {
        final List<dynamic> data = response.data!;
        
        // Cache in background
        _dbHelper.saveMeals(widget.vendor.id, data.cast<Map<String, dynamic>>());
        
        if (mounted) {
          setState(() {
            _products = data;
            _isLoading = false;
          });
        }
      } else {
        // Fallback to SQLite cache
        final cachedData = await _dbHelper.getMealsByVendor(widget.vendor.id);
        if (cachedData.isNotEmpty) {
          if (mounted) {
            setState(() {
              _products = cachedData;
              _isLoading = false;
            });
          }
        } else if (mounted) {
          // Fallback to widget data if cache is also empty
          setState(() {
            _products = widget.vendor.meals;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      // Fallback to SQLite cache on exception
      final cachedData = await _dbHelper.getMealsByVendor(widget.vendor.id);
      if (cachedData.isNotEmpty) {
        if (mounted) {
          setState(() {
            _products = cachedData;
            _isLoading = false;
          });
        }
      } else if (mounted) {
        setState(() {
          _products = widget.vendor.meals;
          _isLoading = false;
        });
      }
    }
  }

  // Helper method to convert API meal data to Meal object
  Meal _convertApiMealToMeal(Map<String, dynamic> apiMeal) {
    // If the API provides image_url, inject it into the image field for the model
    if (apiMeal.containsKey('image_url') && apiMeal['image_url'] != null) {
      apiMeal['image'] = apiMeal['image_url'];
    }
    return Meal.fromJson(apiMeal);
  }

  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isSmallScreen = screenWidth < 400;
        final isTablet = screenWidth > 700;
        final horizontalPadding = isSmallScreen ? 12.0 : 16.0;
        final verticalPadding = isSmallScreen ? 8.0 : 16.0;
        final expandedHeight = isSmallScreen ? 200.0 : (isTablet ? 350.0 : 250.0);
        final vendorImageSize = isSmallScreen ? 80.0 : (isTablet ? 140.0 : 100.0);

        return Scaffold(
          backgroundColor: Colors.white,
          body: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // App Bar with Hero Image
                  SliverAppBar(
                    expandedHeight: expandedHeight,
                    pinned: true,
                    stretch: true,
                    backgroundColor: Theme.of(context).primaryColor,
                    flexibleSpace: FlexibleSpaceBar(
                      stretchModes: const [StretchMode.zoomBackground],
                      background: _buildSliverBackground(context, vendorImageSize),
                    ),
                    leading: IconButton(
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha:0.9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_back, color: Colors.black, size: 20),
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    actions: [
                      Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: IconButton(
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha:0.9),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.share, color: Colors.black, size: 20),
                          ),
                          onPressed: () {
                            // Share functionality
                          },
                        ),
                      ),
                    ],
                  ),

                  // Content
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 24),
                          // Title & Tags
                          Text(
                            widget.vendor.name,
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                widget.vendor.address ?? 'Campus Dine', 
                                style: TextStyle(color: Colors.grey[600], fontSize: 14),
                              ),
                              const SizedBox(width: 8),
                              Icon(Icons.circle, size: 4, color: Colors.grey[400]),
                              const SizedBox(width: 8),
                              Text(
                                widget.vendor.category ?? 'Vendor', 
                                style: TextStyle(color: Colors.grey[600], fontSize: 14),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          
                          // Stats Row
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildPillInfo(Icons.star, widget.vendor.rating.toStringAsFixed(1), 'Rating'),
                              _buildPillInfo(Icons.access_time, '20-30', 'min'),
                          _buildPillInfo(Icons.delivery_dining, 'Free', 'Delivery'),
                            ],
                          ),
                          const SizedBox(height: 24),


                          
                          const Divider(height: 1),
                          const SizedBox(height: 24),

                          // Featured/Menu Title
                          Text(
                            'Menu',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),

                  // Menu List
                   _isLoading
                      ? SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator())))
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final meal = _products[index];
                               // Convert the API response to a Meal object if it's a map
                              final mealObj = meal is Map<String, dynamic>
                                  ? _convertApiMealToMeal(meal)
                                  : meal;
                              return _buildMenuItem(context, mealObj, isSmallScreen);
                            },
                            childCount: _products.length,
                          ),
                        ),
                  
                   // Bottom padding for cart bar
                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              ),
              
              // Floating Cart Summary
              Positioned(
                left: 16,
                right: 16,
                bottom: 16 + MediaQuery.of(context).padding.bottom,
                child: _buildFloatingCartBar(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSliverBackground(BuildContext context, double vendorImageSize) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.vendor.image.startsWith('http')
            ? Image.network(
                widget.vendor.image,
                fit: BoxFit.cover,
                errorBuilder: (ctx, err, _) => Image.asset(
                  'assets/vendors/1.png',
                  fit: BoxFit.cover,
                ),
              )
            : Image.asset(
                widget.vendor.image.isNotEmpty ? 'assets/vendors/${widget.vendor.image}' : 'assets/vendors/1.png',
                fit: BoxFit.cover,
                errorBuilder: (ctx, err, _) => Image.asset(
                  'assets/vendors/1.png',
                  fit: BoxFit.cover,
                ),
              ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.6),
              ],
            ),
          ),
        ),
      ],
    );
  }



  Widget _buildPillInfo(IconData icon, String mainText, String subText) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.black87),
          const SizedBox(width: 4),
          Text(mainText, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(width: 4),
          Text(subText, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildMenuItem(BuildContext context, Meal meal, bool isSmallScreen) {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
          return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
             boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha:0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: Colors.grey[100]!),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                  // Show details bottom sheet or something
              },
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    // Image
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.grey[200],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: meal.image.startsWith('http')
                            ? Image.network(
                                meal.image,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Image.asset(
                                  'assets/vendors/1.png', // Food fallback
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Image.asset(
                                meal.image.isNotEmpty ? 'assets/food/${meal.image}' : 'assets/vendors/1.png',
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Image.asset(
                                  'assets/vendors/1.png', // Food fallback
                                  fit: BoxFit.cover,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            meal.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            meal.description,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'GHS ${meal.price.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                              // Add Button
                              InkWell(
                                onTap: () {
                                  cart.addItem(meal);
                                  HapticFeedback.lightImpact(); // Add haptic feedback
                                },
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).primaryColor.withValues(alpha:0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'ADD',
                                    style: TextStyle(
                                      color: Theme.of(context).primaryColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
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
              ),
            ),
          ),
        );
      }
    );
  }

  Widget _buildFloatingCartBar(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cart, child) {
        if (cart.itemCount == 0) return const SizedBox.shrink();
        
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutBack,
          builder: (context, value, child) {
            return Transform.scale(
              scale: value,
              child: child,
            );
          },
          child: Container(
             decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).primaryColor.withValues(alpha:0.4),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                   // Pop back to MainScreen and switch tab to Cart
                   Navigator.of(context).pop();
                   Provider.of<NavigationProvider>(context, listen: false).goToCart();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha:0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${cart.itemCount} items',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Text(
                        'View Cart',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'GHS ${cart.totalAmount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
