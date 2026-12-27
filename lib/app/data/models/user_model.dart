class UserModel {
  final String? id;
  final String? firebaseUid;
  final String? name;
  final String? email;
  final String? phone;
  final String? role;
  final AvatarModel? avatar;
  final bool isActive;
  final bool isBlocked;
  final bool isEmailVerified;
  final bool isPhoneVerified;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserModel({
    this.id, this.firebaseUid, this.name, this.email, this.phone,
    this.role, this.avatar, this.isActive = true, this.isBlocked = false,
    this.isEmailVerified = false, this.isPhoneVerified = false,
    this.createdAt, this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['_id'] ?? json['id'],
      firebaseUid: json['firebaseUid'],
      name: json['name'],
      email: json['email'],
      phone: json['phone'],
      role: json['role'],
      avatar: (json['avatar'] != null)
          ? AvatarModel.fromJson(json['avatar'] is Map<String, dynamic> ? json['avatar'] : {})
          : (json['profileImage'] != null)
              ? AvatarModel.fromJson(json['profileImage'] is Map<String, dynamic> ? json['profileImage'] : {})
              : null,
      isActive: json['isActive'] ?? true,
      isBlocked: json['isBlocked'] ?? false,
      isEmailVerified: json['isEmailVerified'] ?? false,
      isPhoneVerified: json['isPhoneVerified'] ?? false,
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id, 'firebaseUid': firebaseUid, 'name': name,
      'email': email, 'phone': phone, 'role': role,
      'avatar': avatar?.toJson(), 'isActive': isActive,
      'isBlocked': isBlocked, 'isEmailVerified': isEmailVerified,
      'isPhoneVerified': isPhoneVerified,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }
}

class AvatarModel {
  final String? url;
  final String? publicId;

  AvatarModel({this.url, this.publicId});

  factory AvatarModel.fromJson(Map<String, dynamic> json) {
    return AvatarModel(
      url: json['secureUrl'] ?? json['url'],
      publicId: json['publicId'],
    );
  }

  Map<String, dynamic> toJson() => {'url': url, 'publicId': publicId};
}
