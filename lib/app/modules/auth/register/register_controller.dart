import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/utils/safe_snackbar.dart';
import '../auth_controller.dart';

class RegisterController extends GetxController {
  final AuthController _auth = Get.find<AuthController>();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final RxBool isLoading = false.obs;
  final RxBool obscurePassword = true.obs;
  final RxBool obscureConfirm = true.obs;

  Future<void> register() async {
    if (!formKey.currentState!.validate()) return;
    isLoading.value = true;
    try {
      final result = await _auth.registerWithEmail(
        name: nameController.text.trim(),
        email: emailController.text.trim(),
        password: passwordController.text,
        phone: phoneController.text.trim().isEmpty
            ? null
            : phoneController.text.trim(),
      );
      if (result['success'] == true) {
        Get.offAllNamed(_auth.consumePostLoginRoute());
      } else {
        showSafeSnackbar(
          'Registration Failed',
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

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}
