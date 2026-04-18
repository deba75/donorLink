class AppNotification {
  final String id;
  final String message;
  final DateTime date;
  final bool isRead;

  AppNotification({
    required this.id,
    required this.message,
    required this.date,
    required this.isRead,
  });
}
