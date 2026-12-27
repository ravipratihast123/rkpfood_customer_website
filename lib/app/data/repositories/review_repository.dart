import 'package:get/get.dart' hide FormData, MultipartFile;
import 'package:dio/dio.dart' hide Response;
import '../../services/api_client.dart';
import '../../core/constants/api_constants.dart';
import '../models/review_model.dart';

class ReviewRepository {
  final ApiClient _api = Get.find<ApiClient>();

  Future<Map<String, dynamic>> getProductReviews(String productId, {int page = 1, int limit = 20}) async {
    final response = await _api.get('${ApiConstants.productReviews}/$productId', queryParameters: {'page': page, 'limit': limit});
    final reviews = (response.data['data'] as List?)?.map((e) => ReviewModel.fromJson(e)).toList() ?? [];
    return {'reviews': reviews, 'pagination': response.data['pagination']};
  }

  Future<ReviewStats> getReviewStats(String productId) async {
    final response = await _api.get('${ApiConstants.productReviews}/$productId/stats');
    return ReviewStats.fromJson(response.data['data'] ?? {});
  }

  Future<ReviewModel> createReview({
    required String productId,
    required double rating,
    String? title,
    String? comment,
    List<String>? imagePaths,
  }) async {
    final formData = FormData.fromMap({
      'productId': productId,
      'product': productId,
      'rating': rating,
      if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
      if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
    });

    if (imagePaths != null && imagePaths.isNotEmpty) {
      for (final path in imagePaths) {
        if (path.isNotEmpty) {
          formData.files.add(MapEntry('images', await MultipartFile.fromFile(path)));
        }
      }
    }

    final response = await _api.upload(ApiConstants.reviews, formData);
    return ReviewModel.fromJson(response.data['data']);
  }

  Future<void> deleteReview(String id) async {
    await _api.delete('${ApiConstants.reviews}/$id');
  }
}
