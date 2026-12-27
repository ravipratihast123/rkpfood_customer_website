import '../../core/utils/image_url.dart';

class ProductModel {
  final String? id;
  final String? name;
  final String? slug;
  final String? description;
  final CategoryInfo? category;
  final CategoryInfo? subcategory;
  final BrandInfo? brand;
  final SellerInfo? seller;
  final List<ImageModel> images;
  final List<VariantModel> variants;
  final String? sku;
  final int price; // in paise
  final int? compareAtPrice;
  final int? discount;
  final int stock;
  final double? weight;
  final DimensionsModel? dimensions;
  final String status;
  final String approvalStatus;
  final double rating;
  final int reviewCount;
  final Map<String, dynamic>? attributes;
  final List<ProductSpecification> specifications;
  final bool isFeatured;
  final bool isWishlisted;
  final DateTime? createdAt;

  ProductModel({
    this.id, this.name, this.slug, this.description,
    this.category, this.subcategory, this.brand, this.seller,
    this.images = const [], this.variants = const [],
    this.sku, this.price = 0, this.compareAtPrice, this.discount,
    this.stock = 0, this.weight, this.dimensions,
    this.status = 'active', this.approvalStatus = 'approved',
    this.rating = 0.0, this.reviewCount = 0, this.attributes,
    this.specifications = const [],
    this.isFeatured = false, this.isWishlisted = false, this.createdAt,
  });

  // Price in rupees
  double get priceInRupees => price / 100;
  double get compareAtPriceInRupees => (compareAtPrice ?? 0) / 100;
  int get discountPercentage {
    if (compareAtPrice != null && compareAtPrice! > price) {
      return (((compareAtPrice! - price) / compareAtPrice!) * 100).round();
    }
    return discount ?? 0;
  }
  bool get hasDiscount => discountPercentage > 0;
  bool get isInStock => stock > 0;
  String get mainImage =>
      images.isNotEmpty ? displayImageUrl(images.first.url) : '';

  /// Backend stores discount as `{ type: 'percentage'|'fixed', value: N }`.
  /// Only percentage discounts can be represented as an int percentage here;
  /// fixed discounts are derived from compareAtPrice instead.
  static int? _parseDiscount(dynamic raw) {
    if (raw is num) return raw.toInt();
    if (raw is Map) {
      if (raw['type'] == 'fixed') return null;
      return (raw['value'] as num?)?.toInt() ?? 0;
    }
    return null;
  }

  static List<ProductSpecification> _parseSpecifications(dynamic raw) {
    if (raw is! List) return const [];
    final list = raw
        .whereType<Map>()
        .map((e) => ProductSpecification.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    list.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    return list;
  }

  static Map<String, dynamic>? _parseAttributes(
    Map<String, dynamic> json,
    List<ProductSpecification> specs,
  ) {
    final map = <String, dynamic>{};
    final raw = json['attributes'];
    if (raw is Map) {
      map.addAll(Map<String, dynamic>.from(raw));
    } else if (raw is List) {
      for (final entry in raw) {
        if (entry is Map && entry['name'] != null) {
          map[entry['name'].toString()] = entry['value'];
        }
      }
    }
    for (final spec in specs) {
      final value = spec.displayValue.isNotEmpty
          ? spec.displayValue
          : (spec.value?.toString() ?? '');
      if (spec.label.trim().isEmpty || value.trim().isEmpty) continue;
      map.putIfAbsent(spec.label, () => value);
    }
    return map.isEmpty ? null : map;
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final specs = _parseSpecifications(json['specifications']);
    return ProductModel(
      id: json['_id'] ?? json['id'],
      name: json['name'],
      slug: json['slug'],
      description: json['description'],
      category: json['category'] is Map ? CategoryInfo.fromJson(json['category']) : null,
      subcategory: json['subcategory'] is Map ? CategoryInfo.fromJson(json['subcategory']) : null,
      brand: json['brand'] is Map ? BrandInfo.fromJson(json['brand']) : null,
      seller: json['seller'] is Map ? SellerInfo.fromJson(json['seller']) : null,
      images: (json['images'] as List?)?.map((e) => ImageModel.fromJson(e)).toList() ?? [],
      variants: _parseVariants(json['variants']),
      sku: json['sku'],
      price: json['price'] ?? 0,
      compareAtPrice: json['compareAtPrice'],
      discount: _parseDiscount(json['discount']),
      stock: json['stock'] ?? 0,
      weight: (json['weight'] as num?)?.toDouble(),
      dimensions: json['dimensions'] is Map ? DimensionsModel.fromJson(json['dimensions']) : null,
      status: json['status'] ?? 'active',
      approvalStatus: json['approvalStatus'] ?? 'approved',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: json['reviewCount'] ?? 0,
      attributes: _parseAttributes(json, specs),
      specifications: specs,
      isFeatured: json['isFeatured'] ?? false,
      isWishlisted: json['isWishlisted'] ?? false,
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
    );
  }

  /// Backend stores variants as groups: `{ name: 'Size', options: [...] }`.
  /// Each option becomes one selectable [VariantModel] whose id is the option id.
  /// Flat variant lists are still accepted.
  static List<VariantModel> _parseVariants(dynamic raw) {
    if (raw is! List) return const [];
    final result = <VariantModel>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final options = entry['options'];
      if (options is List) {
        final groupName = entry['name']?.toString();
        for (final option in options) {
          if (option is! Map) continue;
          final parsed = VariantModel.fromJson(Map<String, dynamic>.from(option));
          result.add(VariantModel(
            id: parsed.id,
            name: parsed.name,
            sku: parsed.sku,
            price: parsed.price,
            stock: parsed.stock,
            attributes: {
              if (groupName != null) 'group': groupName,
              ...?parsed.attributes,
            },
            images: parsed.images,
          ));
        }
      } else {
        result.add(VariantModel.fromJson(Map<String, dynamic>.from(entry)));
      }
    }
    return result;
  }

  Map<String, dynamic> toJson() => {
    '_id': id, 'name': name, 'slug': slug, 'description': description,
    'price': price, 'compareAtPrice': compareAtPrice, 'discount': discount,
    'stock': stock, 'sku': sku, 'status': status, 'rating': rating,
    'reviewCount': reviewCount, 'isFeatured': isFeatured,
    'images': images.map((e) => e.toJson()).toList(),
  };
}

class ProductSpecification {
  final String key;
  final String label;
  final String type;
  final dynamic value;
  final String displayValue;
  final int displayOrder;
  final bool isFilterable;

  ProductSpecification({
    required this.key,
    required this.label,
    this.type = 'text',
    this.value,
    this.displayValue = '',
    this.displayOrder = 0,
    this.isFilterable = false,
  });

  factory ProductSpecification.fromJson(Map<String, dynamic> json) {
    final rawDisplay = json['displayValue'];
    return ProductSpecification(
      key: (json['key'] ?? '').toString(),
      label: (json['label'] ?? json['key'] ?? '').toString(),
      type: (json['type'] ?? 'text').toString(),
      value: json['value'],
      displayValue: rawDisplay != null
          ? rawDisplay.toString()
          : (json['value'] == null ? '' : json['value'].toString()),
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      isFilterable: json['isFilterable'] == true,
    );
  }
}

class ImageModel {
  final String? url;
  final String? publicId;
  ImageModel({this.url, this.publicId});
  factory ImageModel.fromJson(Map<String, dynamic> json) =>
    ImageModel(url: json['url'] ?? json['secureUrl'], publicId: json['publicId']);
  Map<String, dynamic> toJson() => {'url': url, 'publicId': publicId};
}

class VariantModel {
  final String? id;
  final String? name;
  final String? sku;
  final int price;
  final int stock;
  final Map<String, dynamic>? attributes;
  final List<ImageModel> images;

  VariantModel({this.id, this.name, this.sku, this.price = 0, this.stock = 0, this.attributes, this.images = const []});

  double get priceInRupees => price / 100;

  factory VariantModel.fromJson(Map<String, dynamic> json) => VariantModel(
    id: json['_id'] ?? json['id'],
    name: json['name'],
    sku: json['sku'],
    price: json['price'] ?? 0,
    stock: json['stock'] ?? 0,
    attributes: json['attributes'] is Map ? Map<String, dynamic>.from(json['attributes']) : null,
    images: (json['images'] as List?)?.map((e) => ImageModel.fromJson(e)).toList() ?? [],
  );
  Map<String, dynamic> toJson() => {'_id': id, 'name': name, 'sku': sku, 'price': price, 'stock': stock, 'attributes': attributes};
}

class CategoryInfo {
  final String? id;
  final String? name;
  final String? slug;
  final ImageModel? image;
  CategoryInfo({this.id, this.name, this.slug, this.image});
  factory CategoryInfo.fromJson(Map<String, dynamic> json) => CategoryInfo(
    id: json['_id'] ?? json['id'], name: json['name'], slug: json['slug'],
    image: json['image'] is Map ? ImageModel.fromJson(json['image']) : null,
  );
}

class BrandInfo {
  final String? id;
  final String? name;
  final String? slug;
  BrandInfo({this.id, this.name, this.slug});
  factory BrandInfo.fromJson(Map<String, dynamic> json) => BrandInfo(
    id: json['_id'] ?? json['id'], name: json['name'], slug: json['slug'],
  );
}

class SellerInfo {
  final String? id;
  final String? businessName;
  final String? slug;
  SellerInfo({this.id, this.businessName, this.slug});
  factory SellerInfo.fromJson(Map<String, dynamic> json) => SellerInfo(
    id: json['_id'] ?? json['id'], businessName: json['businessName'], slug: json['slug'],
  );
}

class PricePoint {
  final int price;
  final int? compareAtPrice;
  final DateTime recordedAt;

  PricePoint({required this.price, this.compareAtPrice, required this.recordedAt});

  factory PricePoint.fromJson(Map<String, dynamic> json) => PricePoint(
        price: (json['price'] as num?)?.toInt() ?? 0,
        compareAtPrice: (json['compareAtPrice'] as num?)?.toInt(),
        recordedAt: json['recordedAt'] != null
            ? DateTime.parse(json['recordedAt'].toString())
            : DateTime.now(),
      );
}

class PriceHistoryResult {
  final int currentPrice;
  final int? currentCompareAtPrice;
  final List<PricePoint> history;

  PriceHistoryResult({
    required this.currentPrice,
    this.currentCompareAtPrice,
    this.history = const [],
  });

  int? get lowestPrice => history.isEmpty
      ? null
      : history.map((p) => p.price).reduce((a, b) => a < b ? a : b);
  int? get highestPrice => history.isEmpty
      ? null
      : history.map((p) => p.price).reduce((a, b) => a > b ? a : b);
}

class DimensionsModel {
  final double? length;
  final double? width;
  final double? height;
  DimensionsModel({this.length, this.width, this.height});
  factory DimensionsModel.fromJson(Map<String, dynamic> json) => DimensionsModel(
    length: (json['length'] as num?)?.toDouble(),
    width: (json['width'] as num?)?.toDouble(),
    height: (json['height'] as num?)?.toDouble(),
  );
}
