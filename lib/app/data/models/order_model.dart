class OrderModel {
  final String? id;
  final String? orderId;
  final String? userId;
  final List<OrderItemModel> items;
  final AddressSummary? shippingAddress;
  final int totalAmount;
  final int subtotal;
  final int shippingCharge;
  final int taxAmount;
  final int discountAmount;
  final String? couponCode;
  final String status;
  final String paymentStatus;
  final String paymentMethod;
  final String? razorpayOrderId;
  final String? razorpayPaymentId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deliveredAt;
  final List<SubOrderDeliveryModel> subOrders;

  OrderModel({
    this.id, this.orderId, this.userId, this.items = const [],
    this.shippingAddress, this.totalAmount = 0, this.subtotal = 0,
    this.shippingCharge = 0, this.taxAmount = 0, this.discountAmount = 0,
    this.couponCode, this.status = 'pending', this.paymentStatus = 'pending',
    this.paymentMethod = 'cod', this.razorpayOrderId, this.razorpayPaymentId,
    this.createdAt, this.updatedAt, this.deliveredAt,
    this.subOrders = const [],
  });

  double get totalInRupees => totalAmount / 100;
  double get subtotalInRupees => subtotal / 100;
  double get shippingInRupees => shippingCharge / 100;
  double get taxInRupees => taxAmount / 100;
  double get discountInRupees => discountAmount / 100;

  factory OrderModel.fromJson(Map<String, dynamic> json) => OrderModel(
    id: json['_id'] ?? json['id'],
    orderId: json['orderId'],
    userId: json['user'] is String ? json['user'] : (json['user'] is Map ? json['user']['_id'] : null),
    items: (json['items'] as List?)?.map((e) => OrderItemModel.fromJson(e)).toList() ?? [],
    shippingAddress: json['shippingAddress'] is Map ? AddressSummary.fromJson(json['shippingAddress']) : null,
    totalAmount: json['totalAmount'] ?? json['total'] ?? 0,
    subtotal: json['subtotal'] ?? 0,
    shippingCharge: json['shippingCharge'] ?? json['shippingCost'] ?? 0,
    taxAmount: json['taxAmount'] ?? json['tax'] ?? 0,
    discountAmount: json['discountAmount'] ?? json['discount'] ?? 0,
    couponCode: json['couponCode'],
    status: json['status'] ?? 'pending',
    paymentStatus: json['paymentStatus'] ?? 'pending',
    paymentMethod: json['paymentMethod'] ?? 'cod',
    razorpayOrderId: json['razorpayOrderId'],
    razorpayPaymentId: json['razorpayPaymentId'],
    createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null,
    updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt'].toString()) : null,
    deliveredAt: json['deliveredAt'] != null ? DateTime.tryParse(json['deliveredAt'].toString()) : null,
    subOrders: (json['subOrders'] as List? ?? [])
        .whereType<Map>()
        .map((e) => SubOrderDeliveryModel.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );
}

class SubOrderDeliveryModel {
  final String? id;
  final String? subOrderId;
  final int totalAmount;
  final String status;
  final String deliveryStatus;
  final String? deliveryOtp;
  final DateTime? deliveryOtpExpires;
  final String? deliveryManName;
  final String? deliveryManPhone;
  final DateTime? deliveredAt;
  final String? failureReason;
  final String? codQrId;
  final String? codQrImageUrl;
  final String? codPaymentLinkUrl;
  final String? codPaymentProvider;
  final DateTime? codQrExpiresAt;
  final String codPaymentStatus;
  final String? codPaymentId;
  final DateTime? codPaidAt;

  SubOrderDeliveryModel({
    this.id,
    this.subOrderId,
    this.totalAmount = 0,
    this.status = 'pending',
    this.deliveryStatus = 'unassigned',
    this.deliveryOtp,
    this.deliveryOtpExpires,
    this.deliveryManName,
    this.deliveryManPhone,
    this.deliveredAt,
    this.failureReason,
    this.codQrId,
    this.codQrImageUrl,
    this.codPaymentLinkUrl,
    this.codPaymentProvider,
    this.codQrExpiresAt,
    this.codPaymentStatus = 'not_applicable',
    this.codPaymentId,
    this.codPaidAt,
  });

  double get totalInRupees => totalAmount / 100;
  bool get isCodPaid => codPaymentStatus.toLowerCase() == 'paid';

  static DateTime? _dt(dynamic value) =>
      value != null ? DateTime.tryParse(value.toString()) : null;

  factory SubOrderDeliveryModel.fromJson(Map<String, dynamic> json) {
    final deliveryMan = json['deliveryMan'] is Map
        ? Map<String, dynamic>.from(json['deliveryMan'] as Map)
        : <String, dynamic>{};
    return SubOrderDeliveryModel(
      id: (json['_id'] ?? json['id'])?.toString(),
      subOrderId: json['subOrderId']?.toString(),
      totalAmount: (json['total'] is num)
          ? (json['total'] as num).toInt()
          : int.tryParse('${json['total'] ?? 0}') ?? 0,
      status: (json['status'] ?? 'pending').toString(),
      deliveryStatus: (json['deliveryStatus'] ?? 'unassigned').toString(),
      deliveryOtp: json['deliveryOtp']?.toString(),
      deliveryOtpExpires: _dt(json['deliveryOtpExpires']),
      deliveryManName: deliveryMan['name']?.toString(),
      deliveryManPhone: deliveryMan['phone']?.toString(),
      deliveredAt: _dt(json['deliveredAt']),
      failureReason: json['deliveryFailureReason']?.toString(),
      codQrId: json['codQrId']?.toString(),
      codQrImageUrl: json['codQrImageUrl']?.toString(),
      codPaymentLinkUrl: json['codPaymentLinkUrl']?.toString(),
      codPaymentProvider: json['codPaymentProvider']?.toString(),
      codQrExpiresAt: _dt(json['codQrExpiresAt']),
      codPaymentStatus: (json['codPaymentStatus'] ?? 'not_applicable').toString(),
      codPaymentId: json['codPaymentId']?.toString(),
      codPaidAt: _dt(json['codPaidAt']),
    );
  }
}

class OrderItemModel {
  final String? productId;
  final String? productName;
  final String? productImage;
  final String? variantId;
  final Map<String, dynamic>? variant;
  final int quantity;
  final int price;
  final int subtotal;
  final String? sellerId;
  final String? sellerName;
  final String? status;

  OrderItemModel({
    this.productId, this.productName, this.productImage,
    this.variantId, this.variant, this.quantity = 1,
    this.price = 0, this.subtotal = 0,
    this.sellerId, this.sellerName, this.status,
  });

  double get priceInRupees => price / 100;
  double get subtotalInRupees => subtotal / 100;

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    final qty = (json['quantity'] as num?)?.toInt() ?? 1;
    final unitPrice = (json['price'] as num?)?.toInt() ?? 0;
    return OrderItemModel(
      productId: json['product'] is String ? json['product'] : (json['product'] is Map ? json['product']['_id'] : null),
      productName: json['productName'] ?? json['name'] ?? (json['product'] is Map ? json['product']['name'] : null),
      productImage: json['productImage'] ?? json['image'] ?? (json['product'] is Map && json['product']['images'] is List && (json['product']['images'] as List).isNotEmpty ? (json['product']['images'][0]['secureUrl'] ?? json['product']['images'][0]['url']) : null),
      variantId: json['variantId'],
      variant: json['variant'] is Map ? Map<String, dynamic>.from(json['variant']) : null,
      quantity: qty,
      price: unitPrice,
      subtotal: (json['subtotal'] ?? json['total'] ?? (unitPrice * qty)) as int,
      sellerId: json['seller'] is String ? json['seller'] : (json['seller'] is Map ? json['seller']['_id'] : null),
      sellerName: json['sellerName'] ?? (json['seller'] is Map ? json['seller']['businessName'] : null),
      status: json['status'],
    );
  }
}

class AddressSummary {
  final String? fullName;
  final String? phone;
  final String? addressLine1;
  final String? addressLine2;
  final String? city;
  final String? state;
  final String? pincode;
  final String? country;
  final String? type;

  AddressSummary({this.fullName, this.phone, this.addressLine1, this.addressLine2, this.city, this.state, this.pincode, this.country, this.type});

  String get fullAddress => [addressLine1, addressLine2, city, state, pincode, country].where((e) => e != null && e.isNotEmpty).join(', ');

  factory AddressSummary.fromJson(Map<String, dynamic> json) => AddressSummary(
    fullName: json['fullName'] ?? json['name'],
    phone: json['phone'],
    addressLine1: json['addressLine1'] ?? json['street'],
    addressLine2: json['addressLine2'] ?? json['landmark'],
    city: json['city'], state: json['state'],
    pincode: json['pincode']?.toString(),
    country: json['country'] ?? 'India',
    type: json['type'],
  );

  Map<String, dynamic> toJson() => {
    'fullName': fullName, 'phone': phone, 'addressLine1': addressLine1,
    'addressLine2': addressLine2, 'city': city, 'state': state,
    'pincode': pincode, 'country': country, 'type': type,
  };
}
