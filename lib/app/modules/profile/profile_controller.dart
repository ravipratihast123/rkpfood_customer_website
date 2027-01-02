import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:get/get.dart' hide FormData, MultipartFile;
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart' hide Response;
import '../../data/models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/api_client.dart';
import '../../core/constants/api_constants.dart';
import '../../core/utils/safe_snackbar.dart';
import '../../services/storage_service.dart';
import '../../routes/app_routes.dart';

class ProfileController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();
  final ApiClient _api = Get.find<ApiClient>();
  final StorageService _storage = Get.find<StorageService>();
  final ImagePicker _picker = ImagePicker();

  Rx<UserModel?> get user => _authService.currentUser;
  final RxBool isLoading = false.obs;
  final RxBool isUpdating = false.obs;
  final RxBool isAvatarUploading = false.obs;
  final RxBool isDarkMode = false.obs;

  // Edit profile controllers
  final nameController = TextEditingController();
  final phoneController = TextEditingController();

  void _clearOnLogout() {
    if (Get.isRegistered<ProfileController>()) {
      Get.delete<ProfileController>(force: true);
    }
  }

  @override
  void onInit() {
    super.onInit();
    _authService.onSessionCleared = _clearOnLogout;
    isDarkMode.value = _storage.darkMode.value;
    _loadProfile();
  }

  @override
  void onClose() {
    if (identical(_authService.onSessionCleared, _clearOnLogout)) {
      _authService.onSessionCleared = null;
    }
    nameController.dispose();
    phoneController.dispose();
    super.onClose();
  }

  Future<void> _loadProfile() async {
    isLoading.value = true;
    try {
      await _authService.fetchProfile();
    } catch (_) {}
    finally {
      isLoading.value = false;
    }
  }

  void initEditForm() {
    nameController.text = user.value?.name ?? '';
    phoneController.text = user.value?.phone ?? '';
  }

  Future<void> updateProfile() async {
    if (nameController.text.trim().isEmpty) {
      showSafeSnackbar('Error', 'Name is required');
      return;
    }

    isUpdating.value = true;
    try {
      final response = await _api.put(ApiConstants.updateProfile, data: {
        'name': nameController.text.trim(),
        'phone': phoneController.text.trim().isEmpty ? null : phoneController.text.trim(),
      });

      if (response.data['success'] == true) {
        final updatedUser = UserModel.fromJson(response.data['data']);
        _storage.userData = updatedUser.toJson();
        _authService.currentUser.value = updatedUser;
        Get.back();
        showSafeSnackbar('Success', 'Profile updated successfully',
            backgroundColor: Colors.green.withValues(alpha: 0.1));
      }
    } catch (e) {
      showSafeSnackbar('Error', 'Failed to update profile');
    } finally {
      isUpdating.value = false;
    }
  }

  /// Lets the shopper pick a new profile photo, compresses it (512px, JPEG 80)
  /// and only then uploads it.
  Future<void> updateAvatar() async {
    if (isAvatarUploading.value) return;

    final source = await _pickAvatarSource();
    if (source == null) return;

    final image = await _picker.pickImage(
      source: source,
      maxWidth: 2000,
      maxHeight: 2000,
    );
    if (image == null) return;

    isAvatarUploading.value = true;
    try {
      final original = await image.readAsBytes();
      final compressed = await _compressAvatar(original);

      final formData = FormData.fromMap({
        'image': MultipartFile.fromBytes(
          compressed,
          filename: 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg',
          contentType: DioMediaType('image', 'jpeg'),
        ),
        'folder': 'avatars',
      });

      final uploadRes = await _api.upload(ApiConstants.uploadImage, formData);
      if (uploadRes.data['success'] != true) {
        throw Exception('Image upload failed');
      }

      final imgData = uploadRes.data['data'];
      final publicId = imgData['publicId'];
      final secureUrl = imgData['secureUrl'] ?? imgData['url'];
      if (secureUrl == null) throw Exception('Image upload failed');

      final response = await _api.put(ApiConstants.updateProfile, data: {
        'profileImage': {
          'publicId': publicId,
          'secureUrl': secureUrl,
        }
      });

      if (response.data['success'] == true) {
        final updatedUser = UserModel.fromJson(response.data['data']);
        _storage.userData = updatedUser.toJson();
        _authService.currentUser.value = updatedUser;
        showSafeSnackbar(
          'Photo updated',
          'Compressed ${_formatBytes(original.length)} → ${_formatBytes(compressed.length)}',
          backgroundColor: Colors.green.withValues(alpha: 0.1),
        );
      } else {
        throw Exception('Profile update failed');
      }
    } catch (e) {
      showSafeSnackbar('Error', 'Could not update your photo. Please try again.');
    } finally {
      isAvatarUploading.value = false;
    }
  }

  Future<ImageSource?> _pickAvatarSource() async {
    final ctx = Get.context;
    if (ctx == null) return null;

    return Get.bottomSheet<ImageSource>(
      SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Get.back(result: ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Get.back(result: ImageSource.camera),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
      backgroundColor: Theme.of(ctx).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    );
  }

  /// Resizes to 512px and re-encodes as JPEG at quality 80 before upload.
  Future<Uint8List> _compressAvatar(Uint8List original) async {
    try {
      final compressed = await FlutterImageCompress.compressWithList(
        original,
        minWidth: 512,
        minHeight: 512,
        quality: 80,
        format: CompressFormat.jpeg,
      );
      if (compressed.isNotEmpty && compressed.length < original.length) {
        return compressed;
      }
    } catch (_) {
      // Fall through to the original bytes if the platform cannot compress.
    }
    return original;
  }

  String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }

  void toggleDarkMode(bool value) {
    isDarkMode.value = value;
    // StorageService persists the choice and the app theme reacts to it.
    _storage.darkMode.value = value;
  }

  Future<void> logout() async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _authService.logout();
    }
  }

  void goToOrders() => Get.toNamed(AppRoutes.orders);
  void goToWishlist() => Get.toNamed(AppRoutes.wishlist);
  void goToAddresses() => Get.toNamed(AppRoutes.address);
  void goToWallet() => Get.toNamed(AppRoutes.wallet);
  void goToScratchWin() => Get.toNamed(AppRoutes.scratchCards);
  void goToNotifications() => Get.toNamed(AppRoutes.notifications);
  void goToSupport() => Get.toNamed(AppRoutes.support);
  void goToEditProfile() {
    initEditForm();
    Get.toNamed(AppRoutes.editProfile);
  }
}
