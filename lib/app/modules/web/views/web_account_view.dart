import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/profile_photo.dart';
import '../../../data/models/user_model.dart';
import '../../../routes/app_routes.dart';
import '../../auth/auth_controller.dart';
import '../../profile/profile_controller.dart';
import '../widgets/web_auth_gate.dart';
import '../widgets/web_shell.dart';
import '../widgets/web_theme.dart';

/// Website account dashboard. Uses the existing ProfileController.
class WebAccountView extends GetView<ProfileController> {
  const WebAccountView({super.key});

  Future<void> _openEditDialog(BuildContext context) async {
    controller.initEditForm();
    await Get.dialog<void>(
      Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Edit profile',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: WebColors.text,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Get.back(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller.nameController,
                  decoration: const InputDecoration(labelText: 'Full name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: TextEditingController(
                    text: controller.user.value?.email ?? '',
                  ),
                  readOnly: true,
                  enabled: false,
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    helperText: 'Email cannot be changed from this account.',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller.phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone number'),
                ),
                const SizedBox(height: 18),
                Obx(
                  () => SizedBox(
                    height: 46,
                    child: FilledButton(
                      onPressed: controller.isUpdating.value
                          ? null
                          : controller.updateProfile,
                      style: FilledButton.styleFrom(
                        backgroundColor: WebColors.indigo,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                        controller.isUpdating.value
                            ? 'Saving...'
                            : 'Save changes',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WebShell(
      child: WebAuthGate(
        child: WebContainer(
          child: Obx(() {
            final user = controller.user.value;
            final auth = Get.isRegistered<AuthController>()
                ? Get.find<AuthController>()
                : null;
            final photoUrl = resolveProfilePhotoUrl(
              user,
              auth?.firebasePhotoUrl.value,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const WebSectionTitle(
                  title: 'My Account',
                  subtitle: 'Manage your profile, orders and preferences',
                ),
                WebResponsiveBuilder(
                  builder: (context, maxWidth) {
                    final stacked = maxWidth < 860;
                    final sideNav = _AccountNav();
                    final content = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ProfileCard(
                          user: user,
                          photoUrl: photoUrl,
                          loading: controller.isLoading.value ||
                              controller.isAvatarUploading.value,
                          onEdit: () => _openEditDialog(context),
                          onAvatar: controller.updateAvatar,
                        ),
                        const SizedBox(height: 18),
                        WebPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Quick links',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: WebColors.text,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  _QuickLink(
                                    icon: Icons.receipt_long_outlined,
                                    label: 'My orders',
                                    onTap: () =>
                                        Get.toNamed(AppRoutes.orders),
                                  ),
                                  _QuickLink(
                                    icon: Icons.shopping_cart_outlined,
                                    label: 'My cart',
                                    onTap: () => Get.toNamed(AppRoutes.cart),
                                  ),
                                  _QuickLink(
                                    icon: Icons.favorite_border_rounded,
                                    label: 'Wishlist',
                                    onTap: () =>
                                        Get.toNamed(AppRoutes.wishlist),
                                  ),
                                  _QuickLink(
                                    icon: Icons.location_on_outlined,
                                    label: 'Addresses',
                                    onTap: () =>
                                        Get.toNamed(AppRoutes.address),
                                  ),
                                  _QuickLink(
                                    icon: Icons.account_balance_wallet_outlined,
                                    label: 'Wallet',
                                    onTap: () => Get.toNamed(AppRoutes.wallet),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                    if (stacked) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [sideNav, const SizedBox(height: 18), content],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 250, child: sideNav),
                        const SizedBox(width: 20),
                        Expanded(child: content),
                      ],
                    );
                  },
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _AccountNav extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final profile = Get.find<ProfileController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return WebPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _NavItem(
            icon: Icons.person_outline_rounded,
            label: 'Profile',
            selected: true,
            onTap: () {},
          ),
          _NavItem(
            icon: Icons.receipt_long_outlined,
            label: 'Orders',
            onTap: () => Get.toNamed(AppRoutes.orders),
          ),
          _NavItem(
            icon: Icons.shopping_cart_outlined,
            label: 'Cart',
            onTap: () => Get.toNamed(AppRoutes.cart),
          ),
          _NavItem(
            icon: Icons.favorite_border_rounded,
            label: 'Wishlist',
            onTap: () => Get.toNamed(AppRoutes.wishlist),
          ),
          _NavItem(
            icon: Icons.location_on_outlined,
            label: 'Addresses',
            onTap: () => Get.toNamed(AppRoutes.address),
          ),
          const Divider(height: 20),
          Obx(
            () => SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              dense: true,
              value: profile.isDarkMode.value,
              onChanged: profile.toggleDarkMode,
              title: const Text(
                'Dark mode',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: WebColors.text,
                ),
              ),
            ),
          ),
          const Divider(height: 20),
          TextButton.icon(
            onPressed: profile.logout,
            icon: const Icon(
              Icons.logout_rounded,
              size: 17,
              color: WebColors.danger,
            ),
            label: const Text(
              'Logout',
              style: TextStyle(
                color: WebColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (isDark) const SizedBox.shrink(),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? WebColors.amberSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? WebColors.amber : WebColors.muted,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: WebColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.user,
    required this.photoUrl,
    required this.loading,
    required this.onEdit,
    required this.onAvatar,
  });

  final UserModel? user;
  final String photoUrl;
  final bool loading;
  final VoidCallback onEdit;
  final VoidCallback onAvatar;

  @override
  Widget build(BuildContext context) {
    final name = user?.name ?? 'Customer';
    final email = user?.email ?? '';
    final phone = user?.phone ?? '';
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'C';

    return WebPanel(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: WebColors.amberSoft,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: photoUrl.isEmpty
                        ? Center(
                            child: Text(
                              initial,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: WebColors.amber,
                              ),
                            ),
                          )
                        : Image.network(
                            photoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Center(
                                  child: Text(
                                    initial,
                                    style: const TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      color: WebColors.amber,
                                    ),
                                  ),
                                ),
                          ),
                  ),
                  InkWell(
                    onTap: loading ? null : onAvatar,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: WebColors.indigo,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: loading ? null : onAvatar,
                child: const Text(
                  'Change photo',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(width: 22),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: WebColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                if (email.isNotEmpty)
                  Text(
                    email,
                    style: const TextStyle(fontSize: 13.5, color: WebColors.muted),
                  ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: WebColors.page,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: WebColors.line),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.phone_outlined,
                        size: 17,
                        color: WebColors.muted,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        phone.isEmpty ? 'No phone number added' : phone,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: WebColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit profile'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: WebColors.indigo,
                    side: const BorderSide(color: WebColors.indigo),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickLink extends StatelessWidget {
  const _QuickLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 150,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: WebColors.page,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: WebColors.line),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: WebColors.indigo),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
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
  }
}
