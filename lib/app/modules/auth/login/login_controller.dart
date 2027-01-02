import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/utils/safe_snackbar.dart';
import '../auth_controller.dart';
import '../../../services/session_manager.dart';

class LoginController extends GetxController {
  final AuthController _auth = Get.find<AuthController>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final RxBool isLoading = false.obs;
  final RxBool isGoogleLoading = false.obs;
  final RxBool obscurePassword = true.obs;

  @override
  void onInit() {
    super.onInit();
    if (kIsWeb) {
      Future<void>.microtask(_completeGoogleRedirect);
    }
    if (_auth.sessionStatus.value == SessionStatus.sessionExpired) {
      Future<void>.microtask(() => showSafeSnackbar(
            'Session expired',
            'Please login again.',
            backgroundColor: Colors.red.shade50,
            colorText: Colors.red,
          ));
    }
  }

  Future<void> _completeGoogleRedirect() async {
    final result = await _auth.completePendingGoogleRedirect();
    if (result == null) return;
    if (result['success'] == true) {
      Get.offAllNamed(_auth.consumePostLoginRoute());
      return;
    }
    if (result['cancelled'] != true) {
      showSafeSnackbar(
        'Google Sign-In Failed',
        result['message']?.toString() ?? 'Something went wrong',
      );
    }
  }

  void togglePasswordVisibility() => obscurePassword.toggle();

  Future<void> login() async {
    if (isLoading.value || isGoogleLoading.value) return;
    if (!formKey.currentState!.validate()) return;
    isLoading.value = true;
    try {
      final result = await _auth.loginWithEmail(
        email: emailController.text.trim(),
        password: passwordController.text,
      );
      if (result['success'] == true) {
        Get.offAllNamed(_auth.consumePostLoginRoute());
      } else {
        showSafeSnackbar(
          'Login Failed',
          result['message']?.toString() ?? 'Something went wrong',
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red,
        );
      }
    } catch (e) {
      showSafeSnackbar('Error', 'An unexpected error occurred');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loginWithGoogle() async {
    if (isGoogleLoading.value || isLoading.value) return;
    isGoogleLoading.value = true;
    try {
      final result = await _auth.signInWithGoogle();
      if (result['success'] == true) {
        Get.offAllNamed(_auth.consumePostLoginRoute());
      } else if (result['redirecting'] == true) {
        // The browser is redirecting to Google; do not show an error snackbar.
      } else {
        showSafeSnackbar(
          result['cancelled'] == true
              ? 'Google Sign-In Cancelled'
              : 'Google Sign-In Failed',
          result['message']?.toString() ?? 'Something went wrong',
        );
      }
    } catch (e) {
      showSafeSnackbar('Error', 'Google sign-in failed');
    } finally {
      isGoogleLoading.value = false;
    }
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
