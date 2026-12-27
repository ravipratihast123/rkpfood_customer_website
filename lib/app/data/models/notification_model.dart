class NotificationModel {
  final String? id;
  final String? title;
  final String? body;
  final String? type;
  final Map<String, dynamic>? data;
  final bool isRead;
  final DateTime? createdAt;

  NotificationModel({
    this.id,
    this.title,
    this.body,
    this.type,
    this.data,
    this.isRead = false,
    this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) => NotificationModel(
        id: json['_id'] ?? json['id'],
        title: json['title'],
        body: json['body'] ?? json['message'],
        type: json['type'],
        data: json['data'] is Map ? Map<String, dynamic>.from(json['data']) : null,
        isRead: json['isRead'] ?? false,
        createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      );

  NotificationModel copyWith({
    String? id,
    String? title,
    String? body,
    String? type,
    Map<String, dynamic>? data,
    bool? isRead,
    DateTime? createdAt,
  }) =>
      NotificationModel(
        id: id ?? this.id,
        title: title ?? this.title,
        body: body ?? this.body,
        type: type ?? this.type,
        data: data ?? this.data,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt ?? this.createdAt,
      );
}
