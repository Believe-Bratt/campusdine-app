import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/meal.dart';
import '../../models/vendor.dart';
import '../../models/order.dart';

import 'home_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';
import '../../services/api_service.dart';

class VendorMenuScreen extends StatefulWidget {
  final Vendor vendor;

  const VendorMenuScreen({super.key, required this.vendor});

  @override
  State<VendorMenuScreen> createState() => _VendorMenuScreenState();
}

class _VendorMenuScreenState extends State<VendorMenuScreen> {
  List<Meal> _menuItems = [];
  final List<Order> _orders = [];
  String _selectedCategory = 'All';
  String _searchQuery = '';
  final ImagePicker _imagePicker = ImagePicker();
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  List<String> _backendCategories = [];

  @override
  void initState() {
    super.initState();
    _loadMenuItems();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final response = await _apiService.getCategories();
      if (response.isSuccess && response.data != null) {
        setState(() {
          _backendCategories = (response.data!)
              .map((item) => item['name']?.toString() ?? '')
              .where((name) => name.isNotEmpty)
              .toList();
        });
      }
    } catch (e) {
      debugPrint('Error loading categories: $e');
    }
  }

  Future<void> _loadMenuItems() async {
    setState(() => _isLoading = true);
    try {
      final response = await _apiService.getProducts(vendorId: widget.vendor.id);
      if (mounted) {
        setState(() {
          if (response.isSuccess && response.data != null) {
            final List<dynamic> products = response.data!;
            _menuItems = products.map((p) => Meal.fromJson(p)).toList();
          } else {
            _menuItems = widget.vendor.meals;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _menuItems = widget.vendor.meals;
          _isLoading = false;
        });
      }
    }
  }

  List<Meal> get _filteredItems {
    return _menuItems.where((item) {
      final matchesCategory =
          _selectedCategory == 'All' || item.category == _selectedCategory;
      final matchesSearch = item.name.toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );
      return matchesCategory && matchesSearch;
    }).toList();
  }

  List<String> get _categories {
    final categories = _menuItems.map((item) => item.category).toSet().toList();
    categories.insert(0, 'All');
    return categories;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isSmallScreen = screenWidth < 400;
        final isTablet = screenWidth > 700;
        final horizontalPadding = isSmallScreen ? 12.0 : 16.0;
        final searchBarHeight = isSmallScreen ? 40.0 : 50.0;
        final categoryHeight = isSmallScreen ? 40.0 : 50.0;
        final menuItemImageSize = isSmallScreen ? 60.0 : 80.0;
        final menuItemTitleFontSize = isSmallScreen ? 14.0 : 16.0;
        final menuItemDescFontSize = isSmallScreen ? 11.0 : 13.0;
        final priceFontSize = isSmallScreen ? 16.0 : 18.0;

        return Scaffold(
          backgroundColor: Colors.grey[50],
          appBar: AppBar(
            title: const Text('🍽️ My Menu'),
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
            actions: [
              Container(
                margin: EdgeInsets.only(right: isSmallScreen ? 4 : 8),
                child: IconButton(
                  icon: Icon(
                    Icons.add_circle_outlined,
                    size: isSmallScreen ? 24 : 28,
                  ),
                  tooltip: 'Add new menu item',
                  onPressed: () => _showAddItemDialog(),
                ),
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomNavBar(),
          body: Column(
            children: [
              // Search and Filter Section
              Container(
                padding: EdgeInsets.all(horizontalPadding),
                child: Column(
                  children: [
                    // Search Bar
                    Container(
                      height: searchBarHeight,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha:0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextField(
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value;
                          });
                        },
                        style: TextStyle(fontSize: isSmallScreen ? 13 : 16),
                        decoration: InputDecoration(
                          hintText: 'Search menu items...',
                          hintStyle: TextStyle(
                            color: Colors.grey[500],
                            fontSize: isSmallScreen ? 13 : 16,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: Colors.orange,
                            size: isSmallScreen ? 20 : 24,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                          contentPadding: EdgeInsets.symmetric(
                            vertical: isSmallScreen ? 8 : 12,
                            horizontal: isSmallScreen ? 12 : 16,
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: isSmallScreen ? 8 : 12),

                    // Category Filter
                    SizedBox(
                      height: categoryHeight,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _categories.length,
                        itemBuilder: (context, index) {
                          final category = _categories[index];
                          final isSelected = _selectedCategory == category;

                          return Container(
                            margin: EdgeInsets.only(
                              right: isSmallScreen ? 8 : 12,
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () {
                                  setState(() {
                                    _selectedCategory = category;
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isSmallScreen ? 12 : 16,
                                    vertical: isSmallScreen ? 6 : 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.orange
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.orange
                                          : Colors.grey[300]!,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha:0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Text(
                                      category,
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.grey[700],
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                        fontSize: isSmallScreen ? 11 : 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // Menu Items List
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _filteredItems.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.restaurant_menu,
                                  size: isSmallScreen ? 48 : 64,
                                  color: Colors.grey[400],
                                ),
                                SizedBox(height: isSmallScreen ? 12 : 16),
                                Text(
                                  'No menu items found',
                                  style: Theme.of(context).textTheme.titleMedium!
                                      .copyWith(
                                        color: Colors.grey[600],
                                        fontSize: isSmallScreen ? 16 : null,
                                      ),
                                ),
                                SizedBox(height: isSmallScreen ? 4 : 8),
                                Text(
                                  'Try adjusting your search or add new items',
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                    fontSize: isSmallScreen ? 12 : 14,
                                  ),
                                ),
                              ],
                            ),
                          )
                    : ListView.builder(
                        padding: EdgeInsets.all(horizontalPadding),
                        itemCount: _filteredItems.length,
                        itemBuilder: (context, index) {
                          final item = _filteredItems[index];
                          return Container(
                            margin: EdgeInsets.only(
                              bottom: isSmallScreen ? 8 : 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha:0.06),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                              child: Row(
                                children: [
                                  // Item Image
                                  Container(
                                    width: menuItemImageSize,
                                    height: menuItemImageSize,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.orange.withValues(alpha:0.1),
                                          Colors.orange.withValues(alpha:0.05),
                                        ],
                                      ),
                                      image: item.image.isNotEmpty
                                          ? DecorationImage(
                                              image: AssetImage(
                                                'assets/food/${item.image}',
                                              ),
                                              fit: BoxFit.cover,
                                              onError: (exception, stackTrace) {},
                                            )
                                          : null,
                                    ),
                                    child: Icon(
                                        Icons.fastfood,
                                        size: menuItemImageSize * 0.4,
                                        color: Colors.orange,
                                      ),
                                  ),

                                  SizedBox(width: isSmallScreen ? 8 : 12),

                                  // Item Details
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium!
                                              .copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.grey[800],
                                                fontSize: menuItemTitleFontSize,
                                              ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        SizedBox(height: isSmallScreen ? 2 : 4),
                                        Text(
                                          item.description,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall!
                                              .copyWith(
                                                color: Colors.grey[600],
                                                fontSize: menuItemDescFontSize,
                                                height: 1.3,
                                              ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        SizedBox(height: isSmallScreen ? 4 : 8),
                                        Row(
                                          children: [
                                            Text(
                                              'GHS ${item.price}',
                                              style: TextStyle(
                                                fontSize: priceFontSize,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.orange,
                                              ),
                                            ),
                                            const Spacer(),
                                            Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: isSmallScreen
                                                    ? 6
                                                    : 8,
                                                vertical: isSmallScreen ? 2 : 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.grey[100],
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                item.category,
                                                style: TextStyle(
                                                  fontSize: isSmallScreen
                                                      ? 10
                                                      : 12,
                                                  color: Colors.grey[600],
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),

                                  SizedBox(width: isSmallScreen ? 8 : 12),

                                  // Action Buttons
                                  Column(
                                    children: [
                                      IconButton(
                                        icon: Icon(
                                          Icons.edit,
                                          color: Colors.blue,
                                          size: isSmallScreen ? 18 : 20,
                                        ),
                                        onPressed: () =>
                                            _showEditItemDialog(item),
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                          size: isSmallScreen ? 18 : 20,
                                        ),
                                        onPressed: () =>
                                            _confirmDeleteItem(item),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }







  Widget _buildMobileLayout(Meal item, bool isSmallScreen) {
    return Column(
      children: [
        Row(
          children: [
            // Food Image
            Container(
              width: isSmallScreen ? 60 : 80,
              height: isSmallScreen ? 60 : 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.grey[100],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: item.image.isNotEmpty
                    ? Image.asset(
                        'assets/food/${item.image}',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _buildImagePlaceholder();
                        },
                      )
                    : _buildImagePlaceholder(),
              ),
            ),
            SizedBox(width: isSmallScreen ? 12 : 16),
            // Item Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: TextStyle(
                      fontSize: isSmallScreen ? 14 : 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: isSmallScreen ? 2 : 4),
                  Text(
                    item.category,
                    style: TextStyle(
                      fontSize: isSmallScreen ? 10 : 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 4 : 8),
                  Text(
                    'GHS ${item.price.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: isSmallScreen ? 14 : 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange[700],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: isSmallScreen ? 8 : 12),
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  _buildStatusChip(
                    item.isAvailable ? 'Available' : 'Out of Stock',
                    item.isAvailable ? Colors.green : Colors.red,
                    item.isAvailable ? Icons.check_circle : Icons.cancel,
                    isSmallScreen,
                  ),
                  _buildStatusChip(
                    item.isVisible ? 'Visible' : 'Hidden',
                    item.isVisible ? Colors.blue : Colors.grey,
                    item.isVisible ? Icons.visibility : Icons.visibility_off,
                    isSmallScreen,
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.edit,
                    color: Colors.orange[700],
                    size: isSmallScreen ? 20 : 24,
                  ),
                  onPressed: () => _showEditItemDialog(item),
                  tooltip: 'Edit item',
                  constraints: BoxConstraints(
                    minWidth: isSmallScreen ? 32 : 40,
                    minHeight: isSmallScreen ? 32 : 40,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete,
                    color: Colors.red,
                    size: isSmallScreen ? 20 : 24,
                  ),
                  onPressed: () => _confirmDeleteItem(item),
                  tooltip: 'Delete item',
                  constraints: BoxConstraints(
                    minWidth: isSmallScreen ? 32 : 40,
                    minHeight: isSmallScreen ? 32 : 40,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTabletLayout(Meal item, bool isSmallScreen) {
    return Row(
      children: [
        // Food Image
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.grey[100],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: item.image.isNotEmpty
                ? Image.asset(
                    'assets/food/${item.image}',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return _buildImagePlaceholder();
                    },
                  )
                : _buildImagePlaceholder(),
          ),
        ),
        const SizedBox(width: 20),
        // Item Details
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    'GHS ${item.price.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange[700],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                item.category,
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildStatusChip(
                    item.isAvailable ? 'Available' : 'Out of Stock',
                    item.isAvailable ? Colors.green : Colors.red,
                    item.isAvailable ? Icons.check_circle : Icons.cancel,
                    false,
                  ),
                  const SizedBox(width: 12),
                  _buildStatusChip(
                    item.isVisible ? 'Visible' : 'Hidden',
                    item.isVisible ? Colors.blue : Colors.grey,
                    item.isVisible ? Icons.visibility : Icons.visibility_off,
                    false,
                  ),
                ],
              ),
            ],
          ),
        ),
        // Action Buttons
        Column(
          children: [
            IconButton(
              icon: Icon(Icons.edit, color: Colors.orange[700], size: 28),
              onPressed: () => _showEditItemDialog(item),
              tooltip: 'Edit item',
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red, size: 28),
              onPressed: () => _confirmDeleteItem(item),
              tooltip: 'Delete item',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.fastfood, color: Colors.grey[400], size: 32),
    );
  }

  Widget _buildStatusChip(
    String label,
    Color color,
    IconData icon, [
    bool isSmallScreen = false,
  ]) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 6 : 8,
        vertical: isSmallScreen ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha:0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha:0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: isSmallScreen ? 10 : 12, color: color),
          SizedBox(width: isSmallScreen ? 2 : 4),
          Text(
            label,
            style: TextStyle(
              fontSize: isSmallScreen ? 8 : 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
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
            color: Colors.black.withValues(alpha:0.15),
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
          currentIndex: 1, // Menu tab is active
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

  void _onNavTap(int index) {
    if (index == 1) return; // Already on menu

    switch (index) {
      case 0:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => VendorHomeScreen(vendor: widget.vendor),
          ),
        );
        break;
      case 2:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) =>
                VendorOrdersScreen(vendor: widget.vendor),
          ),
        );
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => VendorProfileScreen(vendor: widget.vendor),
          ),
        );
        break;
    }
  }


  Future<void> _pickImage(Function(String) onImageSelected) async {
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
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text(
                      'Select Image Source',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              Navigator.pop(context);
                              final XFile? image = await _imagePicker.pickImage(
                                source: ImageSource.camera,
                                maxWidth: 800,
                                maxHeight: 800,
                                imageQuality: 80,
                              );
                              if (image != null) {
                                onImageSelected(image.path);
                              }
                            },
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Camera'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              Navigator.pop(context);
                              final XFile? image = await _imagePicker.pickImage(
                                source: ImageSource.gallery,
                                maxWidth: 800,
                                maxHeight: 800,
                                imageQuality: 80,
                              );
                              if (image != null) {
                                onImageSelected(image.path);
                              }
                            },
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Gallery'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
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
    );
  }

  void _showAddItemDialog() {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final descController = TextEditingController();
    String category = _backendCategories.isNotEmpty ? _backendCategories.first : 'Local';
    bool isAvailable = true;
    bool isVisible = true;
    bool isSaving = false;
    String? selectedImagePath;

    // Use backend categories or fallback if empty
    final displayCategories = _backendCategories.isNotEmpty 
        ? _backendCategories 
        : ['Local', 'Rice Dishes', 'Swallow', 'Drinks', 'Soups', 'Beans Dishes'];
    
    if (!displayCategories.contains(category)) {
      category = displayCategories.first;
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                constraints: const BoxConstraints(maxHeight: 600),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.add_circle,
                            color: Colors.orange,
                            size: 28,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Add New Dish',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Image Upload Section
                      GestureDetector(
                        onTap: () => _pickImage((imagePath) {
                          setDialogState(() {
                            selectedImagePath = imagePath;
                          });
                        }),
                        child: Container(
                          width: double.infinity,
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey[300]!,
                              style: BorderStyle.solid,
                            ),
                          ),
                          child: selectedImagePath != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.file(
                                    File(selectedImagePath!),
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_photo_alternate,
                                      size: 40,
                                      color: Colors.grey[400],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Tap to add food image',
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      Form(
                        key: formKey,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: nameController,
                              decoration: InputDecoration(
                                labelText: 'Dish Name',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: const Icon(Icons.fastfood),
                              ),
                              validator: (value) =>
                                  value?.isEmpty ?? true ? 'Required' : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: priceController,
                              decoration: InputDecoration(
                                labelText: 'Price (GHS)',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: const Icon(Icons.attach_money),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) =>
                                  value?.isEmpty ?? true ? 'Required' : null,
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              value: category,
                              decoration: InputDecoration(
                                labelText: 'Category',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: const Icon(Icons.category),
                              ),
                              items: displayCategories.map((cat) => DropdownMenuItem(
                                value: cat,
                                child: Text(cat),
                              )).toList(),
                              onChanged: (value) =>
                                  setDialogState(() => category = value!),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: descController,
                              decoration: InputDecoration(
                                labelText: 'Description',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: const Icon(Icons.description),
                              ),
                              maxLines: 3,
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey[50],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  SwitchListTile(
                                    title: const Text(
                                      'Available',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: const Text(
                                      'Is this item currently available?',
                                    ),
                                    value: isAvailable,
                                    activeColor: Colors.green,
                                    secondary: Icon(
                                      isAvailable
                                          ? Icons.check_circle
                                          : Icons.remove_circle,
                                      color: isAvailable
                                          ? Colors.green
                                          : Colors.red,
                                    ),
                                    onChanged: (value) => setDialogState(
                                      () => isAvailable = value,
                                    ),
                                  ),
                                  SwitchListTile(
                                    title: const Text(
                                      'Visible to Customers',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: const Text(
                                      'Show this item to customers?',
                                    ),
                                    value: isVisible,
                                    activeColor: Colors.blue,
                                    secondary: Icon(
                                      isVisible
                                          ? Icons.visibility
                                          : Icons.visibility_off,
                                      color: isVisible
                                          ? Colors.blue
                                          : Colors.grey,
                                    ),
                                    onChanged: (value) =>
                                        setDialogState(() => isVisible = value),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text(
                                'CANCEL',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              onPressed: isSaving ? null : () async {
                                if (formKey.currentState!.validate()) {
                                  setDialogState(() => isSaving = true);
                                  
                                  try {
                                    final productData = {
                                      'name': nameController.text,
                                      'description': descController.text,
                                      'price': double.parse(priceController.text),
                                      'category': category,
                                      'is_available': isAvailable,
                                      'is_visible': isVisible,
                                      'vendor_id': widget.vendor.id,
                                    };

                                    final response = await _apiService.createProduct(
                                      productData,
                                      imagePath: selectedImagePath,
                                    );
                                    
                                    if (response.isSuccess && response.data != null) {
                                      final newItem = Meal.fromJson(response.data!);
                                      
                                      setState(() {
                                        _menuItems.insert(0, newItem);
                                      });
                                      
                                      if (mounted) Navigator.pop(context);
                                      
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('${newItem.name} added successfully!'),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                      }
                                    } else {
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Failed to add: ${response.message}'),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Error: $e'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  } finally {
                                    if (mounted) setDialogState(() => isSaving = false);
                                  }
                                }
                              },
                              child: isSaving
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Text(
                                    'ADD DISH',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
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
        );
      },
    );
  }

  void _showEditItemDialog(Meal item) {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: item.name);
    final priceController = TextEditingController(text: item.price.toString());
    final descController = TextEditingController(text: item.description);
    String category = item.category;
    bool isAvailable = item.isAvailable;
    bool isVisible = item.isVisible;
    bool isSaving = false;
    String? selectedImagePath;

    // Get categories from backend or existing items (to avoid "value not in items" crash)
    final displayCategories = _backendCategories.isNotEmpty 
        ? List<String>.from(_backendCategories)
        : _menuItems.map((m) => m.category).toSet().toList();

    if (!displayCategories.contains(category)) {
      displayCategories.add(category);
    }
    
    if (displayCategories.isEmpty) {
      displayCategories.addAll(['Local', 'Rice Dishes', 'Swallow', 'Drinks', 'Soups', 'Beans Dishes']);
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                constraints: const BoxConstraints(maxHeight: 600),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.edit, color: Colors.orange, size: 28),
                          const SizedBox(width: 8),
                          const Text(
                            'Edit Dish',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Image Upload Section
                      GestureDetector(
                        onTap: () => _pickImage((imagePath) {
                          setDialogState(() {
                            selectedImagePath = imagePath;
                          });
                        }),
                        child: Container(
                          width: double.infinity,
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey[300]!,
                              style: BorderStyle.solid,
                            ),
                          ),
                          child: selectedImagePath != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.file(
                                    File(selectedImagePath!),
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : item.image.isNotEmpty
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.asset(
                                    'assets/food/${item.image}',
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return _buildImageUploadPlaceholder();
                                    },
                                  ),
                                )
                              : _buildImageUploadPlaceholder(),
                        ),
                      ),
                      const SizedBox(height: 20),

                      Form(
                        key: formKey,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: nameController,
                              decoration: InputDecoration(
                                labelText: 'Dish Name',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: const Icon(Icons.fastfood),
                              ),
                              validator: (value) =>
                                  value?.isEmpty ?? true ? 'Required' : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: priceController,
                              decoration: InputDecoration(
                                labelText: 'Price (GHS)',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: const Icon(Icons.attach_money),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) =>
                                  value?.isEmpty ?? true ? 'Required' : null,
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              value: category,
                              decoration: InputDecoration(
                                labelText: 'Category',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: const Icon(Icons.category),
                              ),
                              items: displayCategories.map((cat) => DropdownMenuItem(
                                value: cat,
                                child: Text(cat),
                              )).toList(),
                              onChanged: (value) =>
                                  setDialogState(() => category = value!),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: descController,
                              decoration: InputDecoration(
                                labelText: 'Description',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: const Icon(Icons.description),
                              ),
                              maxLines: 3,
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey[50],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  SwitchListTile(
                                    title: const Text(
                                      'Available',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: const Text(
                                      'Is this item currently available?',
                                    ),
                                    value: isAvailable,
                                    activeColor: Colors.green,
                                    secondary: Icon(
                                      isAvailable
                                          ? Icons.check_circle
                                          : Icons.remove_circle,
                                      color: isAvailable
                                          ? Colors.green
                                          : Colors.red,
                                    ),
                                    onChanged: (value) => setDialogState(
                                      () => isAvailable = value,
                                    ),
                                  ),
                                  SwitchListTile(
                                    title: const Text(
                                      'Visible to Customers',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: const Text(
                                      'Show this item to customers?',
                                    ),
                                    value: isVisible,
                                    activeColor: Colors.blue,
                                    secondary: Icon(
                                      isVisible
                                          ? Icons.visibility
                                          : Icons.visibility_off,
                                      color: isVisible
                                          ? Colors.blue
                                          : Colors.grey,
                                    ),
                                    onChanged: (value) =>
                                        setDialogState(() => isVisible = value),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text(
                                'CANCEL',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              onPressed: isSaving ? null : () async {
                                if (formKey.currentState!.validate()) {
                                  setDialogState(() => isSaving = true);
                                  
                                  try {
                                    final updateData = {
                                      'name': nameController.text,
                                      'description': descController.text,
                                      'price': double.parse(priceController.text),
                                      'category': category,
                                      'is_available': isAvailable,
                                      'is_visible': isVisible,
                                    };

                                    final response = await _apiService.updateProduct(
                                      item.id,
                                      updateData,
                                      imagePath: selectedImagePath,
                                    );
                                    
                                    if (response.isSuccess) {
                                      final updatedItem = item.copyWith(
                                        name: nameController.text,
                                        description: descController.text,
                                        price: double.parse(priceController.text),
                                        category: category,
                                        isAvailable: isAvailable,
                                        isVisible: isVisible,
                                        image: selectedImagePath != null
                                            ? selectedImagePath!.split('/').last
                                            : item.image,
                                      );
                                      
                                      setState(() {
                                        final index = _menuItems.indexWhere((m) => m.id == item.id);
                                        if (index != -1) _menuItems[index] = updatedItem;
                                      });
                                      
                                      if (mounted) Navigator.pop(context);
                                      
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('${updatedItem.name} updated successfully!'),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                      }
                                    } else {
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Failed to update: ${response.message}'),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Error: $e'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  } finally {
                                    if (mounted) setDialogState(() => isSaving = false);
                                  }
                                }
                              },
                              child: isSaving 
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Text(
                                    'SAVE CHANGES',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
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
        );
      },
    );
  }

  Widget _buildImageUploadPlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate, size: 40, color: Colors.grey[400]),
        const SizedBox(height: 8),
        Text(
          'Tap to change image',
          style: TextStyle(color: Colors.grey[600], fontSize: 14),
        ),
      ],
    );
  }

  void _confirmDeleteItem(Meal item) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Confirm Delete'),
          content: Text(
            'Are you sure you want to delete "${item.name}"? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                setState(() {
                  _menuItems.removeWhere((m) => m.id == item.id);
                });
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${item.name} deleted successfully'),
                    backgroundColor: Colors.red,
                  ),
                );
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }
}
