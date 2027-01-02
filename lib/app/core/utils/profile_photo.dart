import '../../data/models/user_model.dart';

/// Profile photo priority for the website:
/// 1. uploaded Cloudinary profile image from the backend user
/// 2. existing Firebase profile photo URL
/// 3. empty string, which means the UI shows the default initials avatar
String resolveProfilePhotoUrl(UserModel? user, String? firebasePhotoUrl) {
  final uploaded = user?.avatar?.url?.trim() ?? '';
  if (uploaded.isNotEmpty) return uploaded;
  final firebase = firebasePhotoUrl?.trim() ?? '';
  if (firebase.isNotEmpty) return firebase;
  return '';
}
