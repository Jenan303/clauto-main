enum NotificationType { success, info, error }

class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String message; // mapped from DB 'body'
  final DateTime createdAt;
  final NotificationType type;
  final bool isNew;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.createdAt,
    required this.type,
    this.isNew = false,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    NotificationType nType = NotificationType.info;
    if (json['type'] == 'success') nType = NotificationType.success;
    if (json['type'] == 'error') nType = NotificationType.error;

    final createTime = DateTime.tryParse(json['created_at'].toString())?.toLocal() ?? DateTime.now();

    return AppNotification(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['body']?.toString() ?? '',
      createdAt: createTime,
      type: nType,
      isNew: DateTime.now().difference(createTime).inHours < 24,
    );
  }

  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    return '${diff.inDays} days ago';
  }
}
