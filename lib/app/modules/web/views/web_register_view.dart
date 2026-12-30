import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../../auth/register/register_controller.dart';
import '../widgets/web_theme.dart';
import 'web_login_view.dart';

/// Website registration page. Uses the existing RegisterController.
class WebRegisterView extends GetView<RegisterController> {
  const WebRegisterView({super.key});

  @override
  Widget build(BuildContext context) {
    return WebAuthScaffold(
      title: 'Create your account',
      subtitle:
          'Register with your email to start shopping, save addresses and track orders.',
      promoTitle: 'Join thousands of happy shoppers',
      promoPoints: const [
        'One account for cart, orders, wallet and wishlist',
        'Secure sign-in with email and password',
        'Fast delivery from verified local sellers',
      ],
      form: Form(
        key: controller.formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: controller.nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (value) {
                if ((value ?? '').trim().length < 2) {
                  return 'Enter your full name (min 2 characters)';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: controller.emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Email address',
                prefixIcon: Icon(Icons.alternate_email_rounded),
              ),
              validator: (value) {
                final email = (value ?? '').trim();
                if (email.isEmpty) return 'Email is required';
                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$')
                    .hasMatch(email)) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: controller.phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Phone number (optional)',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (value) {
                final phone = (value ?? '').trim();
                if (phone.isEmpty) return null;
                if (!RegExp(r'^[0-9+\-\s()]{7,20}$').hasMatch(phone)) {
                  return 'Enter a valid phone number';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            Obx(
              () => TextFormField(
                controller: controller.passwordController,
                obscureText: controller.obscurePassword.value,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    onPressed: () => controller.obscurePassword.toggle(),
                    icon: Icon(
                      controller.obscurePassword.value
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) {
                  final password = value ?? '';
                  if (password.length < 6) {
                    return 'Password must be at least 6 characters';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 12),
            Obx(
              () => TextFormField(
                controller: controller.confirmPasswordController,
                obscureText: controller.obscureConfirm.value,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => controller.register(),
                decoration: InputDecoration(
                  labelText: 'Confirm password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    onPressed: () => controller.obscureConfirm.toggle(),
                    icon: Icon(
                      controller.obscureConfirm.value
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) {
                  if ((value ?? '') != controller.passwordController.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: 18),
            Obx(
              () => SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed:
                      controller.isLoading.value ? null : controller.register,
                  style: FilledButton.styleFrom(
                    backgroundColor: WebColors.amber,
                    foregroundColor: WebColors.navy,
                    disabledBackgroundColor: const Color(0xFFE2E8F0),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: Text(
                    controller.isLoading.value
                        ? 'Creating account...'
                        : 'Create account',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Already have an account?',
                  style: TextStyle(fontSize: 13, color: WebColors.muted),
                ),
                TextButton(
                  onPressed: () => Get.offNamed(AppRoutes.login),
                  child: const Text('Sign in'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
