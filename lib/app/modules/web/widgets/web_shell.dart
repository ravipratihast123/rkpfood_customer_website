import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/category_model.dart';
import '../../../routes/app_routes.dart';
import '../../auth/auth_controller.dart';
import '../../cart/cart_controller.dart';
import '../controllers/web_shell_controller.dart';
import 'web_theme.dart';

/// Website chrome: top bar with search, category mega menu, nav links and
/// footer. Wraps every Flutter Web page.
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

class _WebHeader extends StatelessWidget {
  const _WebHeader({this.shell});

  final WebShellController? shell;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 1024;

    return Material(
      color: WebColors.navy,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: WebBreakpoints.pagePadding(context, width),
              vertical: 12,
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
                          const SizedBox(width: 24),
                          Expanded(child: _SearchBox(shell: shell)),
                        ],
                        const SizedBox(width: 16),
                        if (!compact) const _HeaderActions(),
                        if (compact) const Spacer(),
                        if (compact) const _HeaderActions(compact: true),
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
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [WebColors.amber, Color(0xFFEA580C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.shopping_basket_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'R.K.P Food',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    height: 1.05,
                  ),
                ),
                Text(
                  'GROCERIES & MORE',
                  style: TextStyle(
                    color: Color(0xFFFCD34D),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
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
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          const Icon(Icons.search_rounded, color: WebColors.muted, size: 20),
          const SizedBox(width: 8),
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
                hintText: 'Search products, brands and categories',
                hintStyle: TextStyle(fontSize: 14, color: WebColors.muted),
                contentPadding: EdgeInsets.symmetric(vertical: 10),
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
              width: 52,
              height: 42,
              decoration: const BoxDecoration(
                color: WebColors.amber,
                borderRadius: BorderRadius.horizontal(
                  right: Radius.circular(9),
                ),
              ),
              child: const Icon(
                Icons.search_rounded,
                color: WebColors.navy,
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

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (auth != null)
          Obx(() {
            final user = auth.currentUser.value;
            final loggedIn = auth.isLoggedIn && user != null;
            final name = user?.name?.trim() ?? '';
            final firstName =
                name.isNotEmpty ? name.split(' ').first : 'Account';
            return _HeaderLink(
              icon: Icons.person_outline_rounded,
              title: loggedIn ? firstName : 'Sign in',
              subtitle: loggedIn ? 'My account' : 'Account',
              compact: compact,
              onTap: () => Get.toNamed(
                loggedIn ? AppRoutes.account : AppRoutes.login,
              ),
            );
          }),
        _HeaderLink(
          icon: Icons.receipt_long_outlined,
          title: 'Orders',
          subtitle: 'Returns',
          compact: compact,
          onTap: () => Get.toNamed(AppRoutes.orders),
        ),
        if (cart != null)
          Obx(() {
            final count = cart.itemCount;
            return InkWell(
              onTap: () => Get.toNamed(AppRoutes.cart),
              borderRadius: BorderRadius.circular(8),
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
                          color: Colors.white,
                          size: 28,
                        ),
                        if (count > 0)
                          Positioned(
                            top: -8,
                            right: -10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: WebColors.amber,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                count > 99 ? '99+' : '$count',
                                style: const TextStyle(
                                  color: WebColors.navy,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (!compact) ...[
                      const SizedBox(width: 8),
                      const Text(
                        'Cart',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _HeaderLink extends StatelessWidget {
  const _HeaderLink({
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
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: compact ? 26 : 22),
            if (!compact) ...[
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 10.5,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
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

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final padding = WebBreakpoints.pagePadding(context, width);

    return Container(
      color: WebColors.navySoft,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: padding),
              children: [
                _MegaMenuButton(shell: shell),
                _NavLink(
                  label: 'Home',
                  onTap: () => Get.offNamed(AppRoutes.webHome),
                ),
                _NavLink(
                  label: 'All Products',
                  onTap: () => Get.toNamed(AppRoutes.products),
                ),
                _NavLink(
                  label: 'Categories',
                  onTap: () => Get.toNamed(AppRoutes.categories),
                ),
                _NavLink(
                  label: 'Best Deals',
                  onTap: () => Get.toNamed(
                    '/products?sort=-price&title=Best%20Deals',
                  ),
                ),
                _NavLink(
                  label: 'New Arrivals',
                  onTap: () => Get.toNamed(
                    '/products?sort=-createdAt&title=New%20Arrivals',
                  ),
                ),
                _NavLink(
                  label: 'Top Rated',
                  onTap: () => Get.toNamed(
                    '/products?sort=-rating&title=Top%20Rated',
                  ),
                ),
                if (!compact)
                  const _NavLink(
                    label: 'GST Invoices | Verified Sellers',
                    onTap: null,
                    muted: true,
                  ),
              ],
            ),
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
    this.muted = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          label,
          style: TextStyle(
            color: muted ? const Color(0xFF94A3B8) : Colors.white,
            fontSize: 13,
            fontWeight: muted ? FontWeight.w500 : FontWeight.w600,
          ),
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
      final categories = controller.categories;
      if (controller.isLoadingCategories.value && categories.isEmpty) {
        return const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Center(
            child: SizedBox(
              width: 90,
              child: WebSkeleton(height: 12, radius: 4),
            ),
          ),
        );
      }
      return PopupMenuButton<String>(
        tooltip: 'Shop by category',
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
                      Icons.category_outlined,
                      size: 18,
                      color: WebColors.indigo,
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
          color: WebColors.amber,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.menu_rounded, size: 18, color: WebColors.navy),
              SizedBox(width: 6),
              Text(
                'All Categories',
                style: TextStyle(
                  color: WebColors.navy,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(width: 2),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: WebColors.navy,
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
      ('Best Deals', () => Get.toNamed('/products?sort=-price&title=Best%20Deals')),
    ];
    final accountLinks = <(String, VoidCallback)>[
      ('Sign in', () => Get.toNamed(AppRoutes.login)),
      ('Create account', () => Get.toNamed(AppRoutes.register)),
      ('My account', () => Get.toNamed(AppRoutes.account)),
      ('My orders', () => Get.toNamed(AppRoutes.orders)),
      ('Cart', () => Get.toNamed(AppRoutes.cart)),
    ];

    return Container(
      color: WebColors.navy,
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
                            _FooterTitle('Help'),
                            SizedBox(height: 12),
                            Text(
                              'support@email.ravi.com',
                              style: TextStyle(
                                color: Color(0xFFCBD5E1),
                                fontSize: 13,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Secure payments with Razorpay, Wallet and Cash on Delivery.',
                              style: TextStyle(
                                color: Color(0xFF94A3B8),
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
                const Divider(color: Color(0xFF25344D), height: 1),
                const SizedBox(height: 16),
                const Text(
                  '© 2026 R.K.P Food Pvt Ltd. All rights reserved.',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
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
            Icon(Icons.shopping_basket_rounded, color: WebColors.amber, size: 24),
            SizedBox(width: 8),
            Text(
              'R.K.P Food',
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
          'Your everyday online store for groceries, snacks, beverages and home essentials from verified sellers.',
          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13, height: 1.55),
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
                style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13),
              ),
            ),
          ),
      ],
    );
  }
}
