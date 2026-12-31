import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Visual tokens for the Flutter Web website UI.
///
/// The website uses a deep navy chrome with amber accents, separate from the
/// indigo, soft-rounded mobile app look.
class WebColors {
  const WebColors._();

  static const navy = Color(0xFF0F1B2D);
  static const navySoft = Color(0xFF1B2A41);
  static const amber = Color(0xFFF59E0B);
  static const amberSoft = Color(0xFFFFF4DE);
  static const page = Color(0xFFF4F6FA);
  static const card = Colors.white;
  static const line = Color(0xFFE3E8F0);
  static const text = Color(0xFF0F172A);
  static const muted = Color(0xFF64748B);
  static const success = Color(0xFF15803D);
  static const danger = Color(0xFFDC2626);
  static const indigo = Color(0xFF4F46E5);
}

class WebBreakpoints {
  const WebBreakpoints._();

  static double pagePadding(BuildContext context, double width) {
    if (width >= 1440) return 40;
    if (width >= 1024) return 28;
    return 20;
  }

  static double contentMaxWidth(double width) {
    if (width >= 1440) return 1360;
    if (width >= 1024) return 1180;
    return width - 40;
  }

  /// Width available inside [WebContainer] at the current window size.
  static double contentWidth(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final capped = width > 1360 ? 1360.0 : width;
    return capped - pagePadding(context, width) * 2;
  }
}

/// Runs [builder] with the current website content width.
///
/// Uses [MediaQuery] instead of [LayoutBuilder] so the callback runs during
/// build, not during layout (avoids re-entrant layout with GetX Obx updates).
class WebResponsiveBuilder extends StatelessWidget {
  const WebResponsiveBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, double maxWidth) builder;

  @override
  Widget build(BuildContext context) {
    return builder(context, WebBreakpoints.contentWidth(context));
  }
}

/// Centered page content with consistent side padding.
class WebContainer extends StatelessWidget {
  const WebContainer({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = WebBreakpoints.pagePadding(context, width);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1360),
        child: Padding(
          padding: padding ??
              EdgeInsets.symmetric(horizontal: horizontal, vertical: 24),
          child: child,
        ),
      ),
    );
  }
}

class WebSectionTitle extends StatelessWidget {
  const WebSectionTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: WebColors.text,
                    letterSpacing: -0.3,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: WebColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: WebColors.indigo,
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(actionLabel!),
                  const SizedBox(width: 2),
                  const Icon(Icons.arrow_forward_rounded, size: 16),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Skeleton block for loading states (no CircularProgressIndicator).
class WebSkeleton extends StatelessWidget {
  const WebSkeleton({
    super.key,
    this.height = 16,
    this.width = double.infinity,
    this.radius = 10,
  });

  final double height;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE7ECF3),
      highlightColor: const Color(0xFFF7F9FC),
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: const Color(0xFFE7ECF3),
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

/// Skeleton grid used while products load.
class WebProductGridSkeleton extends StatelessWidget {
  const WebProductGridSkeleton({super.key, this.count = 8, this.columns = 4});

  final int count;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 18,
        crossAxisSpacing: 18,
        childAspectRatio: 0.72,
      ),
      itemBuilder: (context, index) => Container(
        decoration: BoxDecoration(
          color: WebColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: WebColors.line),
        ),
        padding: const EdgeInsets.all(12),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: WebSkeleton(height: double.infinity, radius: 10)),
            SizedBox(height: 12),
            WebSkeleton(height: 13, width: 120),
            SizedBox(height: 8),
            WebSkeleton(height: 13, width: 80),
          ],
        ),
      ),
    );
  }
}

class WebErrorState extends StatelessWidget {
  const WebErrorState({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      decoration: BoxDecoration(
        color: WebColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: WebColors.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_rounded, size: 44, color: WebColors.muted),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: WebColors.muted),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Try again'),
            style: FilledButton.styleFrom(
              backgroundColor: WebColors.indigo,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class WebEmptyState extends StatelessWidget {
  const WebEmptyState({
    super.key,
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 56),
      decoration: BoxDecoration(
        color: WebColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: WebColors.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: WebColors.amberSoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, size: 36, color: WebColors.amber),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: WebColors.text,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: WebColors.muted),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: WebColors.indigo,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// White panel card used across the website.
class WebPanel extends StatelessWidget {
  const WebPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: WebColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: WebColors.line),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: padding,
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

/// Small status badge.
class WebTag extends StatelessWidget {
  const WebTag({
    super.key,
    required this.label,
    this.color = WebColors.indigo,
    this.background = const Color(0xFFEEF0FF),
  });

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
