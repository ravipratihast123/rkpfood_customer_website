import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/profile_photo.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/category_model.dart';
import '../../../routes/app_routes.dart';
import '../../auth/auth_controller.dart';
import '../../cart/cart_controller.dart';
import '../../wishlist/wishlist_controller.dart';
import '../controllers/web_shell_controller.dart';
import 'web_theme.dart';

/// Website chrome: top announcement strip, white logo/search/actions header,
/// green category navigation bar, and fresh forest-green footer.
class WebShell extends StatelessWidget {
  const WebShell({super.key, required this.child});

  final Widget child;

  WebShellController? get _shell => Get.isRegistered<WebShellController>()
      ? Get.find<WebShellController>()
      : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WebColors.page,
      body: Column(
        children: [
          _WebHeader(shell: _shell),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  child,
                  const _WebFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static void openCategory(
    CategoryModel category, {
    SubcategoryModel? subcategory,
  }) {
    final shell = Get.isRegistered<WebShellController>()
        ? Get.find<WebShellController>()
        : null;
    if (shell != null) {
      shell.openCategory(category, subcategory: subcategory);
      return;
    }
    final query = <String, String>{
      'title': subcategory?.name ?? category.name ?? 'Products',
      if (category.id != null) 'categoryId': category.id!,
      if (subcategory?.id != null) 'subcategoryId': subcategory!.id!,
    }.entries
        .map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    Get.toNamed('/products?$query');
  }
}

class _AnnouncementBar extends StatelessWidget {
  const _AnnouncementBar({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final padding = WebBreakpoints.pagePadding(context, width);

    return Container(
      color: WebColors.greenDark,
      height: 32,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: padding),
            child: Row(
              mainAxisAlignment: compact
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.spaceBetween,
              children: [
                const _AnnouncementItem(
                  icon: Icons.local_shipping_outlined,
                  text: 'Free Delivery on Orders Above ₹500',
                ),
                if (!compact) ...const [
                  _AnnouncementItem(
                    icon: Icons.eco_outlined,
                    text: 'Fresh & Healthy Products',
                  ),
                  _AnnouncementItem(
                    icon: Icons.headset_mic_outlined,
                    text: '24/7 Customer Support',
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnnouncementItem extends StatelessWidget {
  const _AnnouncementItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white, size: 14),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _WebHeader extends StatelessWidget {
  const _WebHeader({this.shell});

  final WebShellController? shell;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 960;

    return Material(
      color: Colors.white,
      child: Column(
        children: [
          _AnnouncementBar(compact: compact),
          Container(
            color: Colors.white,
            padding: EdgeInsets.symmetric(
              horizontal: WebBreakpoints.pagePadding(context, width),
              vertical: compact ? 10 : 12,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1360),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _BrandMark(onTap: () => Get.offNamed(AppRoutes.webHome)),
                        if (!compact) ...[
                          const SizedBox(width: 28),
                          Expanded(child: _SearchBox(shell: shell)),
                          const SizedBox(width: 24),
                        ] else
                          const Spacer(),
                        _HeaderActions(compact: compact),
                      ],
                    ),
                    if (compact) ...[
                      const SizedBox(height: 10),
                      _SearchBox(shell: shell),
                    ],
                  ],
                ),
              ),
            ),
          ),
          _NavBar(shell: shell, compact: compact),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: WebColors.greenSoft,
                border: Border.all(
                  color: WebColors.green.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.eco_rounded,
                    color: WebColors.green,
                    size: 28,
                  ),
                  Positioned(
                    bottom: 8,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: WebColors.orange,
                      ),
                      child: const Icon(
                        Icons.apple_rounded,
                        color: Colors.white,
                        size: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      height: 1.05,
                    ),
                    children: [
                      TextSpan(
                        text: 'R.K. ',
                        style: TextStyle(color: WebColors.orange),
                      ),
                      TextSpan(
                        text: 'Fruit Store',
                        style: TextStyle(color: WebColors.greenDark),
                      ),
                    ],
                  ),
                ),
                const Text(
                  'Freshness at Your Doorstep',
                  style: TextStyle(
                    color: WebColors.muted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({this.shell});

  final WebShellController? shell;

  @override
  Widget build(BuildContext context) {
    final controller = shell?.searchController;
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFCEDACD)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) {
                if (shell != null) {
                  shell!.submitSearch(value);
                } else if (value.trim().isNotEmpty) {
                  Get.toNamed(
                    '/products?search=${Uri.encodeQueryComponent(value.trim())}',
                  );
                }
              },
              style: const TextStyle(fontSize: 14, color: WebColors.text),
              decoration: const InputDecoration(
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: 'Search for fruits, dry fruits, vegetables...',
                hintStyle: TextStyle(fontSize: 13.5, color: WebColors.muted),
                contentPadding: EdgeInsets.symmetric(vertical: 11),
              ),
            ),
          ),
          InkWell(
            onTap: () {
              final text = controller?.text.trim() ?? '';
              if (text.isNotEmpty) {
                shell?.submitSearch(text);
              }
            },
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(9),
            ),
            child: Container(
              width: 54,
              height: 44,
              decoration: const BoxDecoration(
                color: WebColors.green,
                borderRadius: BorderRadius.horizontal(
                  right: Radius.circular(9),
                ),
              ),
              child: const Icon(
                Icons.search_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderActions extends StatelessWidget {
  const _HeaderActions({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cart = Get.isRegistered<CartController>()
        ? Get.find<CartController>()
        : null;
    final auth = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>()
        : null;
    final wishlist = Get.isRegistered<WishlistController>()
        ? Get.find<WishlistController>()
        : null;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!compact && wishlist != null)
          Obx(() {
            final count = wishlist.wishlistItems.length;
            return _HeaderActionItem(
              icon: Icons.favorite_border_rounded,
              title: 'Wishlist',
              subtitle: '($count)',
              compact: compact,
              onTap: () => Get.toNamed(AppRoutes.wishlist),
            );
          }),
        if (cart != null)
          Obx(() {
            final count = cart.itemCount;
            final total = cart.cart.value?.totalAmount ?? 0;
            return InkWell(
              onTap: () => Get.toNamed(AppRoutes.cart),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        const Icon(
                          Icons.shopping_cart_outlined,
                          color: WebColors.text,
                          size: 26,
                        ),
                        if (count > 0)
                          Positioned(
                            top: -7,
                            right: -9,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1.5,
                              ),
                              decoration: const BoxDecoration(
                                color: WebColors.offerRed,
                                shape: BoxShape.circle,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 18,
                                minHeight: 18,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                count > 99 ? '99' : '$count',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (!compact) ...[
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Cart',
                            style: TextStyle(
                              color: WebColors.text,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              height: 1.15,
                            ),
                          ),
                          Text(
                            formatMoney(total),
                            style: const TextStyle(
                              color: WebColors.greenDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        if (auth != null)
          Obx(() {
            final user = auth.currentUser.value;
            final loggedIn = auth.canAccessWebsite && user != null;
            if (!loggedIn) {
              return _GuestAuthButtons(compact: compact);
            }
            return _AccountMenu(
              compact: compact,
              auth: auth,
              user: user,
            );
          })
        else
          _GuestAuthButtons(compact: compact),
      ],
    );
  }
}

class _GuestAuthButtons extends StatelessWidget {
  const _GuestAuthButtons({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: () => Get.toNamed(AppRoutes.login),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 36),
            ),
            child: const Text(
              'Login',
              style: TextStyle(
                color: WebColors.greenDark,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 4),
          OutlinedButton(
            onPressed: () => Get.toNamed(AppRoutes.register),
            style: OutlinedButton.styleFrom(
              foregroundColor: WebColors.greenDark,
              side: const BorderSide(color: WebColors.green),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 36),
            ),
            child: const Text(
              'Register',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(
          onPressed: () => Get.toNamed(AppRoutes.login),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            minimumSize: const Size(0, 36),
          ),
          child: const Text(
            'Login',
            style: TextStyle(
              color: WebColors.text,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(width: 6),
        FilledButton(
          onPressed: () => Get.toNamed(AppRoutes.register),
          style: FilledButton.styleFrom(
            backgroundColor: WebColors.green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            minimumSize: const Size(0, 38),
          ),
          child: const Text(
            'Register',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu({
    required this.compact,
    required this.auth,
    required this.user,
  });

  final bool compact;
  final AuthController auth;
  final UserModel user;

  Future<void> _handleAction(BuildContext context, String value) async {
    switch (value) {
      case 'profile':
        Get.toNamed(AppRoutes.account);
        break;
      case 'orders':
        Get.toNamed(AppRoutes.orders);
        break;
      case 'addresses':
        Get.toNamed(AppRoutes.address);
        break;
      case 'wishlist':
        Get.toNamed(AppRoutes.wishlist);
        break;
      case 'logout':
        final ok = await Get.dialog<bool>(
          AlertDialog(
            title: const Text('Logout'),
            content: const Text('Are you sure you want to logout?'),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Get.back(result: true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Logout'),
              ),
            ],
          ),
        );
        if (ok == true) await auth.logout();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = user.name?.trim() ?? '';
    final displayName = name.isNotEmpty ? name : 'Account';
    final firstName = name.isNotEmpty ? name.split(' ').first : 'Account';
    final photoUrl = resolveProfilePhotoUrl(user, auth.firebasePhotoUrl.value);
    final email = user.email?.trim() ?? '';

    return PopupMenuButton<String>(
      tooltip: 'Account menu',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      onSelected: (value) => _handleAction(context, value),
      itemBuilder: (context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          enabled: false,
          child: SizedBox(
            width: 230,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: WebColors.text,
                  ),
                ),
                if (email.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      email,
                      style: const TextStyle(
                        fontSize: 12,
                        color: WebColors.muted,
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
                const Text(
                  'Customer account',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: WebColors.green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'profile',
          child: _AccountMenuItem(
            icon: Icons.person_outline_rounded,
            label: 'My Profile',
          ),
        ),
        const PopupMenuItem<String>(
          value: 'orders',
          child: _AccountMenuItem(
            icon: Icons.receipt_long_outlined,
            label: 'My Orders',
          ),
        ),
        const PopupMenuItem<String>(
          value: 'addresses',
          child: _AccountMenuItem(
            icon: Icons.location_on_outlined,
            label: 'My Addresses',
          ),
        ),
        const PopupMenuItem<String>(
          value: 'wishlist',
          child: _AccountMenuItem(
            icon: Icons.favorite_border_rounded,
            label: 'Wishlist',
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'logout',
          child: _AccountMenuItem(
            icon: Icons.logout_rounded,
            label: 'Logout',
            color: WebColors.danger,
          ),
        ),
      ],
      child: compact
          ? _ProfileAvatar(name: displayName, photoUrl: photoUrl, size: 38)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ProfileAvatar(
                  name: displayName,
                  photoUrl: photoUrl,
                  size: 36,
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      firstName,
                      style: const TextStyle(
                        color: WebColors.text,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                    const Text(
                      'My Account',
                      style: TextStyle(
                        color: WebColors.muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: WebColors.muted,
                ),
              ],
            ),
    );
  }
}

class _AccountMenuItem extends StatelessWidget {
  const _AccountMenuItem({
    required this.icon,
    required this.label,
    this.color = WebColors.text,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.name,
    required this.photoUrl,
    this.size = 36,
  });

  final String name;
  final String photoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'C';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: WebColors.greenSoft,
        border: Border.all(
          color: WebColors.green.withValues(alpha: 0.35),
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: photoUrl.isEmpty
          ? Center(
              child: Text(
                initial,
                style: TextStyle(
                  fontSize: size * 0.38,
                  fontWeight: FontWeight.w800,
                  color: WebColors.green,
                ),
              ),
            )
          : Image.network(
              photoUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Center(
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: size * 0.38,
                    fontWeight: FontWeight.w800,
                    color: WebColors.green,
                  ),
                ),
              ),
            ),
    );
  }
}

class _HeaderActionItem extends StatelessWidget {
  const _HeaderActionItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: WebColors.text, size: compact ? 23 : 22),
            if (!compact) ...[
              const SizedBox(width: 7),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: WebColors.text,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: WebColors.muted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({this.shell, required this.compact});

  final WebShellController? shell;
  final bool compact;

  Widget _buildList(double padding, List<CategoryModel> dynamicCats) {
    return ListView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: padding),
      children: [
        _MegaMenuButton(shell: shell),
        const SizedBox(width: 6),
        _NavLink(
          icon: Icons.home_rounded,
          label: 'Home',
          onTap: () => Get.offNamed(AppRoutes.webHome),
        ),
        for (final cat in dynamicCats)
          _NavLink(
            label: cat.name ?? 'Category',
            onTap: () => WebShell.openCategory(cat),
          ),
        _NavLink(
          label: 'Offers',
          onTap: () => Get.toNamed(
            '/products?sort=-price&title=Special%20Offers',
          ),
        ),
        _NavLink(
          label: 'Orders',
          onTap: () => Get.toNamed(AppRoutes.orders),
        ),
        _NavLink(
          label: 'Support',
          onTap: () => Get.toNamed(AppRoutes.support),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final padding = WebBreakpoints.pagePadding(context, width);
    final controller = shell;

    return Container(
      color: WebColors.green,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: SizedBox(
            height: 46,
            child: controller == null
                ? _buildList(padding, const [])
                : Obx(() {
                    final dynamicCats =
                        controller.categories.toList().take(4).toList();
                    return _buildList(padding, dynamicCats);
                  }),
          ),
        ),
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink({
    required this.label,
    required this.onTap,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 17),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MegaMenuButton extends StatelessWidget {
  const _MegaMenuButton({this.shell});

  final WebShellController? shell;

  @override
  Widget build(BuildContext context) {
    final controller = shell;
    if (controller == null) return const SizedBox.shrink();

    return Obx(() {
      final categories = controller.categories.toList();
      return PopupMenuButton<String>(
        tooltip: 'All Categories',
        position: PopupMenuPosition.under,
        onSelected: (value) {
          final parts = value.split('|');
          if (parts.length < 3) return;
          final categoryId = parts[0];
          final subcategoryId = parts[1];
          final title = Uri.decodeQueryComponent(parts[2]);
          final query = <String, String>{
            'title': title,
            if (categoryId.isNotEmpty) 'categoryId': categoryId,
            if (subcategoryId.isNotEmpty) 'subcategoryId': subcategoryId,
          }.entries
              .map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}')
              .join('&');
          Get.toNamed('/products?$query');
        },
        itemBuilder: (context) {
          final items = <PopupMenuEntry<String>>[];
          if (categories.isEmpty) {
            items.add(
              const PopupMenuItem<String>(
                enabled: false,
                child: Text('No categories available'),
              ),
            );
          }
          for (final category in categories) {
            final id = category.id ?? '';
            final name = category.name ?? 'Category';
            items.add(
              PopupMenuItem<String>(
                value: '$id||${Uri.encodeQueryComponent(name)}',
                child: Row(
                  children: [
                    const Icon(
                      Icons.eco_outlined,
                      size: 18,
                      color: WebColors.green,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            );
            for (final sub in category.subcategories) {
              if (sub.id == null) continue;
              items.add(
                PopupMenuItem<String>(
                  value:
                      '$id|${sub.id}|${Uri.encodeQueryComponent(sub.name ?? '')}',
                  child: Padding(
                    padding: const EdgeInsets.only(left: 26),
                    child: Text(
                      sub.name ?? 'Subcategory',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
              );
            }
          }
          return items;
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          color: WebColors.greenDark,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.menu_rounded, size: 18, color: Colors.white),
              SizedBox(width: 8),
              Text(
                'All Categories',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: 4),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: Colors.white,
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _WebFooter extends StatelessWidget {
  const _WebFooter();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final padding = WebBreakpoints.pagePadding(context, width);
    final compact = width < 900;

    final shopLinks = <(String, VoidCallback)>[
      ('Home', () => Get.offNamed(AppRoutes.webHome)),
      ('All Products', () => Get.toNamed(AppRoutes.products)),
      ('Categories', () => Get.toNamed(AppRoutes.categories)),
      ('Special Offers', () => Get.toNamed('/products?sort=-price&title=Special%20Offers')),
    ];
    final accountLinks = <(String, VoidCallback)>[
      ('Login', () => Get.toNamed(AppRoutes.login)),
      ('Register', () => Get.toNamed(AppRoutes.register)),
      ('Wishlist', () => Get.toNamed(AppRoutes.wishlist)),
      ('My Orders', () => Get.toNamed(AppRoutes.orders)),
      ('Cart', () => Get.toNamed(AppRoutes.cart)),
    ];

    return Container(
      color: WebColors.greenDark,
      margin: const EdgeInsets.only(top: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: padding, vertical: 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (compact) ...[
                  const _FooterBrand(),
                  const SizedBox(height: 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _FooterLinks(title: 'Shop', links: shopLinks)),
                      Expanded(
                        child: _FooterLinks(title: 'Account', links: accountLinks),
                      ),
                    ],
                  ),
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(flex: 2, child: _FooterBrand()),
                      Expanded(
                        child: _FooterLinks(title: 'Shop', links: shopLinks),
                      ),
                      Expanded(
                        child: _FooterLinks(title: 'Account', links: accountLinks),
                      ),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _FooterTitle('Customer Support'),
                            SizedBox(height: 12),
                            Text(
                              'support@email.ravi.com',
                              style: TextStyle(
                                color: Color(0xFFE3F3E4),
                                fontSize: 13,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Freshness guaranteed. Pay securely via Razorpay, Wallet or Cash on Delivery.',
                              style: TextStyle(
                                color: Color(0xFFC3E4C5),
                                fontSize: 12.5,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 26),
                const Divider(color: Color(0xFF287C2D), height: 1),
                const SizedBox(height: 16),
                const Text(
                  '© 2027 R.K. Fruit Store / R.K.P Food Pvt Ltd. All rights reserved.',
                  style: TextStyle(color: Color(0xFFC3E4C5), fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FooterBrand extends StatelessWidget {
  const _FooterBrand();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.eco_rounded, color: WebColors.orange, size: 24),
            SizedBox(width: 8),
            Text(
              'R.K. Fruit Store',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        SizedBox(height: 10),
        Text(
          'Fresh fruits, vegetables, dry fruits and daily essentials delivered straight to your doorstep from verified sellers.',
          style: TextStyle(color: Color(0xFFC3E4C5), fontSize: 13, height: 1.55),
        ),
      ],
    );
  }
}

class _FooterTitle extends StatelessWidget {
  const _FooterTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _FooterLinks extends StatelessWidget {
  const _FooterLinks({required this.title, required this.links});

  final String title;
  final List<(String, VoidCallback)> links;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FooterTitle(title),
        const SizedBox(height: 12),
        for (final link in links)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: link.$2,
              child: Text(
                link.$1,
                style: const TextStyle(color: Color(0xFFE3F3E4), fontSize: 13),
              ),
            ),
          ),
      ],
    );
  }
}
