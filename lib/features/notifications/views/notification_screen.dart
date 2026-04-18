import 'package:flutter/material.dart';
import '../../../core/constants.dart';
import '../models/notification.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // In a real app, this would come from a provider
    final notifications = [
      AppNotification(
        id: '1',
        message: 'Your donation appointment has been confirmed for September 20, 2025 at 10:00 AM',
        date: DateTime.now().subtract(const Duration(hours: 2)),
        isRead: false,
      ),
      AppNotification(
        id: '2',
        message: 'Urgent: O- blood type needed at City Hospital. Can you help?',
        date: DateTime.now().subtract(const Duration(days: 1)),
        isRead: true,
      ),
      AppNotification(
        id: '3',
        message: 'Thank you for your donation! You\'ve helped save lives today.',
        date: DateTime.now().subtract(const Duration(days: 2)),
        isRead: true,
      ),
      AppNotification(
        id: '4',
        message: 'New blood donation campaign in your area. Join us on October 5!',
        date: DateTime.now().subtract(const Duration(days: 3)),
        isRead: true,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppConstants.paddingLarge),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Notifications',
                    style: AppConstants.headingStyle,
                  ),
                  TextButton.icon(
                    onPressed: () {
                      // Mark all as read
                    },
                    icon: const Icon(
                      Icons.check_circle_outline,
                      size: 16,
                    ),
                    label: const Text('Mark all as read'),
                  ),
                ],
              ),
            ),
            
            Expanded(
              child: notifications.isEmpty
                  ? const Center(
                      child: Text(
                        'No notifications',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 16,
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: notifications.length,
                      separatorBuilder: (context, index) => const Divider(),
                      itemBuilder: (context, index) {
                        final notification = notifications[index];
                        return _buildNotificationItem(context, notification);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationItem(BuildContext context, AppNotification notification) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: notification.isRead
              ? Colors.grey.shade200
              : AppConstants.primaryColor.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Icon(
            _getNotificationIcon(notification.message),
            color: notification.isRead
                ? Colors.grey
                : AppConstants.primaryColor,
          ),
        ),
      ),
      title: Text(
        notification.message,
        style: TextStyle(
          fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold,
        ),
      ),
      subtitle: Text(
        _formatTime(notification.date),
        style: const TextStyle(
          color: Colors.grey,
          fontSize: 12,
        ),
      ),
      trailing: notification.isRead
          ? null
          : Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppConstants.primaryColor,
                shape: BoxShape.circle,
              ),
            ),
      onTap: () {
        // Mark as read and show details
      },
    );
  }

  IconData _getNotificationIcon(String message) {
    if (message.contains('urgent') || message.contains('Urgent')) {
      return Icons.priority_high;
    } else if (message.contains('appointment') || message.contains('scheduled')) {
      return Icons.event;
    } else if (message.contains('thank') || message.contains('Thank')) {
      return Icons.favorite;
    } else if (message.contains('campaign')) {
      return Icons.campaign;
    } else {
      return Icons.notifications;
    }
  }

  String _formatTime(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays > 0) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
    } else {
      return 'Just now';
    }
  }
}