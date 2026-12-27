import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/repositories/review_repository.dart';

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
      Get.snackbar('Error', 'Product not found', snackPosition: SnackPosition.BOTTOM);
      return;
    }

    if (rating.value == 0) {
      Get.snackbar('Error', 'Please select a rating', snackPosition: SnackPosition.BOTTOM);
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

      Get.back(result: true);
      Get.snackbar('Success', 'Review submitted successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.withValues(alpha: 0.1));
    } catch (e) {
      Get.snackbar('Error', 'Failed to submit review',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isSubmitting.value = false;
    }
  }
}
