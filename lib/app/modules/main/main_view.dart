import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_design.dart';
import '../cart/cart_controller.dart';
import '../cart/cart_view.dart';
import '../categories/categories_view.dart';
import '../home/home_view.dart';
import '../profile/profile_view.dart';
import '../wishlist/wishlist_controller.dart';
import '../wishlist/wishlist_view.dart';
import 'main_controller.dart';

/// Root shell with a premium floating bottom dock on phones and a refined
/// navigation rail on tablets and large screens.
class MainView extends GetView<MainController> {
  const MainView({super.key});

  @override
  Widget build(BuildContext context) {

    const pages = [
      HomeView(),
      CategoriesView(),
      WishlistView(),
      CartView(),
      ProfileView(),
    ];

    final cart =
        Get.isRegistered<CartController>() ? Get.find<CartController>() : null;
    final wishlist = Get.isRegistered<WishlistController>()
        ? Get.find<WishlistController>()
        : null;

    return Obx(() {
      final index = controller.currentIndex.value;
      final cartCount = cart?.itemCount ?? 0;
      final wishlistCount = wishlist?.wishlistItems.length ?? 0;
      final width = MediaQuery.sizeOf(context).width;
      final useRail = width >= AppBreakpoints.tablet;

      final destinations = [
        _destination(
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
          label: 'Home',
        ),
        _destination(
          icon: Icons.grid_view_outlined,
          selectedIcon: Icons.grid_view_rounded,
          label: 'Categories',
        ),
        _destination(
          icon: Icons.favorite_border_rounded,
          selectedIcon: Icons.favorite_rounded,
          label: 'Wishlist',
          badge: wishlistCount,
        ),
        _destination(
          icon: Icons.shopping_bag_outlined,
          selectedIcon: Icons.shopping_bag_rounded,
          label: 'Cart',
          badge: cartCount,
        ),
        _destination(
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
          label: 'Profile',
        ),
      ];

      return Scaffold(
        body: useRail
            ? Row(
                children: [
                  _SideRail(
                    selectedIndex: index,
                    extended: width >= 1150,
                    destinations: destinations,
                    onSelect: controller.changePage,
                  ),
                  Expanded(child: IndexedStack(index: index, children: pages)),
                ],
              )
            : IndexedStack(index: index, children: pages),
        bottomNavigationBar: useRail
            ? null
            : _FloatingDock(
                index: index,
                items: [
                  const _DockItem(
                    icon: Icons.home_outlined,
                    selectedIcon: Icons.home_rounded,
                    label: 'Home',
                  ),
                  const _DockItem(
                    icon: Icons.grid_view_outlined,
                    selectedIcon: Icons.grid_view_rounded,
                    label: 'Shop',
                  ),
                  _DockItem(
                    icon: Icons.favorite_border_rounded,
                    selectedIcon: Icons.favorite_rounded,
                    label: 'Saved',
                    badge: wishlistCount,
                  ),
                  _DockItem(
                    icon: Icons.shopping_bag_outlined,
                    selectedIcon: Icons.shopping_bag_rounded,
                    label: 'Cart',
                    badge: cartCount,
                  ),
                  const _DockItem(
                    icon: Icons.person_outline_rounded,
                    selectedIcon: Icons.person_rounded,
                    label: 'You',
                  ),
                ],
                onTap: controller.changePage,
              ),
      );
    });
  }

  NavigationRailDestination _destination({
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    int badge = 0,
    Color? badgeColor,
  }) {
    return NavigationRailDestination(
      icon: Badge(
        isLabelVisible: badge > 0,
        backgroundColor: badgeColor ?? AppColors.secondary,
        textColor: Colors.white,
        label: Text(badge > 99 ? '99+' : '$badge'),
        child: Icon(icon),
      ),
      selectedIcon: Badge(
        isLabelVisible: badge > 0,
        backgroundColor: badgeColor ?? AppColors.secondary,
        textColor: Colors.white,
        label: Text(badge > 99 ? '99+' : '$badge'),
        child: Icon(selectedIcon),
      ),
      label: Text(label),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.selectedIndex,
    required this.extended,
    required this.destinations,
    required this.onSelect,
  });

  final int selectedIndex;
  final bool extended;
  final List<NavigationRailDestination> destinations;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(right: BorderSide(color: palette.border)),
      ),
      child: NavigationRail(
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelect,
        extended: extended,
        minWidth: 76,
        minExtendedWidth: 224,
        backgroundColor: Colors.transparent,
        indicatorColor: palette.primarySoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        selectedIconTheme: const IconThemeData(
          color: AppColors.primary,
          size: 23,
        ),
        unselectedIconTheme: IconThemeData(color: palette.textSecondary, size: 23),
        selectedLabelTextStyle: texts.labelMedium?.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: texts.labelMedium?.copyWith(
          color: palette.textSecondary,
          fontWeight: FontWeight.w500,
        ),
        leading: Padding(
          padding: const EdgeInsets.fromLTRB(0, 16, 0, 14),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [AppColors.primaryLight, AppColors.primary]
                    : [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(13),
              boxShadow: AppShadows.card(Theme.of(context).brightness),
            ),
            child: const Icon(
              Icons.shopping_bag_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
        ),
        destinations: destinations,
      ),
    );
  }
}

class _FloatingDock extends StatelessWidget {
  const _FloatingDock({
    required this.index,
    required this.items,
    required this.onTap,
  });

  final int index;
  final List<_DockItem> items;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final brightness = Theme.of(context).brightness;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.xxl),
            border: Border.all(color: palette.border),
            boxShadow: AppShadows.floating(brightness),
          ),
          child: Row(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final selected = i == index;
              return Expanded(
                child: _DockButton(
                  item: item,
                  selected: selected,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onTap(i);
                  },
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  const _DockButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _DockItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: AnimatedContainer(
          duration: AppDurations.normal,
          curve: AppDurations.curve,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? palette.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Badge(
                isLabelVisible: (item.badge) > 0,
                backgroundColor: AppColors.secondary,
                textColor: Colors.white,
                label: Text(
                  (item.badge) > 99 ? '99+' : '${item.badge}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                child: AnimatedSwitcher(
                  duration: AppDurations.fast,
                  child: Icon(
                    selected ? item.selectedIcon : item.icon,
                    key: ValueKey(selected),
                    size: 23,
                    color: selected ? AppColors.primary : palette.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.primary : palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockItem {
  const _DockItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badge = 0,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badge;
}
