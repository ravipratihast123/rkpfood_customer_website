import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

// Centralized animation asset paths.
import '../core/constants/app_assets.dart';

/// Base reusable Lottie animation widget with controller lifecycle management,
/// reduced-motion accessibility support, responsive sizing, and fallback UI.
class AppLottieAnimation extends StatefulWidget {
  const AppLottieAnimation({
    super.key,
    required this.assetPath,
    this.width = 96,
    this.height = 96,
    this.repeat = true,
    this.reverse = false,
    this.fit = BoxFit.contain,
    this.onCompleted,
    this.semanticLabel,
    this.fallbackIcon = Icons.auto_awesome_rounded,
    this.fallbackColor,
  });

  final String assetPath;
  final double width;
  final double height;
  final bool repeat;
  final bool reverse;
  final BoxFit fit;
  final VoidCallback? onCompleted;
  final String? semanticLabel;
  final IconData fallbackIcon;
  final Color? fallbackColor;

  @override
  State<AppLottieAnimation> createState() => _AppLottieAnimationState();
}

class _AppLottieAnimationState extends State<AppLottieAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _completedNotified = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this)
      ..addStatusListener(_handleStatus);
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        !widget.repeat &&
        !_completedNotified) {
      _completedNotified = true;
      widget.onCompleted?.call();
    }
  }

  @override
  void didUpdateWidget(covariant AppLottieAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetPath != widget.assetPath ||
        oldWidget.repeat != widget.repeat ||
        oldWidget.reverse != widget.reverse) {
      _completedNotified = false;
      if (_controller.duration != null) {
        _syncPlayback();
      }
    }
  }

  void _syncPlayback() {
    if (!mounted) return;
    final disableMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableMotion) {
      _controller.value = 1.0;
      if (!widget.repeat && !_completedNotified) {
        _completedNotified = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onCompleted?.call();
        });
      }
      return;
    }
    if (widget.repeat) {
      _controller.repeat(reverse: widget.reverse);
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallbackTint = widget.fallbackColor ?? scheme.primary;
    final maxWidth = MediaQuery.maybeSizeOf(context)?.width ?? 400;
    final resolvedWidth = widget.width.clamp(16.0, maxWidth * 0.9);
    final resolvedHeight = widget.height.clamp(16.0, maxWidth * 0.9);

    return Semantics(
      label: widget.semanticLabel ?? 'Animated visual',
      image: true,
      child: SizedBox(
        width: resolvedWidth,
        height: resolvedHeight,
        child: Lottie.asset(
          widget.assetPath,
          controller: _controller,
          width: resolvedWidth,
          height: resolvedHeight,
          fit: widget.fit,
          renderCache: RenderCache.drawingCommands,
          onLoaded: (composition) {
            if (!mounted) return;
            _controller.duration = composition.duration;
            _syncPlayback();
          },
          errorBuilder: (_, __, ___) => Center(
            child: Container(
              width: resolvedWidth * 0.72,
              height: resolvedHeight * 0.72,
              decoration: BoxDecoration(
                color: fallbackTint.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.fallbackIcon,
                size: (resolvedWidth * 0.36).clamp(18.0, 56.0),
                color: fallbackTint,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppLoadingAnimation extends StatelessWidget {
  const AppLoadingAnimation({
    super.key,
    this.assetPath = AppAssets.appLoading,
    this.size = 96,
    this.message,
    this.semanticLabel = 'Loading content',
  });

  final String assetPath;
  final double size;
  final String? message;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppLottieAnimation(
          assetPath: assetPath,
          width: size,
          height: size,
          repeat: true,
          semanticLabel: semanticLabel,
          fallbackIcon: Icons.hourglass_top_rounded,
        ),
        if (message != null && message!.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}

class AppSuccessAnimation extends StatelessWidget {
  const AppSuccessAnimation({
    super.key,
    this.assetPath = AppAssets.actionSuccess,
    this.size = 112,
    this.repeat = false,
    this.onCompleted,
    this.semanticLabel = 'Action completed successfully',
  });

  final String assetPath;
  final double size;
  final bool repeat;
  final VoidCallback? onCompleted;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return AppLottieAnimation(
      assetPath: assetPath,
      width: size,
      height: size,
      repeat: repeat,
      onCompleted: onCompleted,
      semanticLabel: semanticLabel,
      fallbackIcon: Icons.check_circle_rounded,
      fallbackColor: Colors.green,
    );
  }
}

class AppErrorAnimation extends StatelessWidget {
  const AppErrorAnimation({
    super.key,
    this.assetPath = AppAssets.genericError,
    this.size = 104,
    this.repeat = false,
    this.semanticLabel = 'Error occurred',
  });

  final String assetPath;
  final double size;
  final bool repeat;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return AppLottieAnimation(
      assetPath: assetPath,
      width: size,
      height: size,
      repeat: repeat,
      semanticLabel: semanticLabel,
      fallbackIcon: Icons.error_outline_rounded,
      fallbackColor: Theme.of(context).colorScheme.error,
    );
  }
}

class AppEmptyStateAnimation extends StatelessWidget {
  const AppEmptyStateAnimation({
    super.key,
    this.assetPath = AppAssets.emptyOrders,
    this.size = 120,
    this.semanticLabel = 'No items available',
  });

  final String assetPath;
  final double size;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return AppLottieAnimation(
      assetPath: assetPath,
      width: size,
      height: size,
      repeat: true,
      reverse: true,
      semanticLabel: semanticLabel,
      fallbackIcon: Icons.inbox_outlined,
    );
  }
}

class AppNetworkErrorAnimation extends StatelessWidget {
  const AppNetworkErrorAnimation({
    super.key,
    this.assetPath = AppAssets.networkDisconnected,
    this.size = 108,
    this.semanticLabel = 'Network connection unavailable',
  });

  final String assetPath;
  final double size;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return AppLottieAnimation(
      assetPath: assetPath,
      width: size,
      height: size,
      repeat: true,
      semanticLabel: semanticLabel,
      fallbackIcon: Icons.wifi_off_rounded,
      fallbackColor: Theme.of(context).colorScheme.error,
    );
  }
}

class AppFullScreenLoader extends StatelessWidget {
  const AppFullScreenLoader({
    super.key,
    this.assetPath = AppAssets.appLoading,
    this.message = 'Loading...',
  });

  final String assetPath;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: AppLoadingAnimation(
          assetPath: assetPath,
          size: 108,
          message: message,
        ),
      ),
    );
  }
}

/// Shows a short feedback dialog with a Lottie animation.
/// Call it only after the backend confirms the result.
void showAppLottieFeedback({
  required String assetPath,
  required String title,
  String? message,
  bool success = true,
  Duration duration = const Duration(milliseconds: 1600),
}) {
  Get.dialog(
    Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLottieAnimation(
              assetPath: assetPath,
              width: 112,
              height: 112,
              repeat: false,
              semanticLabel: title,
              fallbackIcon: success
                  ? Icons.check_circle_rounded
                  : Icons.error_outline_rounded,
              fallbackColor: success ? Colors.green : Colors.red,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            if (message != null && message.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ],
        ),
      ),
    ),
    barrierDismissible: true,
  );
  Future.delayed(duration, () {
    // Use the navigator directly: Get.back() closes an open snackbar first
    // and leaves this dialog on screen.
    if (Get.isDialogOpen ?? false) Get.key.currentState?.pop();
  });
}

class AppInlineLoader extends StatelessWidget {
  const AppInlineLoader({
    super.key,
    this.assetPath = AppAssets.appLoading,
    this.size = 24,
    this.label,
  });

  final String assetPath;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppLottieAnimation(
          assetPath: assetPath,
          width: size,
          height: size,
          repeat: true,
          semanticLabel: label ?? 'Loading',
        ),
        if (label != null && label!.isNotEmpty) ...[
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label!,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ],
    );
  }
}
