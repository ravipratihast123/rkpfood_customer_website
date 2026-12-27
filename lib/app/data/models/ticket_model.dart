class TicketModel {
  final String? id;
  final String? ticketId;
  final String? subject;
  final String? description;
  final String category;
  final String priority;
  final String status;
  final List<TicketMessageModel> messages;
  final String? relatedOrderId;
  final DateTime? createdAt;
  final DateTime? resolvedAt;
  final DateTime? closedAt;

  TicketModel({
    this.id,
    this.ticketId,
    this.subject,
    this.description,
    this.category = 'other',
    this.priority = 'medium',
    this.status = 'open',
    this.messages = const [],
    this.relatedOrderId,
    this.createdAt,
    this.resolvedAt,
    this.closedAt,
  });

  factory TicketModel.fromJson(Map<String, dynamic> json) => TicketModel(
        id: json['_id'] ?? json['id'],
        ticketId: json['ticketId'],
        subject: json['subject'],
        description: json['description'],
        category: json['category'] ?? 'other',
        priority: json['priority'] ?? 'medium',
        status: json['status'] ?? 'open',
        messages: (json['messages'] as List?)
                ?.map((e) => TicketMessageModel.fromJson(e))
                .toList() ??
            [],
        relatedOrderId: json['relatedOrder'] is String
            ? json['relatedOrder']
            : (json['relatedOrder'] is Map ? json['relatedOrder']['_id'] : null),
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : null,
        resolvedAt: json['resolvedAt'] != null
            ? DateTime.parse(json['resolvedAt'])
            : null,
        closedAt: json['closedAt'] != null
            ? DateTime.parse(json['closedAt'])
            : null,
      );

  Map<String, dynamic> toJson() => {
        'subject': subject,
        'description': description,
        'category': category,
        'priority': priority,
        if (relatedOrderId != null) 'orderId': relatedOrderId,
      };
}

class TicketMessageModel {
  final String? id;
  final String? senderId;
  final String senderRole;
  final String message;
  final List<String> attachments;
  final DateTime? timestamp;

  TicketMessageModel({
    this.id,
    this.senderId,
    this.senderRole = 'customer',
    this.message = '',
    this.attachments = const [],
    this.timestamp,
  });

  factory TicketMessageModel.fromJson(Map<String, dynamic> json) =>
      TicketMessageModel(
        id: json['_id'] ?? json['id'],
        senderId: json['sender'] is String
            ? json['sender']
            : (json['sender'] is Map ? json['sender']['_id'] : null),
        senderRole: json['senderRole'] ?? 'customer',
        message: json['message'] ?? '',
        attachments: (json['attachments'] as List?)
                ?.map((e) => e is Map ? (e['secureUrl'] ?? '') : e.toString())
                .toList()
                .cast<String>() ??
            [],
        timestamp: json['timestamp'] != null
            ? DateTime.parse(json['timestamp'])
            : null,
      );
}
