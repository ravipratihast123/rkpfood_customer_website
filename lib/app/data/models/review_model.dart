class ReviewModel {
  final String? id;
  final String? userId;
  final String? userName;
  final String? userAvatar;
  final String? productId;
  final double rating;
  final String? title;
  final String? comment;
  final List<String> images;
  final String? sellerReply;
  final DateTime? createdAt;
  final bool isVerifiedPurchase;

  ReviewModel({
    this.id, this.userId, this.userName, this.userAvatar, this.productId,
    this.rating = 0.0, this.title, this.comment, this.images = const [],
    this.sellerReply, this.createdAt, this.isVerifiedPurchase = false,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) => ReviewModel(
    id: json['_id'] ?? json['id'],
    userId: json['user'] is String ? json['user'] : (json['user'] is Map ? json['user']['_id'] : null),
    userName: json['user'] is Map ? json['user']['name'] : json['userName'],
    userAvatar: json['user'] is Map
        ? (json['user']['avatar'] is Map
            ? (json['user']['avatar']['secureUrl'] ?? json['user']['avatar']['url'])
            : (json['user']['profileImage'] is Map
                ? (json['user']['profileImage']['secureUrl'] ?? json['user']['profileImage']['url'])
                : null))
        : null,
    productId: json['product'] is String ? json['product'] : (json['product'] is Map ? json['product']['_id'] : null),
    rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
    title: json['title'],
    comment: json['comment'],
    images: (json['images'] as List?)
            ?.map((e) => e is Map ? (e['secureUrl'] ?? e['url'] ?? '') : e.toString())
            .where((url) => url.isNotEmpty)
            .toList()
            .cast<String>() ??
        [],
    sellerReply: json['sellerReply'] is Map
        ? json['sellerReply']['message']?.toString()
        : json['sellerReply']?.toString(),
    createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'] ?? '') : null,
    isVerifiedPurchase: json['isVerifiedPurchase'] ?? false,
  );
}

class ReviewStats {
  final double average;
  final int total;
  final Map<int, int> distribution;

  ReviewStats({this.average = 0.0, this.total = 0, this.distribution = const {}});

  factory ReviewStats.fromJson(Map<String, dynamic> json) => ReviewStats(
    average: (json['average'] ?? json['averageRating'] as num?)?.toDouble() ?? 0.0,
    total: json['total'] ?? json['totalReviews'] ?? 0,
    distribution: (json['distribution'] as Map?)?.map((k, v) => MapEntry(int.tryParse(k.toString()) ?? 0, (v as num?)?.toInt() ?? 0)) ?? {},
  );
}

class NotificationModel {
  final String? id;
  final String? title;
  final String? body;
  final String? type;
  final Map<String, dynamic>? data;
  final bool isRead;
  final DateTime? createdAt;

  NotificationModel({this.id, this.title, this.body, this.type, this.data, this.isRead = false, this.createdAt});

  factory NotificationModel.fromJson(Map<String, dynamic> json) => NotificationModel(
    id: json['_id'] ?? json['id'],
    title: json['title'],
    body: json['body'] ?? json['message'],
    type: json['type'],
    data: json['data'] is Map ? Map<String, dynamic>.from(json['data']) : null,
    isRead: json['isRead'] ?? false,
    createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
  );
}
