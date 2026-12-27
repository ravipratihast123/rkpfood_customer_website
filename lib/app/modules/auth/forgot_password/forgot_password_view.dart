import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'forgot_password_controller.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/app_lottie_widgets.dart';
import '../../../core/constants/app_assets.dart';

class ForgotPasswordView extends GetView<ForgotPasswordController> {
  const ForgotPasswordView({super.key});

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
                constraints: const BoxConstraints(maxWidth: 420),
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
                        child: const Icon(Icons.lock_reset_rounded,
                            size: 40, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Reset Password',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'We will help you get back in',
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
                      child: Obx(() {
                        switch (controller.step.value) {
                          case 0:
                            return _emailStep(context, palette);
                          case 1:
                            return _otpStep(context, palette);
                          case 2:
                            return _passwordStep(context, palette);
                          case 3:
                            return _successStep(context, palette);
                          default:
                            return _emailStep(context, palette);
                        }
                      }),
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

  Widget _emailStep(BuildContext context, AppPalette palette) {
    return Form(
      key: controller.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Forgot your password?',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Enter your registered email and we will send you an OTP.',
            style: TextStyle(color: palette.textSecondary),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: controller.emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: _inputDecoration(
              palette,
              hint: 'Email address',
              icon: Icons.email_outlined,
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Email is required';
              if (!GetUtils.isEmail(v)) return 'Enter a valid email';
              return null;
            },
          ),
          const SizedBox(height: 24),
          Obx(() => ElevatedButton(
                onPressed: controller.isLoading.value ? null : controller.sendOtp,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: controller.isLoading.value
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Send OTP',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              )),
          const SizedBox(height: 8),
          TextButton(
            onPressed: controller.goBack,
            child: const Text('Back to login'),
          ),
        ],
      ),
    );
  }

  Widget _otpStep(BuildContext context, AppPalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Enter OTP',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: palette.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'We sent a 6-digit code to ${controller.maskedEmail}',
          style: TextStyle(color: palette.textSecondary),
        ),
        const SizedBox(height: 24),
        TextFormField(
          controller: controller.otpController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: _inputDecoration(
            palette,
            hint: '6-digit OTP',
            icon: Icons.lock_outline,
          ),
        ),
        const SizedBox(height: 8),
        Obx(() => Row(
              children: [
                TextButton(
                  onPressed: controller.resendCooldown.value > 0
                      ? null
                      : controller.resendOtp,
                  child: Text(
                    controller.resendCooldown.value > 0
                        ? 'Resend in ${controller.resendCooldown.value}s'
                        : 'Resend OTP',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            )),
        const SizedBox(height: 16),
        Obx(() => ElevatedButton(
              onPressed: controller.isLoading.value ? null : controller.verifyOtp,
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
                      'Verify OTP',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            )),
      ],
    );
  }

  Widget _passwordStep(BuildContext context, AppPalette palette) {
    return Form(
      key: controller.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Create New Password',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Enter your new password below.',
            style: TextStyle(color: palette.textSecondary),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: controller.newPasswordController,
            obscureText: true,
            decoration: _inputDecoration(
              palette,
              hint: 'New password',
              icon: Icons.lock_outline,
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Password is required';
              if (v.length < 6) return 'At least 6 characters';
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: controller.confirmPasswordController,
            obscureText: true,
            decoration: _inputDecoration(
              palette,
              hint: 'Confirm password',
              icon: Icons.lock_outline,
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Confirm password';
              if (v != controller.newPasswordController.text) {
                return 'Passwords do not match';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          Obx(() => ElevatedButton(
                onPressed:
                    controller.isLoading.value ? null : controller.resetPassword,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: controller.isLoading.value
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Reset Password',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              )),
        ],
      ),
    );
  }

  Widget _successStep(BuildContext context, AppPalette palette) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_circle_rounded,
              size: 56, color: AppColors.success),
        ),
        const SizedBox(height: 20),
        Text(
          'Password Reset!',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: palette.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Your password has been reset successfully. Redirecting to login...',
          textAlign: TextAlign.center,
          style: TextStyle(color: palette.textSecondary),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(
    AppPalette palette, {
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: palette.textSecondary),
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
