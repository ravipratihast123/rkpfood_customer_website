import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/utils/safe_snackbar.dart';
import '../../data/repositories/review_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/session_manager.dart';

class AddReviewController extends GetxController {
  final ReviewRepository _reviewRepo = ReviewRepository();
  final ImagePicker _picker = ImagePicker();

  final RxDouble rating = 0.0.obs;
  final titleController = TextEditingController();
  final commentController = TextEditingController();
  final RxList<String> selectedImages = <String>[].obs;
  final RxBool isSubmitting = false.obs;

  String? productId;
  String? orderId;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments as Map<String, dynamic>?;
    productId = args?['productId'];
    orderId = args?['orderId'];
  }

  @override
  void onClose() {
    titleController.dispose();
    commentController.dispose();
    super.onClose();
  }

  Future<void> pickImages() async {
    if (selectedImages.length >= 5) {
      Get.snackbar('Limit', 'Maximum 5 images allowed',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    final images = await _picker.pickMultiImage(
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );

    if (images.isNotEmpty) {
      final remaining = 5 - selectedImages.length;
      final toAdd = images.take(remaining).map((e) => e.path).toList();
      selectedImages.addAll(toAdd);
    }
  }

  void removeImage(int index) {
    if (index >= 0 && index < selectedImages.length) {
      selectedImages.removeAt(index);
    }
  }

  Future<void> submitReview() async {
    if (productId == null) {
      showSafeSnackbar('Error', 'Product not found');
      return;
    }

    final loggedIn = Get.isRegistered<SessionManager>() &&
        Get.find<SessionManager>().hasActiveSession;
    if (!loggedIn) {
      showSafeSnackbar('Sign in required', 'Please sign in to review this product');
      Get.toNamed(AppRoutes.login);
      return;
    }

    if (rating.value == 0) {
      showSafeSnackbar('Rating missing', 'Please select a rating');
      return;
    }

    isSubmitting.value = true;
    try {
      await _reviewRepo.createReview(
        productId: productId!,
        rating: rating.value,
        title: titleController.text.trim().isEmpty ? null : titleController.text.trim(),
        comment: commentController.text.trim().isEmpty ? null : commentController.text.trim(),
        imagePaths: selectedImages.isEmpty ? null : selectedImages.toList(),
      );

      showSafeSnackbar('Thank you', 'Review submitted successfully');
      Get.back(result: true);
    } catch (e) {
      // Show the backend reason (for example: only delivered orders can be
      // reviewed) instead of a generic failure message.
      var message = 'Failed to submit review';
      if (e is DioException) {
        final data = e.response?.data;
        if (data is Map && data['message'] != null) {
          message = data['message'].toString();
        }
      }
      showSafeSnackbar('Review not submitted', message);
    } finally {
      isSubmitting.value = false;
    }
  }
}
