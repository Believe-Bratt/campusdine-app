#!/bin/bash
# Migration helper script for updating AppBar and Bottom Navigation

echo "Campus Dine - UI Consistency Migration Helper"
echo "============================================="
echo ""

# List of screens that need migration
SCREENS=(
  "lib/screens/vendors/home_screen.dart"
  "lib/screens/vendors/menu_screen.dart" 
  "lib/screens/vendors/orders_screen.dart"
  "lib/screens/vendors/profile_screen.dart"
  "lib/screens/delivery/delivery_home_screen.dart"
  "lib/screens/delivery/delivery_map_screen.dart"
  "lib/screens/delivery/delivery_orders_screen.dart"
  "lib/screens/delivery/delivery_earnings_screen.dart"
  "lib/screens/delivery/delivery_profile_screen.dart"
)

echo "Screens that need migration:"
for screen in "${SCREENS[@]}"; do
  if [ -f "$screen" ]; then
    echo "  ✓ $screen"
  else
    echo "  ✗ $screen (not found)"
  fi
done

echo ""
echo "Migration Steps:"
echo "1. Add imports to each screen:"
echo "   import '../../widgets/enhanced_app_bar.dart';"
echo "   import '../../widgets/consistent_bottom_nav.dart';"
echo ""
echo "2. Replace custom AppBar with EnhancedAppBar"
echo "3. Replace custom bottom navigation with ConsistentBottomNavBar"
echo "4. Remove duplicate profile/login buttons"
echo "5. Update navigation logic"
echo ""
echo "See UI_CONSISTENCY_GUIDE.md for detailed implementation examples"