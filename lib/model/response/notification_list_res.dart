// lib/model/response/notification_model.dart

class NotificationListResponse {
  final bool success;
  final int count;
  final int total;
  final int page;
  final int limit;
  final int totalPages;
  final List<NotificationItem> data;

  NotificationListResponse({
    required this.success,
    required this.count,
    required this.total,
    required this.page,
    required this.limit,
    this.totalPages = 1,
    required this.data,
  });

  factory NotificationListResponse.fromJson(Map<String, dynamic> json) {
    final pagination = json['pagination'] is Map<String, dynamic>
        ? json['pagination'] as Map<String, dynamic>
        : null;

    final total = _toInt(pagination?['total'] ?? json['total']);
    final page = _toInt(
      pagination?['page'] ?? pagination?['currentPage'] ?? json['page'],
      fallback: 1,
    );
    final limit = _toInt(
      pagination?['limit'] ?? json['limit'],
      fallback: 20,
    );
    final totalPages = _toInt(
      pagination?['totalPages'] ?? json['totalPages'],
      fallback: total > 0 ? ((total + limit - 1) ~/ limit) : 1,
    );
    final count = _toInt(pagination?['count'] ?? json['count']);

    return NotificationListResponse(
      success: json['success'] ?? false,
      count: count,
      total: total,
      page: page,
      limit: limit,
      totalPages: totalPages,
      data: (json['data'] as List<dynamic>?)
              ?.map((e) => NotificationItem.fromJson(e))
              .toList() ??
          [],
    );
  }

  static int _toInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }
}

class NotificationItem {
  final String id;
  final String title;
  final String body;
  final List<String> readBy;
  final List<String> deletedBy;
  final String status;
  final String createdAt;
  bool isRead;

  NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.readBy,
    required this.deletedBy,
    required this.status,
    required this.createdAt,
    required this.isRead,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['_id'] ?? '',
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      readBy: List<String>.from(json['readBy'] ?? []),
      deletedBy: List<String>.from(json['deletedBy'] ?? []),
      status: json['status'] ?? '',
      createdAt: json['createdAt'] ?? '',
      isRead: json['isRead'] ?? false,
    );
  }

  NotificationItem copyWith({bool? isRead}) {
    return NotificationItem(
      id: id,
      title: title,
      body: body,
      readBy: readBy,
      deletedBy: deletedBy,
      status: status,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }
}
