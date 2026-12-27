import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'register_controller.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/app_lottie_widgets.dart';
import '../../../core/constants/app_assets.dart';

class RegisterView extends GetView<RegisterController> {
  const RegisterView({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.primaryDark],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Icon(Icons.person_add_alt_1_rounded,
                            size: 40, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Create Account',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Join R.K.P. Food Pvt Ltd and start shopping',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.white70),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: AppColors.softShadow(Theme.of(context).brightness),
                      ),
                      child: Form(
                        key: controller.formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: controller.nameController,
                              decoration: _inputDecoration(
                                palette,
                                hint: 'Full Name',
                                icon: Icons.person_outline,
                              ),
                              validator: (v) =>
                                  v == null || v.isEmpty ? 'Name is required' : null,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: controller.emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: _inputDecoration(
                                palette,
                                hint: 'Email',
                                icon: Icons.email_outlined,
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) return 'Email is required';
                                if (!GetUtils.isEmail(v)) return 'Enter a valid email';
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: controller.phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: _inputDecoration(
                                palette,
                                hint: 'Phone (optional)',
                                icon: Icons.phone_outlined,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Obx(() => TextFormField(
                                  controller: controller.passwordController,
                                  obscureText: controller.obscurePassword.value,
                                  decoration: _inputDecoration(
                                    palette,
                                    hint: 'Password',
                                    icon: Icons.lock_outline,
                                    suffix: IconButton(
                                      icon: Icon(
                                        controller.obscurePassword.value
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        color: palette.textSecondary,
                                      ),
                                      onPressed: () =>
                                          controller.obscurePassword.toggle(),
                                    ),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) return 'Password is required';
                                    if (v.length < 6) return 'Password must be at least 6 characters';
                                    return null;
                                  },
                                )),
                            const SizedBox(height: 14),
                            Obx(() => TextFormField(
                                  controller: controller.confirmPasswordController,
                                  obscureText: controller.obscureConfirm.value,
                                  decoration: _inputDecoration(
                                    palette,
                                    hint: 'Confirm Password',
                                    icon: Icons.lock_outline,
                                    suffix: IconButton(
                                      icon: Icon(
                                        controller.obscureConfirm.value
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        color: palette.textSecondary,
                                      ),
                                      onPressed: () => controller.obscureConfirm.toggle(),
                                    ),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) return 'Confirm password';
                                    if (v != controller.passwordController.text) {
                                      return 'Passwords do not match';
                                    }
                                    return null;
                                  },
                                )),
                            const SizedBox(height: 22),
                            Obx(() => ElevatedButton(
                                  onPressed:
                                      controller.isLoading.value ? null : controller.register,
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: controller.isLoading.value
                                      ? const AppInlineLoader(
                                          assetPath: AppAssets.appLoading,
                                          size: 22,
                                        )
                                      : const Text(
                                          'Create Account',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                )),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already have an account? ',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
                        ),
                        GestureDetector(
                          onTap: () => Get.back(),
                          child: const Text(
                            'Sign In',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(
    AppPalette palette, {
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: palette.textSecondary),
      suffixIcon: suffix,
      filled: true,
      fillColor: palette.surfaceAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }
}
