import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/utils/image_url.dart';
import '../../theme/app_colors.dart';
import 'profile_controller.dart';
import '../../controllers/language_controller.dart';

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      backgroundColor: palette.background,
      body: Obx(() {
        final user = controller.user.value;
        return CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 230,
              pinned: true,
              backgroundColor: AppColors.primary,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(28),
                    ),
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: controller.isAvatarUploading.value
                              ? null
                              : controller.updateAvatar,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 104,
                                height: 104,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.6),
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.2),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: CircleAvatar(
                                  radius: 48,
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.2),
                                  child: (user?.avatar?.url != null &&
                                          user!.avatar!.url!.isNotEmpty)
                                      ? ClipOval(
                                          child: CachedNetworkImage(
                                            imageUrl:
                                                displayImageUrl(user.avatar!.url),
                                            width: 96,
                                            height: 96,
                                            fit: BoxFit.cover,
                                            memCacheWidth: 192,
                                            fadeInDuration: const Duration(
                                                milliseconds: 200),
                                            placeholder: (_, __) => _initial(user),
                                            errorWidget: (_, __, ___) =>
                                                _initial(user),
                                          ),
                                        )
                                      : _initial(user),
                                ),
                              ),
                              if (controller.isAvatarUploading.value)
                                Container(
                                  width: 104,
                                  height: 104,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Center(
                                    child: SizedBox(
                                      width: 26,
                                      height: 26,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.6,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Positioned(
                                  bottom: 4,
                                  right: 4,
                                  child: Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: AppColors.accent,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          user?.name ?? 'User',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _maskEmail(user?.email),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Language selector card
                    _card(
                      palette,
                      child: Row(
                        children: [
                          _iconTile(Icons.language_rounded, AppColors.info),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'language'.tr,
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          DropdownButton<String>(
                            value: Get.find<LanguageController>().languageCode.value,
                            underline: const SizedBox.shrink(),
                            items: const [
                              DropdownMenuItem(value: 'en', child: Text('English')),
                              DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
                            ],
                            onChanged: (value) {
                              if (value == null) return;
                              Get.find<LanguageController>().changeLanguage(value);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    _sectionTitle(palette, 'Orders & Purchases'),
                    _card(
                      palette,
                      child: Column(
                        children: [
                          _menuItem(
                            palette,
                            Icons.shopping_bag_outlined,
                            'My Orders',
                            controller.goToOrders,
                          ),
                          _divider(palette),
                          _menuItem(
                            palette,
                            Icons.favorite_outline,
                            'Wishlist',
                            controller.goToWishlist,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    _sectionTitle(palette, 'Account Settings'),
                    _card(
                      palette,
                      child: Column(
                        children: [
                          _menuItem(
                            palette,
                            Icons.person_outline,
                            'Edit Profile',
                            controller.goToEditProfile,
                          ),
                          _divider(palette),
                          _menuItem(
                            palette,
                            Icons.account_balance_wallet_outlined,
                            'My Wallet',
                            controller.goToWallet,
                          ),
                          _divider(palette),
                          _menuItem(
                            palette,
                            Icons.auto_awesome_outlined,
                            'Scratch & Win Rewards',
                            controller.goToScratchWin,
                          ),
                          _divider(palette),
                          _menuItem(
                            palette,
                            Icons.location_on_outlined,
                            'Manage Addresses',
                            controller.goToAddresses,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    _sectionTitle(palette, 'Support'),
                    _card(
                      palette,
                      child: Column(
                        children: [
                          _menuItem(
                            palette,
                            Icons.notifications_outlined,
                            'Notifications',
                            controller.goToNotifications,
                          ),
                          _divider(palette),
                          _menuItem(
                            palette,
                            Icons.headset_mic_outlined,
                            'Help & Support',
                            controller.goToSupport,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    _card(
                      palette,
                      child: Row(
                        children: [
                          _iconTile(Icons.dark_mode_outlined, AppColors.secondary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Dark Mode',
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          Switch(
                            value: controller.isDarkMode.value,
                            onChanged: controller.toggleDarkMode,
                            activeThumbColor: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    _card(
                      palette,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: _iconTile(Icons.logout_rounded, AppColors.error),
                        title: const Text(
                          'Logout',
                          style: TextStyle(
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.error,
                        ),
                        onTap: controller.logout,
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  String _maskEmail(String? email) {
    if (email == null || email.isEmpty) return '';
    final parts = email.split('@');
    if (parts.length != 2) return email;
    final name = parts[0];
    final domain = parts[1];
    if (name.length <= 6) return '${name[0]}***@$domain';
    final head = name.substring(0, 4);
    final tail = name.substring(name.length - 2);
    return '${head}xxxxx$tail@$domain';
  }

  Widget _initial(dynamic user) {
    return Text(
      (user?.name ?? 'U')[0].toUpperCase(),
      style: const TextStyle(
        fontSize: 32,
        color: Colors.white,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _sectionTitle(AppPalette palette, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 13.5,
          color: palette.textSecondary,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _card(AppPalette palette, {required Widget child}) {
    final brightness = palette.background.computeLuminance() < 0.5
        ? Brightness.dark
        : Brightness.light;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.softShadow(brightness),
      ),
      child: Material(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: child,
        ),
      ),
    );
  }

  Widget _iconTile(IconData icon, Color color) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }

  Widget _menuItem(
    AppPalette palette,
    IconData icon,
    String title,
    VoidCallback onTap,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: _iconTile(icon, AppColors.primary),
      title: Text(
        title,
        style: TextStyle(
          color: palette.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: palette.textHint,
      ),
      onTap: onTap,
    );
  }

  Widget _divider(AppPalette palette) {
    return Divider(
      height: 1,
      thickness: 1,
      color: palette.border,
    );
  }
}
