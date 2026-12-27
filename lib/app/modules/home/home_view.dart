import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/banner_model.dart';
import '../../data/models/product_model.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_search_field.dart';
import '../../widgets/product_card.dart';
import '../../widgets/section_header.dart';
import '../../core/utils/image_url.dart';
import '../../widgets/shimmer_loading.dart';
import 'home_controller.dart';
import '../compare/compare_controller.dart';
import '../../services/notification_service.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  void _openListing(String title, {String? sort, String? categoryId, String? brandId}) {
    Get.toNamed(
      AppRoutes.productListing,
      arguments: {
        'title': title,
        if (sort != null) 'sort': sort,
        if (categoryId != null) 'categoryId': categoryId,
        if (brandId != null) 'brandId': brandId,
      },
    );
  }

  Widget _constrainWidth(BuildContext context, Widget child) {
    final width = MediaQuery.of(context).size.width;
    if (width <= 1240) return child;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(AppRoutes.productChat),
        icon: const Icon(Icons.smart_toy_outlined),
        label: const Text('AI Assistant'),
      ),
      body: SafeArea(
        bottom: false,
        child: Obx(() {
          if (controller.isLoading.value) return const ShimmerHomeLoading();
          if (controller.hasError.value) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 40),
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.55,
                  child: AppErrorView(
                    message: controller.errorMessage.value,
                    onRetry: () => controller.loadHomeData(),
                  ),
                ),
              ],
            );
          }

          return RefreshIndicator(
            onRefresh: controller.onRefresh,
            color: AppColors.primary,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _buildHeroHeader(context),
                ),
                if (controller.hasPartialError.value)
                  SliverToBoxAdapter(
                    child: _constrainWidth(
                      context,
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                        child: InlineRetryBanner(
                          message:
                              'Some sections could not refresh. Pull down to try again.',
                          onRetry: controller.onRefresh,
                        ),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: _constrainWidth(context, _buildBanner()),
                ),
                SliverToBoxAdapter(
                  child: _constrainWidth(context, _buildCategories(context)),
                ),
                ..._buildProductSections(context),
                if (controller.featuredBrands.isNotEmpty)
                  SliverToBoxAdapter(
                    child: _constrainWidth(context, _buildBrands(context)),
                  ),
                if (controller.recentlyViewed.isNotEmpty)
                  SliverToBoxAdapter(
                    child: _constrainWidth(
                      context,
                      _rail(
                        context,
                        title: 'Recently viewed',
                        subtitle: 'Pick up where you left off',
                        products: controller.recentlyViewed,
                      ),
                    ),
                  ),
                if (controller.hasNoContent.value)
                  SliverToBoxAdapter(
                    child: _constrainWidth(context, _buildEmpty(context)),
                  )
                else
                  SliverToBoxAdapter(
                    child: _constrainWidth(context, _buildTrustStrip(context)),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 98)),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ─── Header & Quick Discovery ────────────────────────────────────────────

  Widget _buildHeroHeader(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.primarySoft.withValues(alpha: isDark ? 0.48 : 0.72),
            palette.background.withValues(alpha: 0.92),
            palette.background,
          ],
          stops: const [0.0, 0.72, 1.0],
        ),
      ),
      child: _constrainWidth(
        context,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopBar(context),
            _buildSearch(context),
            _buildQuickChips(context),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final palette = context.palette;
    final texts = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () async {
                await Get.toNamed(AppRoutes.address);
                controller.loadDeliveryAddress();
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: palette.surface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: palette.border),
                  boxShadow: AppColors.softShadow(Theme.of(context).brightness),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryLight],
                        ),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Deliver to',
                                style: texts.bodySmall?.copyWith(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 15,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                          Obx(
                            () => Text(
                              controller.deliveryLabel.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: texts.titleSmall?.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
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
          ),
          const SizedBox(width: 10),
          Obx(() {
            final count = Get.isRegistered<CompareController>()
                ? Get.find<CompareController>().selectedIds.length
                : 0;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _IconAction(
                    icon: Icons.compare_arrows_rounded,
                    onTap: () => Get.toNamed(AppRoutes.compare),
                  ),
                  if (count > 0)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
          Obx(() {
            final unread = Get.isRegistered<NotificationService>()
                ? Get.find<NotificationService>().unreadCount.value
                : 0;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _IconAction(
                    icon: Icons.notifications_none_rounded,
                    onTap: () {
                      if (Get.isRegistered<NotificationService>()) {
                        Get.find<NotificationService>().unreadCount.value = 0;
                      }
                      Get.toNamed(AppRoutes.notifications);
                    },
                  ),
                  if (unread > 0)
                    Positioned(
                      top: -3,
                      right: -3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.discount,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        constraints: const BoxConstraints(
                            minWidth: 16, minHeight: 16),
                        child: Text(
                          unread > 99 ? '99+' : '$unread',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
          _IconAction(
            icon: Icons.chat_bubble_outline_rounded,
            onTap: () => Get.toNamed(AppRoutes.productChat),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: AppSearchField(
        onTap: () => Get.toNamed(AppRoutes.search),
        hint: 'Search products, brands & categories...',
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: context.palette.primarySoft,
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Icon(Icons.tune_rounded,
              size: 16, color: AppColors.primary),
        ),
      ),
    );
  }

  Widget _buildQuickChips(BuildContext context) {
    final chips = [
      (
        label: 'Flash Deals',
        icon: Icons.bolt_rounded,
        color: AppColors.secondary,
        onTap: () => _openListing('Flash deals', sort: '-price'),
      ),
      (
        label: 'Trending',
        icon: Icons.local_fire_department_rounded,
        color: AppColors.discount,
        onTap: () => _openListing('Trending', sort: '-rating'),
      ),
      (
        label: 'New Arrivals',
        icon: Icons.auto_awesome_rounded,
        color: AppColors.primary,
        onTap: () => _openListing('New arrivals', sort: '-createdAt'),
      ),
      (
        label: 'Featured',
        icon: Icons.verified_rounded,
        color: AppColors.success,
        onTap: () => _openListing('Featured', sort: 'featured'),
      ),
      (
        label: 'Categories',
        icon: Icons.grid_view_rounded,
        color: AppColors.accent,
        onTap: () => Get.toNamed(AppRoutes.categories),
      ),
    ];

    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 2),
      child: SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: chips.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final item = chips[index];
            return Material(
              color: palette.surface,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: item.onTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: palette.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item.icon, size: 15, color: item.color),
                      const SizedBox(width: 6),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: palette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ─── Banner ──────────────────────────────────────────────────────────────

  Widget _buildBanner() {
    final validBanners =
        controller.banners.where((b) => b.hasValidImage).toList();
    if (validBanners.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: _PromoBannerCarousel(banners: validBanners),
      );
    }
    final products = controller.featuredProducts.isNotEmpty
        ? controller.featuredProducts.take(4).toList()
        : controller.popularProducts.take(4).toList();
    if (products.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: _BannerCarousel(products: products),
    );
  }

  // ─── Categories ──────────────────────────────────────────────────────────

  static ({IconData icon, Color color, Color tint}) _categoryStyleFor(
      String? name, bool isDark) {
    final lower = (name ?? '').toLowerCase();
    if (lower.contains('elect') ||
        lower.contains('phone') ||
        lower.contains('mobile') ||
        lower.contains('laptop') ||
        lower.contains('tech')) {
      return (
        icon: Icons.devices_other_rounded,
        color: AppColors.primary,
        tint: isDark ? const Color(0xFF1E2042) : const Color(0xFFEEF2FF),
      );
    }
    if (lower.contains('home') ||
        lower.contains('kitchen') ||
        lower.contains('furnit') ||
        lower.contains('decor')) {
      return (
        icon: Icons.chair_outlined,
        color: const Color(0xFF0D9488),
        tint: isDark ? const Color(0xFF132D2E) : const Color(0xFFF0FDFA),
      );
    }
    if (lower.contains('fashion') ||
        lower.contains('cloth') ||
        lower.contains('apparel') ||
        lower.contains('wear')) {
      return (
        icon: Icons.checkroom_rounded,
        color: AppColors.discount,
        tint: isDark ? const Color(0xFF341825) : const Color(0xFFFFF1F2),
      );
    }
    if (lower.contains('book') ||
        lower.contains('station') ||
        lower.contains('study')) {
      return (
        icon: Icons.menu_book_rounded,
        color: const Color(0xFFD97706),
        tint: isDark ? const Color(0xFF332714) : const Color(0xFFFFFBEB),
      );
    }
    if (lower.contains('health') ||
        lower.contains('beauty') ||
        lower.contains('skin') ||
        lower.contains('care')) {
      return (
        icon: Icons.spa_outlined,
        color: const Color(0xFF059669),
        tint: isDark ? const Color(0xFF132C22) : const Color(0xFFECFDF5),
      );
    }
    if (lower.contains('sport') ||
        lower.contains('fit') ||
        lower.contains('outdoor') ||
        lower.contains('gym')) {
      return (
        icon: Icons.sports_basketball_rounded,
        color: AppColors.secondary,
        tint: isDark ? const Color(0xFF342014) : const Color(0xFFFFF7ED),
      );
    }
    if (lower.contains('grocery') || lower.contains('food')) {
      return (
        icon: Icons.shopping_basket_outlined,
        color: AppColors.success,
        tint: isDark ? const Color(0xFF132C20) : const Color(0xFFF0FDF4),
      );
    }
    if (lower.contains('watch') ||
        lower.contains('jewel') ||
        lower.contains('access')) {
      return (
        icon: Icons.watch_outlined,
        color: const Color(0xFF0284C7),
        tint: isDark ? const Color(0xFF13283A) : const Color(0xFFF0F9FF),
      );
    }
    return (
      icon: Icons.grid_view_rounded,
      color: AppColors.primary,
      tint: isDark ? const Color(0xFF1F213B) : const Color(0xFFEEF2FF),
    );
  }

  Widget _buildCategories(BuildContext context) {
    if (controller.categories.isEmpty) return const SizedBox.shrink();
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Shop by category',
          subtitle: 'Explore essentials & top departments',
          onSeeAll: () => Get.toNamed(AppRoutes.categories),
        ),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: controller.categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final category = controller.categories[index];
              final image = displayImageUrl(category.image?.url);
              final style = _categoryStyleFor(category.name, isDark);

              return SizedBox(
                width: 74,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _openListing(
                    category.name ?? 'Products',
                    categoryId: category.id,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: image.isNotEmpty ? palette.surface : style.tint,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: image.isNotEmpty
                                ? palette.border
                                : style.color.withValues(alpha: 0.22),
                          ),
                          boxShadow: AppColors.softShadow(
                              Theme.of(context).brightness),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: image.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: image,
                                fit: BoxFit.cover,
                                memCacheWidth: 200,
                                placeholder: (_, __) => Center(
                                  child: Icon(style.icon,
                                      size: 26, color: style.color),
                                ),
                                errorWidget: (_, __, ___) => Center(
                                  child: Icon(style.icon,
                                      size: 26, color: style.color),
                                ),
                              )
                            : Center(
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: style.color.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Icon(
                                    style.icon,
                                    size: 22,
                                    color: style.color,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        category.name ?? '',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.18,
                          fontWeight: FontWeight.w600,
                          color: palette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ─── Product rails ───────────────────────────────────────────────────────

  List<Widget> _buildProductSections(BuildContext context) {
    final sections = <Widget>[];

    if (controller.dealProducts.isNotEmpty) {
      sections.add(
        SliverToBoxAdapter(
          child: _constrainWidth(
            context,
            _FlashDealsShowcase(
              products: controller.dealProducts.take(8).toList(),
              onSeeAll: () => _openListing('Flash deals', sort: '-price'),
            ),
          ),
        ),
      );
    }

    if (controller.featuredProducts.isNotEmpty) {
      sections.add(
        SliverToBoxAdapter(
          child: _constrainWidth(
            context,
            _rail(
              context,
              title: 'Featured picks',
              subtitle: 'Curated by our merchandising team',
              products: controller.featuredProducts,
              onSeeAll: () => _openListing('Featured', sort: 'featured'),
            ),
          ),
        ),
      );
    }

    if (controller.popularProducts.isNotEmpty) {
      sections.add(
        SliverToBoxAdapter(
          child: _constrainWidth(
            context,
            _rail(
              context,
              title: 'Trending now',
              subtitle: 'Top rated by shoppers like you',
              products: controller.popularProducts,
              onSeeAll: () => _openListing('Trending', sort: '-rating'),
            ),
          ),
        ),
      );
    }

    if (controller.newArrivals.isNotEmpty) {
      sections.add(
        SliverToBoxAdapter(
          child: _constrainWidth(
            context,
            _rail(
              context,
              title: 'New arrivals',
              subtitle: 'Fresh drops from verified sellers',
              products: controller.newArrivals,
              onSeeAll: () => _openListing('New arrivals', sort: '-createdAt'),
            ),
          ),
        ),
      );
    }

    return sections;
  }

  Widget _rail(
    BuildContext context, {
    required String title,
    required List<ProductModel> products,
    String? subtitle,
    VoidCallback? onSeeAll,
  }) {
    final width = MediaQuery.of(context).size.width;
    final useGrid = width >= 760;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title, subtitle: subtitle, onSeeAll: onSeeAll),
        if (useGrid)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length > 8 ? 8 : products.length,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 230,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.67,
              ),
              itemBuilder: (context, index) => ProductCard(
                product: products[index],
                heroEnabled: false,
              ),
            ),
          )
        else
          SizedBox(
            height: 278,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: products.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) => SizedBox(
                width: 170,
                child: ProductCard(
                  product: products[index],
                  heroEnabled: false,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBrands(BuildContext context) {
    final palette = context.palette;
    final brands = controller.featuredBrands;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Top brands',
          subtitle: 'Shop official multi-vendor storefronts',
        ),
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: brands.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final brand = brands[index];
              final label = (brand.name ?? '').trim();
              final initial = label.isNotEmpty ? label[0].toUpperCase() : 'B';

              return Material(
                color: palette.surface,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _openListing(
                    brand.name ?? 'Brand',
                    brandId: brand.id,
                  ),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: palette.border),
                      boxShadow:
                          AppColors.softShadow(Theme.of(context).brightness),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: palette.primarySoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            initial,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: palette.textHint,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTrustStrip(BuildContext context) {
    final palette = context.palette;
    final items = [
      (
        icon: Icons.verified_user_outlined,
        color: AppColors.primary,
        title: 'Verified Sellers',
        subtitle: 'Admin-reviewed catalog',
      ),
      (
        icon: Icons.receipt_long_outlined,
        color: AppColors.success,
        title: 'GST Invoices',
        subtitle: 'Instant PDF & email',
      ),
      (
        icon: Icons.shield_outlined,
        color: AppColors.secondary,
        title: 'Secure Pay',
        subtitle: 'Razorpay, Wallet & COD',
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 26, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: palette.border),
          boxShadow: AppColors.softShadow(Theme.of(context).brightness),
        ),
        child: Row(
          children: items.map((item) {
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: item.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(item.icon, size: 18, color: item.color),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: EmptyStateWidget(
        icon: Icons.storefront_outlined,
        title: 'No products available yet',
        subtitle: 'New products will appear here as soon as they are approved.',
        buttonText: 'Refresh',
        onPressed: controller.onRefresh,
      ),
    );
  }
}

// ─── Admin-managed promo banners ────────────────────────────────────────────

class _PromoBannerCarousel extends StatefulWidget {
  const _PromoBannerCarousel({required this.banners});

  final List<BannerModel> banners;

  @override
  State<_PromoBannerCarousel> createState() => _PromoBannerCarouselState();
}

class _PromoBannerCarouselState extends State<_PromoBannerCarousel> {
  PageController? _pageController;
  double _fraction = 0.92;
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: _fraction);
    _startAutoPlay();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final width = MediaQuery.sizeOf(context).width;
    final targetFraction = width < 640
        ? 0.92
        : width < 1024
            ? 0.72
            : 0.56;
    if ((targetFraction - _fraction).abs() > 0.01) {
      _fraction = targetFraction;
      _pageController?.dispose();
      _pageController = PageController(
        initialPage: _index,
        viewportFraction: _fraction,
      );
    }
  }

  @override
  void didUpdateWidget(covariant _PromoBannerCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIds = oldWidget.banners.map((b) => b.id).join(',');
    final newIds = widget.banners.map((b) => b.id).join(',');
    if (oldIds != newIds) {
      if (_index >= widget.banners.length) {
        _index = 0;
        if (_pageController?.hasClients == true) {
          _pageController!.jumpToPage(0);
        }
      }
      _startAutoPlay();
    }
  }

  void _startAutoPlay() {
    _timer?.cancel();
    if (widget.banners.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      final ctrl = _pageController;
      if (!mounted || ctrl == null || !ctrl.hasClients) return;
      final next = (_index + 1) % widget.banners.length;
      ctrl.animateToPage(
        next,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController?.dispose();
    super.dispose();
  }

  static String _displayTitle(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Featured Offers';
    if (trimmed == trimmed.toLowerCase()) {
      return trimmed
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
          .join(' ');
    }
    return trimmed;
  }

  /// Opens the admin-configured destination for the banner.
  Future<void> _openBanner(BannerModel banner) async {
    final id = banner.targetId;
    if (id != null && id.isNotEmpty) {
      switch (banner.targetType) {
        case 'product':
          Get.toNamed(AppRoutes.productDetail,
              arguments: {'productId': id}, parameters: {'productId': id});
          return;
        case 'category':
          Get.toNamed(AppRoutes.productListing,
              arguments: {'title': banner.title, 'categoryId': id});
          return;
        case 'brand':
          Get.toNamed(AppRoutes.productListing,
              arguments: {'title': banner.title, 'brandId': id});
          return;
        case 'seller':
          Get.toNamed(AppRoutes.productListing,
              arguments: {'title': banner.title, 'sellerId': id});
          return;
      }
    }
    final link = banner.destinationUrl;
    if (link == null || link.isEmpty) return;
    final uri = Uri.tryParse(link);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Ignore launch failures (no browser available).
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = screenWidth < 640;
    final bannerHeight = compact ? 198.0 : 254.0;
    final ctrl = _pageController;
    if (ctrl == null) return const SizedBox.shrink();

    return Column(
      children: [
        SizedBox(
          height: bannerHeight,
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is ScrollStartNotification &&
                  notification.dragDetails != null) {
                _timer?.cancel();
              } else if (notification is ScrollEndNotification) {
                _startAutoPlay();
              }
              return false;
            },
            child: PageView.builder(
              controller: ctrl,
              itemCount: widget.banners.length,
              onPageChanged: (value) => setState(() => _index = value),
              padEnds: false,
              itemBuilder: (context, index) {
                final banner = widget.banners[index];
                final title = _displayTitle(banner.title);
                final cta = banner.ctaText.trim().isNotEmpty
                    ? banner.ctaText.trim()
                    : 'Shop now';

                return Padding(
                  padding: EdgeInsets.only(
                    left: index == 0 ? 16 : 6,
                    right: index == widget.banners.length - 1 ? 16 : 6,
                  ),
                  child: Semantics(
                    button: true,
                    label: title,
                    child: GestureDetector(
                      onTap: () => _openBanner(banner),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          color: palette.surfaceAlt,
                          boxShadow:
                              AppColors.softShadow(Theme.of(context).brightness),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CachedNetworkImage(
                              imageUrl: banner.imageForWidth(screenWidth),
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: bannerHeight,
                              memCacheWidth: compact ? 800 : 1400,
                              placeholder: (_, __) => SizedBox(
                                width: double.infinity,
                                height: bannerHeight,
                                child: Shimmer.fromColors(
                                  baseColor: palette.surfaceAlt,
                                  highlightColor: palette.surface,
                                  child: Container(color: palette.surfaceAlt),
                                ),
                              ),
                              errorWidget: (_, __, ___) => Container(
                                color: palette.surfaceAlt,
                                alignment: Alignment.center,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.image_not_supported_outlined,
                                        color: palette.textHint, size: 32),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Banner image unavailable',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: palette.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topRight,
                                      end: Alignment.bottomLeft,
                                      stops: const [0.0, 0.48, 1.0],
                                      colors: [
                                        Colors.black.withValues(alpha: 0.08),
                                        Colors.black.withValues(alpha: 0.34),
                                        Colors.black.withValues(alpha: 0.78),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 14,
                              left: 16,
                              right: 16,
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4.5),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.42),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color:
                                            Colors.white.withValues(alpha: 0.28),
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.local_offer_rounded,
                                            size: 11, color: Colors.white),
                                        SizedBox(width: 5),
                                        Text(
                                          'FEATURED OFFER',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.7,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  if (widget.banners.length > 1)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3.5),
                                      decoration: BoxDecoration(
                                        color:
                                            Colors.black.withValues(alpha: 0.45),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${index + 1}/${widget.banners.length}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Positioned(
                              left: 16,
                              right: 16,
                              bottom: 16,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      height: 1.15,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                      shadows: [
                                        Shadow(
                                            color: Colors.black54,
                                            blurRadius: 8)
                                      ],
                                    ),
                                  ),
                                  if (banner.subtitle.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      banner.subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        shadows: [
                                          Shadow(
                                              color: Colors.black54,
                                              blurRadius: 4)
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          cta,
                                          style: const TextStyle(
                                            color: Color(0xFF0F172A),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        const Icon(
                                            Icons.arrow_forward_rounded,
                                            size: 14,
                                            color: AppColors.primary),
                                      ],
                                    ),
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
              },
            ),
          ),
        ),
        if (widget.banners.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.banners.length, (index) {
              final active = index == _index;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                height: 5,
                width: active ? 22 : 5,
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.primary
                      : context.palette.surfaceSunken,
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

// ─── Banner carousel ────────────────────────────────────────────────────────

class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel({required this.products});

  final List<ProductModel> products;

  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  final PageController _pageController =
      PageController(viewportFraction: 0.92);
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _timer?.cancel();
    if (widget.products.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final next = (_index + 1) % widget.products.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 196,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.products.length,
            onPageChanged: (value) => setState(() => _index = value),
            padEnds: false,
            itemBuilder: (context, index) {
              final product = widget.products[index];
              return Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? 16 : 6,
                  right: index == widget.products.length - 1 ? 16 : 6,
                ),
                child: _BannerItem(product: product),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.products.length, (index) {
            final active = index == _index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 5,
              width: active ? 20 : 5,
              decoration: BoxDecoration(
                color: active
                    ? AppColors.primary
                    : context.palette.surfaceSunken,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _BannerItem extends StatelessWidget {
  const _BannerItem({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.toNamed(
        AppRoutes.productDetail,
        arguments: {'productId': product.id},
        parameters: product.id == null ? null : {'productId': product.id!},
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: context.palette.surfaceAlt,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (product.mainImage.isNotEmpty)
              CachedNetworkImage(
                imageUrl: product.mainImage,
                fit: BoxFit.cover,
                memCacheWidth: 900,
                placeholder: (_, __) => Container(
                  color: context.palette.surfaceAlt,
                ),
                errorWidget: (_, __, ___) => Container(
                  color: context.palette.surfaceAlt,
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [
                    Colors.black.withValues(alpha: 0.06),
                    Colors.black.withValues(alpha: 0.68),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                      ),
                    ),
                    child: const Text(
                      'FEATURED',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: 190,
                    child: Text(
                      product.name ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        formatMoney(product.price),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (product.hasDiscount) ...[
                        const SizedBox(width: 8),
                        Text(
                          formatMoney(product.compareAtPrice ?? 0),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 12,
                            decoration: TextDecoration.lineThrough,
                            decorationColor:
                                Colors.white.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Shop now',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_forward_rounded,
                            size: 14, color: Color(0xFF0F172A)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Deal showcase ──────────────────────────────────────────────────────────

class _FlashDealsShowcase extends StatelessWidget {
  const _FlashDealsShowcase({
    required this.products,
    required this.onSeeAll,
  });

  final List<ProductModel> products;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
      child: Container(
        padding: const EdgeInsets.only(top: 16, bottom: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    const Color(0xFF1E1B3A),
                    const Color(0xFF28192E),
                  ]
                : [
                    const Color(0xFFFFF3EE),
                    const Color(0xFFEEF2FF),
                  ],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isDark
                ? AppColors.primary.withValues(alpha: 0.25)
                : AppColors.secondary.withValues(alpha: 0.18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 14, 14),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.discount, AppColors.secondary],
                      ),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.bolt_rounded,
                        color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Flash deals',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontSize: 17),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.discount.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${products.length} offers',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.discount,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Biggest price drops right now',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: onSeeAll,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'See all',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? AppColors.primaryLight
                                    : AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 13,
                              color: isDark
                                  ? AppColors.primaryLight
                                  : AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 244,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: products.length,
                separatorBuilder: (_, __) => const SizedBox(width: 11),
                itemBuilder: (context, index) {
                  final product = products[index];
                  final compareAt = product.compareAtPrice ?? 0;
                  final savings = compareAt > product.price
                      ? (compareAt - product.price)
                      : 0.0;

                  return GestureDetector(
                    onTap: () => Get.toNamed(
                      AppRoutes.productDetail,
                      arguments: {'productId': product.id},
                      parameters: product.id == null
                          ? null
                          : {'productId': product.id!},
                    ),
                    child: Container(
                      width: 156,
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: palette.border),
                        boxShadow: AppColors.softShadow(
                            Theme.of(context).brightness),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (product.mainImage.isNotEmpty)
                                  CachedNetworkImage(
                                    imageUrl: product.mainImage,
                                    fit: BoxFit.cover,
                                    memCacheWidth: 360,
                                    placeholder: (_, __) => Container(
                                      color: palette.surfaceAlt,
                                    ),
                                    errorWidget: (_, __, ___) => Container(
                                      color: palette.surfaceAlt,
                                      child: Icon(
                                        Icons.image_not_supported_outlined,
                                        color: palette.textHint,
                                      ),
                                    ),
                                  )
                                else
                                  Container(color: palette.surfaceAlt),
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3.5),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          AppColors.discount,
                                          AppColors.secondary,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '-${product.discountPercentage}%',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      formatMoney(product.price),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: palette.textPrimary,
                                      ),
                                    ),
                                    if (compareAt > product.price) ...[
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          formatMoney(compareAt),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: palette.textHint,
                                            decoration:
                                                TextDecoration.lineThrough,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                if (savings >= 1) ...[
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: palette.successSoft,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Save ${formatMoney(savings)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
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
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: palette.border),
            boxShadow: AppColors.softShadow(Theme.of(context).brightness),
          ),
          child: Icon(icon, size: 20, color: palette.textPrimary),
        ),
      ),
    );
  }
}
