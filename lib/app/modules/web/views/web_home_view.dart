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

/// Desktop / tablet home page of the Flutter Web website.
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

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (controller.hasPartialError.value)
              WebContainer(
                padding: const EdgeInsets.only(top: 16, bottom: 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: WebColors.amberSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: WebColors.amber,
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WebSectionTitle(
                      title: 'Shop by category',
                      subtitle: 'Explore departments from verified sellers',
                      actionLabel: 'View all',
                      onAction: () => Get.toNamed(AppRoutes.categories),
                    ),
                    _CategoryGrid(categories: controller.categories),
                  ],
                ),
              ),
            if (controller.dealProducts.isNotEmpty)
              WebContainer(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _ProductSection(
                  title: 'Flash deals',
                  subtitle: 'Biggest discounts available now',
                  products: controller.dealProducts.take(8).toList(),
                  actionLabel: 'See all deals',
                  onAction: () => Get.toNamed(
                    '/products?sort=-price&title=Best%20Deals',
                  ),
                ),
              ),
            if (controller.featuredProducts.isNotEmpty)
              WebContainer(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _ProductSection(
                  title: 'Featured picks',
                  subtitle: 'Curated by our merchandising team',
                  products: controller.featuredProducts.take(8).toList(),
                  actionLabel: 'See all',
                  onAction: () => Get.toNamed(
                    '/products?sort=featured&title=Featured',
                  ),
                ),
              ),
            if (controller.popularProducts.isNotEmpty)
              WebContainer(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _ProductSection(
                  title: 'Trending now',
                  subtitle: 'Top rated by shoppers like you',
                  products: controller.popularProducts.take(8).toList(),
                  actionLabel: 'See all',
                  onAction: () => Get.toNamed(
                    '/products?sort=-rating&title=Top%20Rated',
                  ),
                ),
              ),
            if (controller.newArrivals.isNotEmpty)
              WebContainer(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _ProductSection(
                  title: 'New arrivals',
                  subtitle: 'Fresh drops from verified sellers',
                  products: controller.newArrivals.take(8).toList(),
                  actionLabel: 'See all',
                  onAction: () => Get.toNamed(
                    '/products?sort=-createdAt&title=New%20Arrivals',
                  ),
                ),
              ),
            if (controller.recentlyViewed.isNotEmpty)
              WebContainer(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _ProductSection(
                  title: 'Recently viewed',
                  subtitle: 'Pick up where you left off',
                  products: controller.recentlyViewed.take(8).toList(),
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
              )
            else
              const WebContainer(child: _TrustStrip()),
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
    if (banners.isEmpty) return const _HeroFallback();
    return WebContainer(
      padding: const EdgeInsets.only(top: 22, bottom: 6),
      child: _WebBannerCarousel(banners: banners, onOpen: onOpenBanner),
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
      mobile: 200,
      tablet: 250,
      desktop: 300,
      largeDesktop: 330,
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
                    height: height,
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
                      ? WebColors.navy
                      : const Color(0xFFCBD5E1),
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
  const _BannerSlide({
    required this.banner,
    required this.height,
    required this.onTap,
  });

  final BannerModel banner;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = banner.title.trim().isEmpty ? 'Featured Offer' : banner.title;
    final cta = banner.ctaText.trim().isEmpty ? 'Shop now' : banner.ctaText.trim();
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: WebColors.navy,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: banner.imageForWidth(MediaQuery.sizeOf(context).width),
                fit: BoxFit.cover,
                memCacheWidth: 1600,
                placeholder: (_, __) => const ColoredBox(color: WebColors.navy),
                errorWidget: (_, __, ___) =>
                    const ColoredBox(color: WebColors.navy),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.black.withValues(alpha: 0.78),
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.05),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 28,
                right: 28,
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
                        color: WebColors.amber,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'FEATURED OFFER',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: WebColors.navy,
                          letterSpacing: 0.6,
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
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                    if (banner.subtitle.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Text(
                          banner.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFE2E8F0),
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: WebColors.amber,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        cta,
                        style: const TextStyle(
                          color: WebColors.navy,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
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
      color: Colors.white.withValues(alpha: 0.9),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 26, color: WebColors.navy),
        ),
      ),
    );
  }
}

class _HeroFallback extends StatelessWidget {
  const _HeroFallback();

  @override
  Widget build(BuildContext context) {
    return WebContainer(
      padding: const EdgeInsets.only(top: 22, bottom: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [WebColors.navy, Color(0xFF243B5E)],
          ),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 16,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  WebTag(
                    label: 'FRESH DAILY',
                    color: WebColors.navy,
                    background: WebColors.amber,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Groceries and daily essentials, delivered fast.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      letterSpacing: -0.5,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Shop from verified sellers with secure payments and GST invoices.',
                    style: TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 14.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: () => Get.toNamed(AppRoutes.products),
              style: FilledButton.styleFrom(
                backgroundColor: WebColors.amber,
                foregroundColor: WebColors.navy,
                padding:
                    const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
              child: const Text('Start shopping'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.categories});

  final List<CategoryModel> categories;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1280
        ? 6
        : width >= 1024
            ? 5
            : width >= 768
                ? 4
                : 3;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: categories.length > 12 ? 12 : categories.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 1.05,
      ),
      itemBuilder: (context, index) {
        final category = categories[index];
        final image = category.image?.url ?? '';
        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => WebShell.openCategory(category),
            child: Container(
              decoration: BoxDecoration(
                color: WebColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: WebColors.line),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: image.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: image,
                                fit: BoxFit.contain,
                                memCacheWidth: 240,
                                errorWidget: (_, __, ___) => const _CategoryIcon(),
                              )
                            : const _CategoryIcon(),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                    child: Text(
                      category.name ?? 'Category',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: WebColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: double.infinity,
      color: WebColors.amberSoft,
      alignment: Alignment.center,
      child: const Icon(
        Icons.category_outlined,
        size: 34,
        color: WebColors.amber,
      ),
    );
  }
}

class _ProductSection extends StatelessWidget {
  const _ProductSection({
    required this.title,
    required this.products,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final List<ProductModel> products;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1200
        ? 4
        : width >= 900
            ? 3
            : 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WebSectionTitle(
          title: title,
          subtitle: subtitle,
          actionLabel: actionLabel,
          onAction: onAction,
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: products.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 18,
            crossAxisSpacing: 18,
            childAspectRatio: 0.72,
          ),
          itemBuilder: (context, index) =>
              WebProductCard(product: products[index]),
        ),
      ],
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();

  @override
  Widget build(BuildContext context) {
    const items = [
      (
        icon: Icons.verified_user_outlined,
        title: 'Verified sellers',
        subtitle: 'Admin reviewed catalog'
      ),
      (
        icon: Icons.receipt_long_outlined,
        title: 'GST invoices',
        subtitle: 'Instant PDF and email'
      ),
      (
        icon: Icons.shield_outlined,
        title: 'Secure payments',
        subtitle: 'Razorpay, Wallet and COD'
      ),
      (
        icon: Icons.local_shipping_outlined,
        title: 'Live tracking',
        subtitle: 'Track every delivery'
      ),
    ];

    return WebPanel(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      child: Row(
        children: items
            .map(
              (item) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: WebColors.amberSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          item.icon,
                          size: 21,
                          color: WebColors.amber,
                        ),
                      ),
                      const SizedBox(width: 10),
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
                                fontSize: 13,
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
                ),
              ),
            )
            .toList(),
      ),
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
          const WebSkeleton(height: 280, radius: 16),
          const SizedBox(height: 28),
          const WebSkeleton(height: 22, width: 220),
          const SizedBox(height: 16),
          Row(
            children: List.generate(
              5,
              (i) => const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: 14),
                  child: WebSkeleton(height: 110, radius: 14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 30),
          const WebSkeleton(height: 22, width: 180),
          const SizedBox(height: 16),
          const WebProductGridSkeleton(count: 8, columns: 4),
        ],
      ),
    );
  }
}
