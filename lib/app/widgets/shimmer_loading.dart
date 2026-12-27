import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../core/constants/app_assets.dart';
import '../theme/app_colors.dart';
import 'app_lottie_widgets.dart';
import 'press_scale.dart';


/// A single shimmering block used to compose skeleton layouts.
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class AppShimmer extends StatelessWidget {
  const AppShimmer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Shimmer.fromColors(
      baseColor: palette.shimmerBase,
      highlightColor: palette.shimmerHighlight,
      child: child,
    );
  }
}

class ShimmerProductCard extends StatelessWidget {
  const ShimmerProductCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: ShimmerBox(radius: 0, height: double.infinity)),
          Padding(
            padding: EdgeInsets.all(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(height: 12),
                SizedBox(height: 7),
                ShimmerBox(width: 90, height: 12),
                SizedBox(height: 10),
                Row(
                  children: [
                    ShimmerBox(width: 56, height: 15),
                    Spacer(),
                    ShimmerBox(width: 36, height: 36, radius: 11),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ShimmerGridLoading extends StatelessWidget {
  final int count;
  const ShimmerGridLoading({super.key, this.count = 6});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth > 1200
          ? 5
          : constraints.maxWidth > 900
              ? 4
              : constraints.maxWidth > 600
                  ? 3
                  : 2;

      return AppShimmer(
        child: GridView.builder(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            childAspectRatio: 0.62,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: count,
          itemBuilder: (_, __) => const ShimmerProductCard(),
        ),
      );
    });
  }
}

class ShimmerListLoading extends StatelessWidget {
  final int count;
  const ShimmerListLoading({super.key, this.count = 6});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: ListView.builder(
        itemCount: count,
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (_, __) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Row(
            children: [
              ShimmerBox(width: 76, height: 88, radius: 14),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(height: 13),
                    SizedBox(height: 8),
                    ShimmerBox(width: 120, height: 12),
                    SizedBox(height: 12),
                    ShimmerBox(width: 70, height: 14),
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

/// Home skeleton: header, search, banner, category rail and product rails.
class ShimmerHomeLoading extends StatelessWidget {
  const ShimmerHomeLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                ShimmerBox(width: 34, height: 34, radius: 17),
                SizedBox(width: 10),
                ShimmerBox(width: 96, height: 14),
              ],
            ),
            const SizedBox(height: 16),
            const ShimmerBox(height: 50, radius: 16),
            const SizedBox(height: 18),
            const ShimmerBox(height: 158, radius: 22),
            const SizedBox(height: 22),
            ...List.generate(6, (index) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Expanded(child: ShimmerBox(height: 18)),
                      SizedBox(width: 60),
                      ShimmerBox(width: 40, height: 14),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 196,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 3,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, __) =>
                          const SizedBox(width: 152, child: ShimmerProductCard()),
                    ),
                  ),
                  const SizedBox(height: 22),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// Friendly empty state with an optional call to action.
class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? buttonText;
  final VoidCallback? onPressed;
  final String? assetPath;
  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.buttonText,
    this.onPressed,
    this.assetPath,
  });

  String _resolveAsset() {
    if (assetPath != null && assetPath!.isNotEmpty) return assetPath!;
    if (icon == Icons.shopping_bag_outlined ||
        icon == Icons.shopping_cart_outlined ||
        icon == Icons.shopping_cart_rounded) {
      return AppAssets.emptyCart;
    }
    if (icon == Icons.favorite_border ||
        icon == Icons.favorite_border_rounded ||
        icon == Icons.favorite_rounded) {
      return AppAssets.emptyWishlist;
    }
    if (icon == Icons.search_off_rounded ||
        icon == Icons.search_rounded ||
        icon == Icons.search) {
      return AppAssets.emptySearch;
    }
    return AppAssets.emptyOrders;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppEmptyStateAnimation(
              assetPath: _resolveAsset(),
              size: 120,
              semanticLabel: title,
            ),
            const SizedBox(height: 22),
            Text(
              title,
              textAlign: TextAlign.center,
              style: texts.titleMedium,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: texts.bodyMedium?.copyWith(color: palette.textSecondary),
              ),
            ],
            if (buttonText != null && onPressed != null) ...[
              const SizedBox(height: 24),
              SizedBox(
                width: 180,
                child: ElevatedButton(
                  onPressed: onPressed,
                  child: Text(buttonText!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Error state with retry, used instead of silently swallowing failures.
class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    required this.message,
    this.onRetry,
    this.title = 'Something went wrong',
  });

  final String message;
  final VoidCallback? onRetry;
  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppNetworkErrorAnimation(size: 108),
            const SizedBox(height: 20),
            Text(title, style: texts.titleMedium),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: texts.bodyMedium?.copyWith(color: palette.textSecondary),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 22),
              SizedBox(
                width: 170,
                child: ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Try again'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Compact retry banner for partially failed sections.
class InlineRetryBanner extends StatelessWidget {
  const InlineRetryBanner({
    super.key,
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded,
              size: 18, color: palette.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12, color: palette.textSecondary),
            ),
          ),
          if (onRetry != null)
            PressScale(
              onTap: onRetry,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  'Retry',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
