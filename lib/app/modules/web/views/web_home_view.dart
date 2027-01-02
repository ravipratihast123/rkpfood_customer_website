import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/responsive/responsive.dart';
import '../../../data/models/banner_model.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../routes/app_routes.dart';
import '../../home/home_controller.dart';
import '../widgets/web_product_card.dart';
import '../widgets/web_shell.dart';
import '../widgets/web_theme.dart';

const String _kHeroBannerAsset = 'assets/images/banners/fresh_hero_banner.jpg';
const String _kDryFruitsPromoAsset = 'assets/images/banners/dry_fruits_promo.jpg';

/// Desktop / tablet storefront home page inspired by the R.K. Fruit Store
/// fresh green & orange grocery design. Uses 100% real backend API data for
/// banners, categories, and products.
class WebHomeView extends GetView<HomeController> {
  const WebHomeView({super.key});

  void _openBanner(BannerModel banner) {
    final id = banner.targetId;
    if (id != null && id.isNotEmpty) {
      final title = Uri.encodeQueryComponent(banner.title);
      switch (banner.targetType) {
        case 'product':
          Get.toNamed('/product/$id', arguments: {'productId': id});
          return;
        case 'category':
          Get.toNamed('/products?categoryId=$id&title=$title');
          return;
        case 'brand':
          Get.toNamed('/products?brandId=$id&title=$title');
          return;
        case 'seller':
          Get.toNamed('/products?sellerId=$id&title=$title');
          return;
      }
    }
    final link = banner.destinationUrl;
    if (link == null || link.isEmpty) return;
    final uri = Uri.tryParse(link);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https')) return;
    launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _openDryFruitsPromo() {
    final dryMatch = controller.categories.firstWhereOrNull(
      (c) => (c.name ?? '').toLowerCase().contains('dry') ||
          (c.name ?? '').toLowerCase().contains('nut'),
    );
    if (dryMatch != null) {
      WebShell.openCategory(dryMatch);
      return;
    }
    Get.toNamed('/products?title=Premium%20Dry%20Fruits');
  }

  @override
  Widget build(BuildContext context) {
    return WebShell(
      child: Obx(() {
        if (controller.isLoading.value) return const _HomeSkeleton();

        if (controller.hasError.value) {
          return WebContainer(
            child: WebErrorState(
              message: controller.errorMessage.value.isEmpty
                  ? 'Failed to load home data. Please try again.'
                  : controller.errorMessage.value,
              onRetry: () => controller.loadHomeData(),
            ),
          );
        }

        final banners =
            controller.banners.where((b) => b.hasValidImage).toList();

        // Choose real products for the hero "Popular Products" showcase.
        final popularList = controller.popularProducts.isNotEmpty
            ? controller.popularProducts
            : controller.featuredProducts.isNotEmpty
                ? controller.featuredProducts
                : controller.newArrivals.isNotEmpty
                    ? controller.newArrivals
                    : controller.dealProducts;

        final sidePad = WebBreakpoints.pagePadding(
          context,
          MediaQuery.sizeOf(context).width,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (controller.hasPartialError.value)
              WebContainer(
                padding: EdgeInsets.fromLTRB(sidePad, 12, sidePad, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: WebColors.amberSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: WebColors.orange.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: WebColors.orange,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Some sections could not refresh. Please try again.',
                          style: TextStyle(fontSize: 13, color: WebColors.text),
                        ),
                      ),
                      TextButton(
                        onPressed: controller.onRefresh,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            _HeroArea(
              banners: banners,
              onOpenBanner: _openBanner,
            ),
            if (controller.categories.isNotEmpty)
              WebContainer(
                padding: EdgeInsets.fromLTRB(sidePad, 22, sidePad, 10),
                child: _CategoryCircleStrip(categories: controller.categories),
              ),
            WebContainer(
              padding: EdgeInsets.symmetric(horizontal: sidePad, vertical: 14),
              child: const _TrustStrip(),
            ),
            if (popularList.isNotEmpty)
              WebContainer(
                padding: EdgeInsets.symmetric(horizontal: sidePad, vertical: 14),
                child: _PopularWithPromoSection(
                  products: popularList,
                  onPromoTap: _openDryFruitsPromo,
                ),
              ),
            if (controller.dealProducts.isNotEmpty)
              WebContainer(
                padding: EdgeInsets.symmetric(horizontal: sidePad, vertical: 14),
                child: _ProductSection(
                  icon: Icons.local_offer_rounded,
                  title: 'Flash Deals',
                  subtitle: 'Biggest savings available right now',
                  products: controller.dealProducts,
                  actionLabel: 'See All Deals',
                  onAction: () => Get.toNamed(
                    '/products?sort=-price&title=Best%20Deals',
                  ),
                ),
              ),
            if (controller.featuredProducts.isNotEmpty)
              WebContainer(
                padding: EdgeInsets.symmetric(horizontal: sidePad, vertical: 14),
                child: _ProductSection(
                  icon: Icons.verified_rounded,
                  title: 'Featured Picks',
                  subtitle: 'Hand-picked fresh selections',
                  products: controller.featuredProducts,
                  actionLabel: 'View All Products',
                  onAction: () => Get.toNamed(
                    '/products?sort=featured&title=Featured',
                  ),
                ),
              ),
            if (controller.newArrivals.isNotEmpty)
              WebContainer(
                padding: EdgeInsets.symmetric(horizontal: sidePad, vertical: 14),
                child: _ProductSection(
                  icon: Icons.eco_rounded,
                  title: 'Fresh Arrivals',
                  subtitle: 'Newly added from verified sellers',
                  products: controller.newArrivals,
                  actionLabel: 'View All Products',
                  onAction: () => Get.toNamed(
                    '/products?sort=-createdAt&title=New%20Arrivals',
                  ),
                ),
              ),
            if (controller.recentlyViewed.isNotEmpty)
              WebContainer(
                padding: EdgeInsets.symmetric(horizontal: sidePad, vertical: 14),
                child: _ProductSection(
                  icon: Icons.history_rounded,
                  title: 'Recently Viewed',
                  subtitle: 'Pick up where you left off',
                  products: controller.recentlyViewed,
                ),
              ),
            if (controller.hasNoContent.value)
              WebContainer(
                child: WebEmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'No products available yet',
                  subtitle:
                      'New products will appear here as soon as they are approved.',
                  actionLabel: 'Refresh',
                  onAction: controller.onRefresh,
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _HeroArea extends StatelessWidget {
  const _HeroArea({required this.banners, required this.onOpenBanner});

  final List<BannerModel> banners;
  final void Function(BannerModel) onOpenBanner;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final padding = WebBreakpoints.pagePadding(context, width);
    return WebContainer(
      padding: EdgeInsets.fromLTRB(padding, 18, padding, 6),
      child: banners.isEmpty
          ? const _FreshProduceHero()
          : _WebBannerCarousel(banners: banners, onOpen: onOpenBanner),
    );
  }
}

class _FreshProduceHero extends StatelessWidget {
  const _FreshProduceHero();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 760;
    final height = Responsive.pick<double>(
      context,
      mobile: 240,
      tablet: 290,
      desktop: 350,
      largeDesktop: 380,
    );

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: const Color(0xFFF3F8EC),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF142415).withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            _kHeroBannerAsset,
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
            errorBuilder: (_, __, ___) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFF2F9EE), Color(0xFFD7EDD0)],
                ),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Colors.white.withValues(alpha: compact ? 0.90 : 0.86),
                  Colors.white.withValues(alpha: compact ? 0.55 : 0.42),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.42, 0.72],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 22 : 44,
              vertical: compact ? 20 : 28,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: compact ? 28 : 48,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      letterSpacing: -0.9,
                    ),
                    children: const [
                      TextSpan(
                        text: 'Fresh ',
                        style: TextStyle(color: WebColors.greenDark),
                      ),
                      TextSpan(
                        text: 'Fruits &\n',
                        style: TextStyle(color: WebColors.orange),
                      ),
                      TextSpan(
                        text: 'Vegetables',
                        style: TextStyle(color: WebColors.greenDark),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 8 : 12),
                Text(
                  'Healthy Life... Happy Life...',
                  style: TextStyle(
                    fontSize: compact ? 14 : 22,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1F3320),
                  ),
                ),
                SizedBox(height: compact ? 14 : 22),
                FilledButton(
                  onPressed: () => Get.toNamed(AppRoutes.products),
                  style: FilledButton.styleFrom(
                    backgroundColor: WebColors.greenDark,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 20 : 28,
                      vertical: compact ? 12 : 16,
                    ),
                    shape: const StadiumBorder(),
                    textStyle: TextStyle(
                      fontSize: compact ? 13.5 : 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Shop Now'),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!compact)
            Positioned(
              right: 28,
              top: 26,
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: WebColors.greenDark,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.75),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Text(
                  '100%\nNatural\n& Fresh',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WebBannerCarousel extends StatefulWidget {
  const _WebBannerCarousel({required this.banners, required this.onOpen});

  final List<BannerModel> banners;
  final void Function(BannerModel) onOpen;

  @override
  State<_WebBannerCarousel> createState() => _WebBannerCarouselState();
}

class _WebBannerCarouselState extends State<_WebBannerCarousel> {
  late final PageController _pageController;
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.banners.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final next = (_index + 1) % widget.banners.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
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
    final height = Responsive.pick<double>(
      context,
      mobile: 230,
      tablet: 280,
      desktop: 340,
      largeDesktop: 370,
    );

    return Column(
      children: [
        SizedBox(
          height: height,
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                itemCount: widget.banners.length,
                onPageChanged: (value) {
                  setState(() => _index = value);
                  _startTimer();
                },
                itemBuilder: (context, index) {
                  final banner = widget.banners[index];
                  return _BannerSlide(
                    banner: banner,
                    onTap: () => widget.onOpen(banner),
                  );
                },
              ),
              if (widget.banners.length > 1) ...[
                Positioned(
                  left: 12,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _ArrowButton(
                      icon: Icons.chevron_left_rounded,
                      onTap: () {
                        final prev = (_index - 1 + widget.banners.length) %
                            widget.banners.length;
                        _pageController.animateToPage(
                          prev,
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOut,
                        );
                      },
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _ArrowButton(
                      icon: Icons.chevron_right_rounded,
                      onTap: () {
                        final next = (_index + 1) % widget.banners.length;
                        _pageController.animateToPage(
                          next,
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOut,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (widget.banners.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              widget.banners.length,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _index
                      ? WebColors.green
                      : const Color(0xFFCBD5CB),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _BannerSlide extends StatelessWidget {
  const _BannerSlide({required this.banner, required this.onTap});

  final BannerModel banner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = banner.title.trim().isEmpty ? 'Fresh Daily Offers' : banner.title;
    final cta = banner.ctaText.trim().isEmpty ? 'Shop Now' : banner.ctaText.trim();
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: WebColors.greenDark,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: banner.imageForWidth(MediaQuery.sizeOf(context).width),
                fit: BoxFit.cover,
                memCacheWidth: 1600,
                placeholder: (_, __) => Image.asset(
                  _kHeroBannerAsset,
                  fit: BoxFit.cover,
                ),
                errorWidget: (_, __, ___) => Image.asset(
                  _kHeroBannerAsset,
                  fit: BoxFit.cover,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      const Color(0xFF0A3D0E).withValues(alpha: 0.78),
                      const Color(0xFF0A3D0E).withValues(alpha: 0.30),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 36,
                right: 36,
                top: 0,
                bottom: 0,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: WebColors.orange,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '100% FRESH & NATURAL',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ),
                    if (banner.subtitle.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Text(
                          banner.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFEAF6EB),
                            fontSize: 15,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: WebColors.green,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            cta,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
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
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 26, color: WebColors.greenDark),
        ),
      ),
    );
  }
}

class _CategoryCircleStrip extends StatelessWidget {
  const _CategoryCircleStrip({required this.categories});

  final List<CategoryModel> categories;

  static IconData _fallbackIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('fruit')) return Icons.apple_rounded;
    if (lower.contains('veg')) return Icons.grass_rounded;
    if (lower.contains('dry') || lower.contains('nut')) return Icons.spa_rounded;
    if (lower.contains('dairy') || lower.contains('milk')) return Icons.egg_outlined;
    if (lower.contains('snack')) return Icons.cookie_outlined;
    if (lower.contains('bev') || lower.contains('drink')) return Icons.local_cafe_outlined;
    if (lower.contains('bakery') || lower.contains('cake')) return Icons.bakery_dining_outlined;
    if (lower.contains('spice')) return Icons.local_florist_outlined;
    return Icons.eco_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final visible = categories.take(7).toList();
    return SizedBox(
      height: 124,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: visible.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 22),
        itemBuilder: (context, index) {
          if (index == visible.length) {
            return _CircleCategoryTile(
              label: 'Special\nOffers',
              onTap: () => Get.toNamed(
                '/products?sort=-price&title=Special%20Offers',
              ),
              child: const Icon(
                Icons.local_offer_rounded,
                size: 38,
                color: WebColors.offerRed,
              ),
            );
          }

          final category = visible[index];
          final image = category.image?.url ?? '';
          final name = category.name ?? 'Category';

          return _CircleCategoryTile(
            label: name,
            onTap: () => WebShell.openCategory(category),
            child: image.isNotEmpty
                ? Padding(
                    padding: const EdgeInsets.all(10),
                    child: CachedNetworkImage(
                      imageUrl: image,
                      fit: BoxFit.contain,
                      memCacheWidth: 200,
                      errorWidget: (_, __, ___) => Icon(
                        _fallbackIcon(name),
                        size: 36,
                        color: WebColors.green,
                      ),
                    ),
                  )
                : Icon(
                    _fallbackIcon(name),
                    size: 36,
                    color: WebColors.green,
                  ),
          );
        },
      ),
    );
  }
}

class _CircleCategoryTile extends StatefulWidget {
  const _CircleCategoryTile({
    required this.label,
    required this.child,
    required this.onTap,
  });

  final String label;
  final Widget child;
  final VoidCallback onTap;

  @override
  State<_CircleCategoryTile> createState() => _CircleCategoryTileState();
}

class _CircleCategoryTileState extends State<_CircleCategoryTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: 112,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 170),
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(
                    color: _hovered ? WebColors.green : WebColors.line,
                    width: _hovered ? 1.8 : 1.1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF142415)
                          .withValues(alpha: _hovered ? 0.12 : 0.05),
                      blurRadius: _hovered ? 14 : 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Center(child: widget.child),
              ),
              const SizedBox(height: 8),
              Text(
                widget.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  color: _hovered ? WebColors.greenDark : WebColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 820;
    const items = [
      (
        icon: Icons.local_shipping_rounded,
        title: 'Free Delivery',
        subtitle: 'On Orders Above ₹500',
      ),
      (
        icon: Icons.verified_user_rounded,
        title: 'Secure Payment',
        subtitle: '100% Safe & Secure',
      ),
      (
        icon: Icons.replay_rounded,
        title: 'Easy Returns',
        subtitle: '7 Days Return Policy',
      ),
      (
        icon: Icons.headset_mic_rounded,
        title: '24/7 Support',
        subtitle: 'Always Here to Help',
      ),
    ];

    Widget buildCard(({IconData icon, String title, String subtitle}) item) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: WebColors.line),
        ),
        child: Row(
          children: [
            Icon(item.icon, size: 30, color: WebColors.greenDark),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: WebColors.text,
                    ),
                  ),
                  Text(
                    item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: WebColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (compact) {
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: items
            .map((item) => SizedBox(
                  width: (MediaQuery.sizeOf(context).width - 56) / 2,
                  child: buildCard(item),
                ))
            .toList(),
      );
    }

    return Row(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          Expanded(child: buildCard(items[i])),
          if (i < items.length - 1) const SizedBox(width: 14),
        ],
      ],
    );
  }
}

class _PopularWithPromoSection extends StatelessWidget {
  const _PopularWithPromoSection({
    required this.products,
    required this.onPromoTap,
  });

  final List<ProductModel> products;
  final VoidCallback onPromoTap;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final contentWidth = WebBreakpoints.contentWidth(context);
    final showSidePromo = screenWidth >= 1120;
    const promoWidth = 276.0;
    const gap = 16.0;
    const aspectRatio = 0.72;

    final columns = showSidePromo
        ? (screenWidth >= 1320 ? 4 : 3)
        : (screenWidth >= 900
            ? 4
            : screenWidth >= 660
                ? 3
                : 2);

    // Keep Popular Products to one crisp, full row beside the promo banner
    // (no orphan cards hanging on a second row).
    final rowProducts = products.take(columns).toList();
    final gridWidth =
        showSidePromo ? (contentWidth - promoWidth - gap) : contentWidth;
    final cardWidth = (gridWidth - gap * (columns - 1)) / columns;
    final cardHeight = cardWidth / aspectRatio;

    final header = _GreenSectionHeader(
      icon: Icons.eco_rounded,
      title: 'Popular Products',
      subtitle: 'Most loved fresh picks by our customers',
      actionLabel: 'View All Products',
      onAction: () => Get.toNamed(AppRoutes.products),
    );

    final productGrid = GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: rowProducts.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: gap,
        crossAxisSpacing: gap,
        childAspectRatio: aspectRatio,
      ),
      itemBuilder: (context, index) =>
          WebProductCard(product: rowProducts[index]),
    );

    if (!showSidePromo) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: 14),
          productGrid,
          const SizedBox(height: 18),
          SizedBox(
            height: 200,
            child: _DryFruitsPromoCard(onTap: onPromoTap),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: productGrid),
            const SizedBox(width: gap),
            SizedBox(
              width: promoWidth,
              height: cardHeight,
              child: _DryFruitsPromoCard(onTap: onPromoTap),
            ),
          ],
        ),
      ],
    );
  }
}

class _DryFruitsPromoCard extends StatelessWidget {
  const _DryFruitsPromoCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: WebColors.cream,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFEDD9B3)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF142415).withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                _kDryFruitsPromoAsset,
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                errorBuilder: (_, __, ___) =>
                    const ColoredBox(color: WebColors.cream),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      WebColors.cream.withValues(alpha: 0.94),
                      WebColors.cream.withValues(alpha: 0.45),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.48, 0.78],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Premium\nDry Fruits',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: WebColors.greenDark,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Goodness\nin Every Bite',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF3E3524),
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: const ShapeDecoration(
                        color: WebColors.greenDark,
                        shape: StadiumBorder(),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Shop Now',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(width: 5),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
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
    );
  }
}

class _GreenSectionHeader extends StatelessWidget {
  const _GreenSectionHeader({
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Icon(icon, color: WebColors.green, size: 22),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: WebColors.text,
                  letterSpacing: -0.3,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: WebColors.muted,
                  ),
                ),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: const TextStyle(
                      color: WebColors.greenDark,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: WebColors.greenDark,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ProductSection extends StatelessWidget {
  const _ProductSection({
    required this.icon,
    required this.title,
    required this.products,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final List<ProductModel> products;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1280
        ? 5
        : width >= 1000
            ? 4
            : width >= 720
                ? 3
                : 2;

    // Show clean, balanced rows (up to 2 full rows) without dangling orphans.
    final maxTwoRows = columns * 2;
    final displayProducts = products.length >= maxTwoRows
        ? products.take(maxTwoRows).toList()
        : (products.length > columns
            ? products.take(columns).toList()
            : products);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GreenSectionHeader(
          icon: icon,
          title: title,
          subtitle: subtitle,
          actionLabel: actionLabel,
          onAction: onAction,
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: displayProducts.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 0.72,
          ),
          itemBuilder: (context, index) =>
              WebProductCard(product: displayProducts[index]),
        ),
      ],
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return WebContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WebSkeleton(height: 320, radius: 18),
          const SizedBox(height: 24),
          Row(
            children: List.generate(
              6,
              (_) => const Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    children: [
                      WebSkeleton(height: 76, width: 76, radius: 40),
                      SizedBox(height: 8),
                      WebSkeleton(height: 12, width: 64),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const WebSkeleton(height: 68, radius: 12),
          const SizedBox(height: 24),
          const WebSkeleton(height: 22, width: 180),
          const SizedBox(height: 14),
          const WebProductGridSkeleton(count: 5, columns: 5),
        ],
      ),
    );
  }
}
