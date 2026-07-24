import 'package:flutter/material.dart';
import 'package:tiffynz/services/notification_service.dart';
import 'package:tiffynz/models/notification.dart';
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final NotificationService _notificationService = NotificationService();
  List<NotificationModel> _notifications = [];
  bool _isLoading = true;
  bool _hasError = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = null;
    });

    try {
      final notificationData = await _notificationService.getUserNotifications(limit: 100);
      setState(() {
        _notifications = notificationData.map((data) => NotificationModel.fromMap(data)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _markAsRead(String notificationId) async {
    try {
      await _notificationService.markAsRead(notificationId);
      setState(() {
        final index = _notifications.indexWhere((n) => n.id == notificationId);
        if (index != -1) {
          _notifications[index] = NotificationModel(
            id: _notifications[index].id,
            uid: _notifications[index].uid,
            title: _notifications[index].title,
            body: _notifications[index].body,
            data: _notifications[index].data,
            imageUrl: _notifications[index].imageUrl,
            isRead: true,
            createdAt: _notifications[index].createdAt,
            readAt: DateTime.now(),
          );
        }
      });
    } catch (e) {
      // Handle error silently or show a snackbar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to mark notification as read: $e')),
        );
      }
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      await _notificationService.markAllAsRead();
      setState(() {
        _notifications = _notifications.map((notification) => NotificationModel(
          id: notification.id,
          uid: notification.uid,
          title: notification.title,
          body: notification.body,
          data: notification.data,
          imageUrl: notification.imageUrl,
          isRead: true,
          createdAt: notification.createdAt,
          readAt: DateTime.now(),
        )).toList();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All notifications marked as read')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to mark all as read: $e')),
        );
      }
    }
  }

  Future<void> _deleteNotification(String notificationId) async {
    try {
      await _notificationService.deleteNotification(notificationId);
      setState(() {
        _notifications.removeWhere((n) => n.id == notificationId);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notification deleted')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete notification: $e')),
        );
      }
    }
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()} years ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()} months ago';
    } else if (difference.inDays > 7) {
      return '${(difference.inDays / 7).floor()} weeks ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} ${difference.inDays == 1 ? "day" : "days"} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ${difference.inHours == 1 ? "hour" : "hours"} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? "minute" : "minutes"} ago';
    } else {
      return 'Just now';
    }
  }

  IconData _getIconForNotification(NotificationModel notification) {
    final title = notification.title.toLowerCase();
    final data = notification.data;

    if (title.contains('order') || title.contains('placed')) {
      return Icons.check_circle_outline;
    } else if (title.contains('offer') || title.contains('promotion') || 
               title.contains('discount') || title.contains('promo')) {
      return Icons.local_offer_outlined;
    } else if (title.contains('skip') || title.contains('cancelled')) {
      return Icons.skip_next_outlined;
    } else if (title.contains('welcome')) {
      return Icons.waving_hand_outlined;
    } else if (title.contains('subscription') || title.contains('renew')) {
      return Icons.subscriptions_outlined;
    } else if (title.contains('wallet') || title.contains('credit') || 
               title.contains('debit') || title.contains('payment')) {
      return Icons.account_balance_wallet_outlined;
    } else if (title.contains('meal') || title.contains('food') || 
               title.contains('reminder')) {
      return Icons.restaurant_menu_outlined;
    } else if (title.contains('delivery')) {
      return Icons.delivery_dining_outlined;
    } else {
      // Check data type if available
      if (data != null) {
        final type = data['type'] as String?;
        if (type == 'order') return Icons.check_circle_outline;
        if (type == 'promotion') return Icons.local_offer_outlined;
        if (type == 'subscription') return Icons.subscriptions_outlined;
        if (type == 'wallet') return Icons.account_balance_wallet_outlined;
        if (type == 'reminder') return Icons.restaurant_menu_outlined;
      }
      return Icons.notifications_outlined;
    }
  }

  Color _getColorForNotification(NotificationModel notification) {
    final title = notification.title.toLowerCase();
    final data = notification.data;

    if (title.contains('order') || title.contains('placed')) {
      return Colors.green;
    } else if (title.contains('offer') || title.contains('promotion') || 
               title.contains('discount') || title.contains('promo')) {
      return Colors.orange;
    } else if (title.contains('skip') || title.contains('cancelled')) {
      return Colors.red;
    } else if (title.contains('welcome')) {
      return Colors.blue;
    } else if (title.contains('subscription') || title.contains('renew')) {
      return Colors.purple;
    } else if (title.contains('wallet') || title.contains('credit') || 
               title.contains('debit') || title.contains('payment')) {
      return Colors.teal;
    } else if (title.contains('meal') || title.contains('food') || 
               title.contains('reminder')) {
      return Colors.amber;
    } else if (title.contains('delivery')) {
      return Colors.indigo;
    } else {
      // Check data type if available
      if (data != null) {
        final type = data['type'] as String?;
        if (type == 'order') return Colors.green;
        if (type == 'promotion') return Colors.orange;
        if (type == 'subscription') return Colors.purple;
        if (type == 'wallet') return Colors.teal;
        if (type == 'reminder') return Colors.amber;
      }
      return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Notifications"),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
        actions: [
          if (_notifications.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.check_circle_outline, size: 24),
              tooltip: 'Mark all as read',
              onPressed: _markAllAsRead,
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.orange),
      );
    }

    if (_hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
            const SizedBox(height: 16),
            Text(
              'Failed to load notifications',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? '',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadNotifications,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_notifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_off_outlined, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text("No notifications yet", style: TextStyle(color: Colors.grey, fontSize: 16)),
            const SizedBox(height: 8),
            Text(
              "We'll notify you when something new arrives",
              style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
            ),
          ],
        ),
      );
    }

    // Separate unread and read notifications
    final unreadNotifications = _notifications.where((n) => !n.isRead).toList();
    final readNotifications = _notifications.where((n) => n.isRead).toList();

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _notifications.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final notification = _notifications[index];
        final isUnread = !notification.isRead;

        return GestureDetector(
          onTap: () {
            if (isUnread) {
              _markAsRead(notification.id);
            }
            // Navigate based on notification data
            final data = notification.data;
            if (data != null) {
              final type = data['type'] as String?;
              if (type != null) {
                // Use the global navigator key from notification_service.dart
                final context = navigatorKey.currentContext;
                if (context != null) {
                  switch (type) {
                    case 'order':
                      Navigator.pushNamed(context, '/order-details', arguments: data['id']);
                      break;
                    case 'wallet':
                      Navigator.pushNamed(context, '/wallet');
                      break;
                    case 'subscription':
                      Navigator.pushNamed(context, '/subscription-details', arguments: data['id']);
                      break;
                    case 'promotion':
                      Navigator.pushNamed(context, '/promotion-details', arguments: data['id']);
                      break;
                    default:
                      // You can handle other types here
                      break;
                  }
                }
              }
            }
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isUnread ? Colors.orange.shade50 : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: isUnread
                  ? Border.all(color: Colors.orange.shade200, width: 1.5)
                  : null,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _getColorForNotification(notification).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _getIconForNotification(notification),
                    color: _getColorForNotification(notification),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    notification.title,
                                    style: TextStyle(
                                      fontWeight: isUnread ? FontWeight.bold : FontWeight.w500,
                                      fontSize: 15,
                                      color: isUnread ? Colors.black : Colors.grey.shade700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (isUnread) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Colors.orange,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _getTimeAgo(notification.createdAt),
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        notification.body,
                        style: TextStyle(
                          color: isUnread ? Colors.grey.shade800 : Colors.grey.shade600,
                          fontSize: 14,
                          height: 1.4,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (notification.imageUrl != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            notification.imageUrl!,
                            height: 100,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              height: 100,
                              color: Colors.grey.shade200,
                              child: const Center(
                                child: Icon(Icons.broken_image, color: Colors.grey),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Delete button
                GestureDetector(
                  onTap: () => _deleteNotification(notification.id),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(
                      Icons.close,
                      size: 20,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
