import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../theme/app_colors.dart';
import '../cart/cart_controller.dart';
import '../cart/cart_view.dart';
import '../categories/categories_view.dart';
import '../home/home_view.dart';
import '../profile/profile_view.dart';
import '../wishlist/wishlist_controller.dart';
import '../wishlist/wishlist_view.dart';
import 'main_controller.dart';

class MainView extends GetView<MainController> {
  const MainView({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    const pages = [
      HomeView(),
      CategoriesView(),
      WishlistView(),
      CartView(),
      ProfileView(),
    ];

    final cart = Get.isRegistered<CartController>()
        ? Get.find<CartController>()
        : null;
    final wishlist = Get.isRegistered<WishlistController>()
        ? Get.find<WishlistController>()
        : null;

    return Obx(() {
      final index = controller.currentIndex.value;
      final cartCount = cart?.itemCount ?? 0;
      final wishlistCount = wishlist?.wishlistItems.length ?? 0;

      return Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 820) {
              return Row(
                children: [
                  NavigationRail(
                    selectedIndex: index,
                    onDestinationSelected: controller.changePage,
                    extended: constraints.maxWidth >= 1150,
                    backgroundColor: palette.surface,
                    indicatorColor: palette.primarySoft,
                    destinations: [
                      const NavigationRailDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home_rounded),
                        label: Text('Home'),
                      ),
                      const NavigationRailDestination(
                        icon: Icon(Icons.grid_view_outlined),
                        selectedIcon: Icon(Icons.grid_view_rounded),
                        label: Text('Categories'),
                      ),
                      NavigationRailDestination(
                        icon: Badge(
                          isLabelVisible: wishlistCount > 0,
                          backgroundColor: AppColors.secondary,
                          label: Text('$wishlistCount'),
                          child: const Icon(Icons.favorite_border_rounded),
                        ),
                        selectedIcon: Badge(
                          isLabelVisible: wishlistCount > 0,
                          backgroundColor: AppColors.secondary,
                          label: Text('$wishlistCount'),
                          child: const Icon(Icons.favorite_rounded),
                        ),
                        label: const Text('Wishlist'),
                      ),
                      NavigationRailDestination(
                        icon: Badge(
                          isLabelVisible: cartCount > 0,
                          backgroundColor: AppColors.primary,
                          label: Text(cartCount > 99 ? '99+' : '$cartCount'),
                          child: const Icon(Icons.shopping_bag_outlined),
                        ),
                        selectedIcon: Badge(
                          isLabelVisible: cartCount > 0,
                          backgroundColor: AppColors.primary,
                          label: Text(cartCount > 99 ? '99+' : '$cartCount'),
                          child: const Icon(Icons.shopping_bag_rounded),
                        ),
                        label: const Text('Cart'),
                      ),
                      const NavigationRailDestination(
                        icon: Icon(Icons.person_outline_rounded),
                        selectedIcon: Icon(Icons.person_rounded),
                        label: Text('Profile'),
                      ),
                    ],
                  ),
                  VerticalDivider(width: 1, color: palette.border),
                  Expanded(child: IndexedStack(index: index, children: pages)),
                ],
              );
            }
            return IndexedStack(index: index, children: pages);
          },
        ),
        bottomNavigationBar: MediaQuery.sizeOf(context).width >= 820
            ? null
            : DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border(top: BorderSide(color: palette.border)),
          ),
          child: _AmazonBottomNav(
            index: index,
            cartCount: cartCount,
            wishlistCount: wishlistCount,
            onTap: controller.changePage,
          ),
        ),
      );
    });
  }
}

class _AmazonBottomNav extends StatelessWidget {
  const _AmazonBottomNav({
    required this.index,
    required this.cartCount,
    required this.wishlistCount,
    required this.onTap,
  });

  final int index;
  final int cartCount;
  final int wishlistCount;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF232F3E);
    const selected = Color(0xFFFF9900);
    const unselected = Colors.white70;

    final items = <_AmazonNavItem>[
      const _AmazonNavItem(Icons.home_outlined, Icons.home_rounded, 'Home'),
      const _AmazonNavItem(Icons.grid_view_outlined, Icons.grid_view_rounded, 'Categories'),
      _AmazonNavItem(Icons.favorite_border_rounded, Icons.favorite_rounded, 'Wishlist',
          badge: wishlistCount, badgeColor: const Color(0xFFFF9900)),
      _AmazonNavItem(Icons.shopping_cart_outlined, Icons.shopping_cart_rounded, 'Cart',
          badge: cartCount, badgeColor: const Color(0xFFFF9900), max99: true),
      const _AmazonNavItem(Icons.person_outline_rounded, Icons.person_rounded, 'You'),
    ];

    return Container(
      color: bg,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: List.generate(items.length, (i) {
          final sel = i == index;
          final item = items[i];
          return Expanded(
            child: InkWell(
              onTap: () => onTap(i),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: sel
                          ? selected.withValues(alpha: 0.18)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: item.badge != null && item.badge! > 0
                        ? Badge(
                            backgroundColor: item.badgeColor,
                            label: Text(
                              item.max99 && item.badge! > 99
                                  ? '99+'
                                  : '${item.badge}',
                              style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700),
                            ),
                            child: Icon(
                              sel ? item.selected : item.icon,
                              color: sel ? selected : unselected,
                              size: 26,
                            ),
                          )
                        : Icon(
                            sel ? item.selected : item.icon,
                            color: sel ? selected : unselected,
                            size: 26,
                          ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    style: TextStyle(
                      color: sel ? selected : unselected,
                      fontSize: 10.5,
                      fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _AmazonNavItem {
  const _AmazonNavItem(this.icon, this.selected, this.label,
      {this.badge, this.badgeColor, this.max99 = false});

  final IconData icon;
  final IconData selected;
  final String label;
  final int? badge;
  final Color? badgeColor;
  final bool max99;
}
