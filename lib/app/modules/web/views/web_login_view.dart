import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../../auth/login/login_controller.dart';
import '../widgets/web_shell.dart';
import '../widgets/web_theme.dart';

/// Website login page. Uses the existing LoginController (same backend API and
/// session handling as the mobile app).
class WebLoginView extends GetView<LoginController> {
  const WebLoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return WebShell(
      child: WebContainer(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 760;
                final form = _AuthFormCard(
                  title: 'Welcome back',
                  subtitle: 'Sign in to continue shopping, track orders and use your wallet.',
                  children: [
                    Form(
                      key: controller.formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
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
                          const SizedBox(height: 14),
                          Obx(
                            () => TextFormField(
                              controller: controller.passwordController,
                              obscureText: controller.obscurePassword.value,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => controller.login(),
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  onPressed: controller.togglePasswordVisibility,
                                  icon: Icon(
                                    controller.obscurePassword.value
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if ((value ?? '').isEmpty) {
                                  return 'Password is required';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () =>
                                  Get.toNamed(AppRoutes.forgotPassword),
                              child: const Text(
                                'Forgot password?',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Obx(
                            () => SizedBox(
                              height: 48,
                              child: FilledButton(
                                onPressed: controller.isLoading.value ||
                                        controller.isGoogleLoading.value
                                    ? null
                                    : controller.login,
                                style: FilledButton.styleFrom(
                                  backgroundColor: WebColors.amber,
                                  foregroundColor: WebColors.navy,
                                  disabledBackgroundColor:
                                      const Color(0xFFE2E8F0),
                                  textStyle: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                child: Text(
                                  controller.isLoading.value
                                      ? 'Signing in...'
                                      : 'Sign in',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Row(
                            children: [
                              Expanded(
                                child: Divider(color: Color(0xFFE2E8F0)),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  'or',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: WebColors.muted,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Divider(color: Color(0xFFE2E8F0)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Obx(
                            () => SizedBox(
                              height: 48,
                              child: OutlinedButton.icon(
                                onPressed: controller.isLoading.value ||
                                        controller.isGoogleLoading.value
                                    ? null
                                    : controller.loginWithGoogle,
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: WebColors.text,
                                  side: const BorderSide(
                                    color: Color(0xFFCBD5E1),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                icon: controller.isGoogleLoading.value
                                    ? const Icon(
                                        Icons.hourglass_top_rounded,
                                        size: 18,
                                        color: WebColors.muted,
                                      )
                                    : const Icon(
                                        Icons.g_mobiledata_rounded,
                                        size: 26,
                                        color: Colors.red,
                                      ),
                                label: Text(
                                  controller.isGoogleLoading.value
                                      ? 'Signing in with Google...'
                                      : 'Continue with Google',
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'New to R.K.P Food?',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: WebColors.muted,
                                ),
                              ),
                              TextButton(
                                onPressed: () =>
                                    Get.offNamed(AppRoutes.register),
                                child: const Text('Create an account'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
                const promo = _AuthPromoPanel(
                  title: 'Shop smarter on R.K.P Food',
                  points: [
                    'Fresh groceries from verified sellers',
                    'Secure payments with Razorpay, Wallet and COD',
                    'Live order tracking and GST invoices',
                  ],
                );
                if (stacked) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [form, const SizedBox(height: 20), promo],
                  );
                }
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Expanded(child: promo),
                      const SizedBox(width: 22),
                      Expanded(child: form),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthFormCard extends StatelessWidget {
  const _AuthFormCard({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return WebPanel(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: WebColors.text,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 13.5,
              color: WebColors.muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 22),
          ...children,
        ],
      ),
    );
  }
}

class _AuthPromoPanel extends StatelessWidget {
  const _AuthPromoPanel({required this.title, required this.points});

  final String title;
  final List<String> points;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [WebColors.greenDark, WebColors.green],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: WebColors.orange,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.shopping_basket_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 16),
          for (final point in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: WebColors.orange,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      point,
                      style: const TextStyle(
                        color: WebColors.greenSoft,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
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

/// Shared auth layout widgets used by the register page as well.
class WebAuthScaffold extends StatelessWidget {
  const WebAuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.form,
    required this.promoTitle,
    required this.promoPoints,
  });

  final String title;
  final String subtitle;
  final Widget form;
  final String promoTitle;
  final List<String> promoPoints;

  @override
  Widget build(BuildContext context) {
    return WebShell(
      child: WebContainer(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final formCard = _AuthFormCard(
                  title: title,
                  subtitle: subtitle,
                  children: [form],
                );
                final promo = _AuthPromoPanel(
                  title: promoTitle,
                  points: promoPoints,
                );
                if (constraints.maxWidth < 760) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [formCard, const SizedBox(height: 20), promo],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: formCard),
                    const SizedBox(width: 22),
                    Expanded(child: promo),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
