import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../services/auth_service.dart';
import '../../../routes/app_routes.dart';
import '../../../core/utils/safe_snackbar.dart';

class ForgotPasswordController extends GetxController {
  ForgotPasswordController({AuthService? auth}) : _auth = auth ?? Get.find<AuthService>();

  final AuthService _auth;

  final emailController = TextEditingController();
  final otpController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final formKey = GlobalKey<FormState>();

  final RxInt step = 0.obs; // 0: email, 1: otp, 2: new password, 3: success
  final RxBool isLoading = false.obs;
  final RxString email = ''.obs;
  final RxString resetToken = ''.obs;
  final RxInt resendCooldown = 0.obs;

  String get maskedEmail {
    final e = email.value;
    if (e.isEmpty || !e.contains('@')) return e;
    final parts = e.split('@');
    final name = parts[0];
    final domain = parts[1];
    if (name.length <= 2) return '${name[0]}***@$domain';
    return '${name.substring(0, 2)}***@$domain';
  }

  Future<void> sendOtp() async {
    if (!formKey.currentState!.validate()) return;
    isLoading.value = true;
    try {
      final result = await _auth.sendPasswordResetOtp(emailController.text.trim());
      if (result['success'] == true) {
        email.value = emailController.text.trim();
        step.value = 1;
        startResendCooldown();
        showSafeSnackbar('Success', result['message'] ?? 'OTP sent', backgroundColor: Colors.green.shade50, colorText: Colors.green);
      } else {
        showSafeSnackbar('Error', result['message'] ?? 'Failed to send OTP');
      }
    } catch (e) {
      showSafeSnackbar('Error', 'Something went wrong');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> verifyOtp() async {
    final code = otpController.text.trim();
    if (code.length != 6 || !RegExp(r'^\d{6}$').hasMatch(code)) {
      showSafeSnackbar('Error', 'Enter a valid 6-digit OTP');
      return;
    }
    isLoading.value = true;
    try {
      final result = await _auth.verifyPasswordResetOtp(email.value, code);
      if (result['success'] == true) {
        resetToken.value = result['resetToken'] ?? '';
        step.value = 2;
      } else {
        showSafeSnackbar('Error', result['message'] ?? 'Invalid OTP');
      }
    } catch (e) {
      showSafeSnackbar('Error', 'Something went wrong');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resendOtp() async {
    if (resendCooldown.value > 0) return;
    isLoading.value = true;
    try {
      final result = await _auth.sendPasswordResetOtp(email.value);
      if (result['success'] == true) {
        startResendCooldown();
        showSafeSnackbar('Success', 'OTP resent', backgroundColor: Colors.green.shade50, colorText: Colors.green);
      } else {
        showSafeSnackbar('Error', result['message'] ?? 'Failed to resend OTP');
      }
    } catch (e) {
      showSafeSnackbar('Error', 'Something went wrong');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resetPassword() async {
    if (!formKey.currentState!.validate()) return;
    if (newPasswordController.text != confirmPasswordController.text) {
      showSafeSnackbar('Error', 'Passwords do not match');
      return;
    }
    isLoading.value = true;
    try {
      final result = await _auth.resetPasswordWithOtp(email.value, resetToken.value, newPasswordController.text);
      if (result['success'] == true) {
        step.value = 3;
        Future.delayed(const Duration(seconds: 2), () {
          Get.offAllNamed(AppRoutes.login);
        });
      } else {
        showSafeSnackbar('Error', result['message'] ?? 'Failed to reset password');
      }
    } catch (e) {
      showSafeSnackbar('Error', 'Something went wrong');
    } finally {
      isLoading.value = false;
    }
  }

  void startResendCooldown() {
    resendCooldown.value = 30;
    _tick();
  }

  void _tick() {
    if (resendCooldown.value <= 0) return;
    Future.delayed(const Duration(seconds: 1), () {
      resendCooldown.value -= 1;
      if (resendCooldown.value > 0) _tick();
    });
  }

  void goBack() {
    if (step.value > 0 && step.value < 3) {
      step.value -= 1;
    } else {
      Get.back();
    }
  }

  @override
  void onClose() {
    emailController.dispose();
    otpController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}
