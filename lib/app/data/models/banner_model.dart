import '../../core/utils/image_url.dart';

class BannerModel {
  final String? id;
  final String title;
  final String subtitle;
  final String description;
  final String imageUrl;
  final String mobileImageUrl;
  final String? link;
  final String? externalUrl;
  final String ctaText;
  final String type;
  final String position;
  final String placement;
  final String targetType;
  final String? targetId;
  final int priority;
  final int sortOrder;
  final String status;

  BannerModel({
    this.id,
    required this.title,
    required this.imageUrl,
    this.subtitle = '',
    this.description = '',
    this.mobileImageUrl = '',
    this.link,
    this.externalUrl,
    this.ctaText = '',
    this.type = 'home',
    this.position = 'top',
    this.placement = 'home_carousel',
    this.targetType = 'none',
    this.targetId,
    this.priority = 0,
    this.sortOrder = 0,
    this.status = 'published',
  });

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    final image = json['image'];
    final rawUrl =
        image is Map ? (image['secureUrl'] ?? image['url'])?.toString() : null;
    final mobile = json['mobileImage'];
    final rawMobileUrl =
        mobile is Map ? (mobile['secureUrl'] ?? mobile['url'])?.toString() : null;
    final targetId = json['targetId'];
    return BannerModel(
      id: json['_id'] ?? json['id'],
      title: (json['title'] ?? 'Offer').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      imageUrl: displayImageUrl(rawUrl),
      mobileImageUrl: displayImageUrl(rawMobileUrl),
      link: json['link']?.toString(),
      externalUrl: json['externalUrl']?.toString(),
      ctaText: (json['ctaText'] ?? '').toString(),
      type: (json['type'] ?? 'home').toString(),
      position: (json['position'] ?? 'top').toString(),
      placement: (json['placement'] ?? 'home_carousel').toString(),
      targetType: (json['targetType'] ?? 'none').toString(),
      targetId: targetId?.toString(),
      priority: (json['priority'] as num?)?.toInt() ?? 0,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      status: (json['status'] ?? 'published').toString(),
    );
  }

  /// Image to show for the current screen width.
  String imageForWidth(double width) {
    if (width < 600 && mobileImageUrl.isNotEmpty) return mobileImageUrl;
    return imageUrl;
  }

  /// Best destination for a tap.
  String? get destinationUrl {
    final external = externalUrl?.trim() ?? '';
    if (external.isNotEmpty) return external;
    final legacy = link?.trim() ?? '';
    if (legacy.isNotEmpty) return legacy;
    return null;
  }

  bool get hasValidImage => imageUrl.startsWith('http');
}
