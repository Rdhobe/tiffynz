class NotificationModel {
  final String id;
  final String uid;
  final String title;
  final String body;
  final Map<String, dynamic>? data;
  final String? imageUrl;
  final bool isRead;
  final DateTime createdAt;
  final DateTime? readAt;

  NotificationModel({
    required this.id,
    required this.uid,
    required this.title,
    required this.body,
    this.data,
    this.imageUrl,
    this.isRead = false,
    required this.createdAt,
    this.readAt,
  });

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      id: map['id'] ?? '',
      uid: map['uid'] ?? '',
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      data: map['data'] != null ? Map<String, dynamic>.from(map['data']) : null,
      imageUrl: map['image_url'],
      isRead: map['is_read'] ?? false,
      createdAt: DateTime.parse(map['created_at']),
      readAt: map['read_at'] != null ? DateTime.parse(map['read_at']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uid': uid,
      'title': title,
      'body': body,
      'data': data,
      'image_url': imageUrl,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
      'read_at': readAt?.toIso8601String(),
    };
  }
}