import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../data/models/order_model.dart';
import '../../data/models/review_model.dart';
import '../../data/repositories/order_repository.dart';
import '../../data/repositories/review_repository.dart';
import '../../core/utils/image_url.dart';
import '../../routes/app_routes.dart';
import '../../services/session_manager.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shimmer_loading.dart';

class ReviewsView extends StatefulWidget {
  const ReviewsView({super.key});

  @override
  State<ReviewsView> createState() => _ReviewsViewState();
}

class _ReviewsViewState extends State<ReviewsView> {
  final ReviewRepository _reviewRepo = ReviewRepository();
  final OrderRepository _orderRepo = OrderRepository();

  String? _productId;
  bool _isLoading = true;
  bool _canReview = false;
  String? _reviewOrderId;
  List<ReviewModel> _reviews = [];
  ReviewStats? _stats;
  String? _error;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is Map<String, dynamic>) {
      _productId = args['productId']?.toString();
    } else if (args is String) {
      _productId = args;
    }
    _loadReviews();
    _checkCanReview();
  }

  /// A review needs a delivered order that contains this product.
  /// This mirrors the server rule so the form opens only for eligible buyers.
  Future<void> _checkCanReview() async {
    final productId = _productId;
    if (productId == null || productId.isEmpty) return;
    final loggedIn = Get.isRegistered<SessionManager>() &&
        Get.find<SessionManager>().hasActiveSession;
    if (!loggedIn) return;
    try {
      final result = await _orderRepo.getOrders(status: 'delivered', limit: 50);
      final orders = ((result['orders'] as List?) ?? const [])
          .whereType<OrderModel>();
      for (final order in orders) {
        final matches = order.items.any((item) => item.productId == productId);
        if (matches) {
          if (!mounted) return;
          setState(() {
            _canReview = true;
            _reviewOrderId = order.id;
          });
          return;
        }
      }
    } catch (_) {
      // Keep the button hidden when eligibility cannot be confirmed.
    }
  }

  Future<void> _loadReviews() async {
    if (_productId == null || _productId!.isEmpty) {
      setState(() {
        _isLoading = false;
        _error = 'Product ID missing';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _reviewRepo.getProductReviews(_productId!),
        _reviewRepo.getReviewStats(_productId!),
      ]);
      if (!mounted) return;
      final reviewsMap = results[0] as Map<String, dynamic>;
      setState(() {
        _reviews = (reviewsMap['reviews'] as List<ReviewModel>?) ?? [];
        _stats = results[1] as ReviewStats;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Failed to load reviews';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Customer Reviews')),
      body: _isLoading
          ? const ShimmerListLoading(count: 6)
          : _error != null
              ? EmptyStateWidget(
                  icon: Icons.rate_review_outlined,
                  title: _error!,
                  buttonText: 'Retry',
                  onPressed: _loadReviews,
                )
              : RefreshIndicator(
                  onRefresh: _loadReviews,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_stats != null) _buildStatsCard(_stats!),
                      const SizedBox(height: 16),
                      if (_reviews.isEmpty)
                        const EmptyStateWidget(
                          icon: Icons.reviews_outlined,
                          title: 'No reviews yet',
                          subtitle: 'Be the first verified buyer to review this product.',
                        )
                      else
                        ..._reviews.map(_buildReviewTile),
                    ],
                  ),
                ),
      floatingActionButton: (_productId != null &&
              _productId!.isNotEmpty &&
              _canReview &&
              _reviewOrderId != null)
          ? FloatingActionButton.extended(
              onPressed: () async {
                final result = await Get.toNamed(
                  AppRoutes.addReview,
                  arguments: {
                    'productId': _productId,
                    'orderId': _reviewOrderId,
                  },
                );
                if (result == true) {
                  _loadReviews();
                }
              },
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Write Review'),
            )
          : null,
    );
  }

  Widget _buildStatsCard(ReviewStats stats) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stats.average.toStringAsFixed(1),
                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                ),
                RatingBarIndicator(
                  rating: stats.average,
                  itemBuilder: (_, __) => const Icon(Icons.star, color: AppColors.starFilled),
                  itemSize: 18,
                  unratedColor: AppColors.starEmpty,
                ),
                const SizedBox(height: 4),
                Text(
                  '${stats.total} ${stats.total == 1 ? 'review' : 'reviews'}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewTile(ReviewModel review) {
    final dateText = review.createdAt != null
        ? DateFormat('dd MMM yyyy').format(review.createdAt!)
        : '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    review.userName ?? 'Customer',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (review.isVerifiedPurchase)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Verified Purchase',
                      style: TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                RatingBarIndicator(
                  rating: review.rating,
                  itemBuilder: (_, __) => const Icon(Icons.star, color: AppColors.starFilled),
                  itemSize: 16,
                  unratedColor: AppColors.starEmpty,
                ),
                if (dateText.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(dateText, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ],
              ],
            ),
            if (review.title != null && review.title!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(review.title!, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
            if (review.comment != null && review.comment!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(review.comment!, style: const TextStyle(color: AppColors.textSecondary)),
            ],
            if (review.images.isNotEmpty) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 64,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: review.images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, index) => ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CachedNetworkImage(
                      imageUrl: displayImageUrl(review.images[index]),
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        width: 64,
                        height: 64,
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.image_not_supported_outlined, size: 20),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (review.sellerReply != null && review.sellerReply!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Seller reply: ${review.sellerReply}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
