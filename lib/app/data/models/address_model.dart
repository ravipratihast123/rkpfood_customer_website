class AddressModel {
  final String? id;
  final String? userId;
  final String? fullName;
  final String? phone;
  final String? addressLine1;
  final String? addressLine2;
  final String? city;
  final String? state;
  final String? pincode;
  final String? country;
  final String? type; // home, work, other
  final bool isDefault;

  AddressModel({
    this.id, this.userId, this.fullName, this.phone,
    this.addressLine1, this.addressLine2, this.city, this.state,
    this.pincode, this.country = 'India', this.type = 'home', this.isDefault = false,
  });

  String get fullAddress => [addressLine1, addressLine2, city, state, pincode].where((e) => e != null && e.isNotEmpty).join(', ');

  factory AddressModel.fromJson(Map<String, dynamic> json) => AddressModel(
    id: json['_id'] ?? json['id'],
    userId: json['user'] is String ? json['user'] : (json['user'] is Map ? json['user']['_id'] : null),
    fullName: json['fullName'] ?? json['name'],
    phone: json['phone'],
    addressLine1: json['addressLine1'] ?? json['street'],
    addressLine2: json['addressLine2'] ?? json['landmark'],
    city: json['city'], state: json['state'],
    pincode: json['pincode']?.toString(),
    country: json['country'] ?? 'India',
    type: json['type'] ?? 'home',
    isDefault: json['isDefault'] ?? false,
  );

  Map<String, dynamic> toJson() => {
    'fullName': fullName, 'phone': phone, 'addressLine1': addressLine1,
    'addressLine2': addressLine2, 'city': city, 'state': state,
    'pincode': pincode, 'country': country, 'type': type, 'isDefault': isDefault,
  };
}
