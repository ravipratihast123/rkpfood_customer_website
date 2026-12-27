import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'splash_controller.dart';
import '../../core/constants/app_assets.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_lottie_widgets.dart';

class SplashView extends GetView<SplashController> {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AppLottieAnimation(
              assetPath: AppAssets.splashBrand,
              width: 150,
              height: 150,
              semanticLabel: 'Big Bazaar splash animation',
              fallbackIcon: Icons.shopping_bag_rounded,
              fallbackColor: Colors.white,
            ),
            const SizedBox(height: 24),
            const Text('Big Bazaar', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 1.2)),
            const SizedBox(height: 8),
            Text('Your one-stop marketplace', style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.8))),
            const SizedBox(height: 48),
            const AppInlineLoader(
              assetPath: AppAssets.appLoading,
              size: 36,
            ),
          ],
        ),
      ),
    );
  }
}
