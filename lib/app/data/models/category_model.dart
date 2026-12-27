class CategoryModel {
  final String? id;
  final String? name;
  final String? slug;
  final String? description;
  final ImageData? image;
  final bool isActive;
  final int sortOrder;
  final int? productCount;
  final List<SubcategoryModel> subcategories;

  CategoryModel({
    this.id, this.name, this.slug, this.description,
    this.image, this.isActive = true, this.sortOrder = 0,
    this.productCount, this.subcategories = const [],
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) => CategoryModel(
    id: json['_id'] ?? json['id'],
    name: json['name'],
    slug: json['slug'],
    description: json['description'],
    image: json['image'] is Map ? ImageData.fromJson(json['image']) : null,
    isActive: json['isActive'] ?? true,
    sortOrder: json['sortOrder'] ?? 0,
    productCount: json['productCount'],
    subcategories: (json['subcategories'] as List?)?.map((e) => SubcategoryModel.fromJson(e)).toList() ?? [],
  );
}

class SubcategoryModel {
  final String? id;
  final String? name;
  final String? slug;
  final String? categoryId;
  final ImageData? image;
  final bool isActive;

  SubcategoryModel({this.id, this.name, this.slug, this.categoryId, this.image, this.isActive = true});

  factory SubcategoryModel.fromJson(Map<String, dynamic> json) => SubcategoryModel(
    id: json['_id'] ?? json['id'],
    name: json['name'],
    slug: json['slug'],
    categoryId: json['category'] is String ? json['category'] : (json['category'] is Map ? json['category']['_id'] : null),
    image: json['image'] is Map ? ImageData.fromJson(json['image']) : null,
    isActive: json['isActive'] ?? true,
  );
}

class ImageData {
  final String? url;
  final String? publicId;
  ImageData({this.url, this.publicId});
  factory ImageData.fromJson(Map<String, dynamic> json) => ImageData(
    url: json['url'] ?? json['secureUrl'], publicId: json['publicId'],
  );
}
