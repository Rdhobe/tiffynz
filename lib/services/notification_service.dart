import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'base_service.dart';
import 'auth_service.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
class NotificationService extends BaseService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;

  NotificationService._internal() {
    tz.initializeTimeZones();
  }

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final AuthService _authService = AuthService();

  bool _isInitialized = false;
  final Set<String> _seenNotificationIds = <String>{};
  Timer? _pollingTimer;

  /// Active Supabase Realtime channel for the notifications table.
  RealtimeChannel? _notificationsChannel;
  RealtimeChannel? _debugNotificationsChannel;

  /// Initialize notifications
  Future<void> _initializeNotifications() async {
    if (_isInitialized) return;

    try {
      // Initialize local notifications
      const AndroidInitializationSettings androidSettings = 
          AndroidInitializationSettings('@mipmap/ic_launcher');
      
      const DarwinInitializationSettings iosSettings = 
          DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const InitializationSettings settings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotifications.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: _onNotificationTap,
        onDidReceiveBackgroundNotificationResponse: _onBackgroundNotificationTap,
      );

      final androidImplementation = _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidImplementation?.requestNotificationsPermission();
      if (androidImplementation != null) {
        const AndroidNotificationChannel channel = AndroidNotificationChannel(
          'tiffynz_channel',
          'TiffyNZ Notifications',
          description: 'Notifications from TiffyNZ',
          importance: Importance.high,
        );

        await androidImplementation.createNotificationChannel(channel);
      }

      _isInitialized = true;
      _logInfo('Notification service initialized');

      // Start listening for new rows in the notifications table for this user.
      await _subscribeToNotificationsTable();
      await _primeSeenNotifications();
      _startNotificationPolling();
    } catch (e) {
      _logError('Failed to initialize notifications', error: e);
    }
  }

  /// Track already-seen unread notifications so only new ones show as popups.
  Future<void> _primeSeenNotifications() async {
    try {
      final uid = _authService.getCurrentUser()?.id;
      if (uid == null) return;

      final response = await supabase
          .from('notifications')
          .select('id')
          .eq('uid', uid)
          .eq('is_read', false)
          .limit(100);

      final rows = (response as List).cast<Map<String, dynamic>>();
      _seenNotificationIds.clear();
      for (final row in rows) {
        final id = row['id'] as String?;
        if (id != null) {
          _seenNotificationIds.add(id);
        }
      }
    } catch (e) {
      _logError('Failed to prime seen notifications', error: e);
    }
  }

  /// Periodically poll for new notifications when realtime may miss inserts.
  void _startNotificationPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      await _pollForNewNotifications();
    });
  }

  void _stopNotificationPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  Future<void> _pollForNewNotifications() async {
    try {
      final uid = _authService.getCurrentUser()?.id;
      if (uid == null) return;

      final response = await supabase
          .from('notifications')
          .select('id, title, body, data, image_url')
          .eq('uid', uid)
          .eq('is_read', false)
          .order('created_at', ascending: false)
          .limit(20);

      final rows = (response as List).cast<Map<String, dynamic>>();
      for (final row in rows.reversed) {
        final id = row['id'] as String?;
        if (id == null || _seenNotificationIds.contains(id)) continue;

        _seenNotificationIds.add(id);
        sendLocalNotification(
          title: row['title'] as String? ?? 'TiffyNZ',
          body: row['body'] as String? ?? '',
          payload: row['data'] != null ? json.encode(row['data']) : null,
          imageUrl: row['image_url'] as String?,
        );
      }
    } catch (e) {
      _logError('Failed to poll for new notifications', error: e);
    }
  }

  // ---------------------------------------------------------------------------
  // Supabase Realtime — notifications table listener
  // ---------------------------------------------------------------------------

  /// Subscribe to INSERT events on the `notifications` table for the current
  /// user. Each new row triggers an immediate local notification pop-up.
  Future<void> _subscribeToNotificationsTable() async {
    try {
      final uid = _authService.getCurrentUser()?.id;
      if (uid == null) {
        _logWarning('No authenticated user — skipping realtime notification subscription');
        return;
      }

      // Clean up any stale channel first (e.g. after re-login).
      await _unsubscribeFromNotificationsTable();

      // Use a generic topic name and rely on the Postgres filter for scoping.
        _logInfo('Subscribing realtime notifications channel for uid: $uid');
        _notificationsChannel = supabase
          .channel('public:notifications')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'notifications',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'uid',
              value: uid,
            ),
            callback: _onNewNotificationRow,
          )
          .subscribe((status, [error]) {
            if (error != null) {
              _logError('Realtime subscription error', error: error);
            } else {
              _logInfo('Realtime notifications channel status: $status');
              // Immediately poll once after subscription to catch any recent inserts
              // that may have occurred just before the realtime channel was ready.
              unawaited(_pollForNewNotifications());
            }
          });

      // Debug-only: subscribe to the notifications table without a uid filter
      // to log any incoming INSERT events. Helps determine if events arrive
      // but are being filtered out by the PostgresChangeFilter.
      if (kDebugMode) {
        _logInfo('Adding debug realtime subscription (unfiltered)');
        _debugNotificationsChannel = supabase
            .channel('public:notifications_debug')
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'notifications',
              callback: (payload) {
                try {
                  debugPrint('DEBUG REALTIME PAYLOAD (unfiltered): ${payload.newRecord}');
                } catch (e) {
                  debugPrint('DEBUG REALTIME PAYLOAD (toString): $payload');
                }
              },
            )
            .subscribe((status, [error]) {
              if (error != null) {
                _logError('Debug realtime subscription error', error: error);
              } else {
                _logInfo('Debug realtime channel status: $status');
              }
            });
      }

      _logInfo('Subscribed to realtime notifications for uid: $uid');
    } catch (e) {
      _logError('Failed to subscribe to realtime notifications', error: e);
    }
  }

  /// Callback fired whenever a new row is inserted into `notifications` for
  /// this user. Extracts title/body from the payload and shows a local alert.
  void _onNewNotificationRow(PostgresChangePayload payload) {
    try {
      debugPrint('========== NEW NOTIFICATION ==========');
      final row = payload.newRecord;
      final title = row['title'] as String? ?? 'TiffyNZ';
      final body = row['body'] as String? ?? '';
      final data = row['data'];
      final imageUrl = row['image_url'] as String?;
      
      _logInfo('Realtime: new notification received — $title');

      sendLocalNotification(
        title: title,
        body: body,
        payload: data != null ? json.encode(data) : null,
        imageUrl: imageUrl,
      );
    } catch (e) {
      _logError('Error handling realtime notification row', error: e);
    }
  }

  /// Unsubscribe and clean up the realtime channel.
  Future<void> _unsubscribeFromNotificationsTable() async {
    if (_notificationsChannel != null) {
      await supabase.removeChannel(_notificationsChannel!);
      _notificationsChannel = null;
      _logInfo('Unsubscribed from realtime notifications channel');
    }
    if (_debugNotificationsChannel != null) {
      await supabase.removeChannel(_debugNotificationsChannel!);
      _debugNotificationsChannel = null;
      _logInfo('Unsubscribed debug realtime notifications channel');
    }
  }

  /// Call this after the user logs in so the realtime channel is set up with
  /// the correct uid (useful if the app starts before authentication).
  Future<void> resubscribeForCurrentUser() async {
    await _subscribeToNotificationsTable();
  }

  /// Call this on sign-out to stop receiving notifications for the old user.
  Future<void> unsubscribeOnSignOut() async {
    await _unsubscribeFromNotificationsTable();
    _stopNotificationPolling();
    _seenNotificationIds.clear();
  }

  /// Send local notification
  Future<void> sendLocalNotification({
    required String title,
    required String body,
    String? payload,
    int id = 0,
    String? imageUrl,
    String? channelId = 'tiffynz_channel',
    String? channelName = 'TiffyNZ Notifications',
  }) async {
    try {
      final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        channelId ?? 'tiffynz_channel',
        channelName ?? 'TiffyNZ Notifications',
        channelDescription: 'Notifications from TiffyNZ',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        color: Colors.orange,
        icon: '@mipmap/ic_launcher',
        styleInformation: imageUrl != null
            ? BigPictureStyleInformation(
                await _getImageSource(imageUrl),
                contentTitle: title,
                summaryText: body,
              )
            : null,
      );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        categoryIdentifier: 'tiffynz_category',
      );

      final NotificationDetails details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        id :id,
        title: title,
        body :body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (e) {
      _logError('Error sending local notification', error: e);
    }
  }

  /// Get image source for notification
  Future<ByteArrayAndroidBitmap> _getImageSource(String imageUrl) async {
    try {
      final response = await supabase.storage.from('notifications').download(imageUrl);
      return ByteArrayAndroidBitmap(response);
    } catch (e) {
      _logError('Error loading notification image', error: e);
      return ByteArrayAndroidBitmap(Uint8List(0));
    }
  }

  /// Schedule notification
  Future<void> scheduleNotification({
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
    int id = 0,
    String? imageUrl,
  }) async {
    try {
      final tz.TZDateTime scheduledTZ = tz.TZDateTime.from(
        scheduledTime,
        tz.local,
      );

      final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'scheduled_channel',
        'Scheduled Notifications',
        channelDescription: 'Scheduled notifications from TiffyNZ',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        icon: '@mipmap/ic_launcher',
        largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
        styleInformation: imageUrl != null
            ? BigPictureStyleInformation(
                await _getImageSource(imageUrl),
                contentTitle: title,
                summaryText: body,
              )
            : null,
        fullScreenIntent: true,
      );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final NotificationDetails details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.zonedSchedule(
  id: id,
  title: title,
  body: body,
  scheduledDate: scheduledTZ,
  notificationDetails: details,
  payload: payload,
  androidScheduleMode: AndroidScheduleMode.exact,
  matchDateTimeComponents: DateTimeComponents.time,
);
    } catch (e) {
      _logError('Error scheduling notification', error: e);
    }
  }

  /// Handle notification tap when app is in foreground
  void _onNotificationTap(NotificationResponse response) {
    _handleNotificationPayload(response.payload);
  }

  /// Handle notification tap when app is in background
  @pragma('vm:entry-point')
  static void _onBackgroundNotificationTap(NotificationResponse response) {
    // Handle notification tap in background
    _handleBackgroundNotificationPayload(response.payload);
  }

  /// Handle notification payload
  static void _handleNotificationPayload(String? payload) {
    if (payload == null) return;

    try {
      final data = Map<String, dynamic>.from(
        json.decode(payload) as Map<String, dynamic>
      );
      _navigateToScreen(data);
    } catch (e) {
      debugPrint('Error handling notification payload: $e');
    }
  }

  /// Handle background notification payload
  static void _handleBackgroundNotificationPayload(String? payload) {
    if (payload == null) return;
    // Handle in background
    debugPrint('Background notification payload: $payload');
  }

  /// Navigate to screen based on notification data
  static void _navigateToScreen(Map<String, dynamic> data) {
    // Get current context from navigator key
    final context = navigatorKey.currentContext;
    if (context == null) return;

    final type = data['type'];
    final id = data['id'];

    switch (type) {
      case 'order':
        Navigator.pushNamed(context, '/order-details', arguments: id);
        break;
      case 'wallet':
        Navigator.pushNamed(context, '/wallet');
        break;
      case 'subscription':
        Navigator.pushNamed(context, '/subscription-details', arguments: id);
        break;
      case 'promotion':
        Navigator.pushNamed(context, '/promotion-details', arguments: id);
        break;
      default:
        Navigator.pushNamed(context, '/notifications');
    }
  }

  /// Get all notifications for current user
  Future<List<Map<String, dynamic>>> getUserNotifications({
    int limit = 50,
    bool unreadOnly = false,
  }) async {
    try {
      final uid = await _authService.getCurrentUserId();
      var query = supabase
          .from('notifications')
          .select()
          .eq('uid', uid)
          .order('created_at', ascending: false)
          .limit(limit);

      if (unreadOnly) {
       // Use a separate query with the filter
        final response = await supabase
            .from('notifications')
            .select()
            .eq('uid', uid)
            .eq('is_read', false)
            .order('created_at', ascending: false)
            .limit(limit);
        
        return (response as List).cast<Map<String, dynamic>>();
      }

      final response = await query;
      return (response as List).cast<Map<String, dynamic>>();
    } catch (e) {
      _logError('Error fetching notifications', error: e);
      return [];
    }
  }

  /// Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      await supabase
          .from('notifications')
          .update({
            'is_read': true,
            'read_at': DateTime.now().toIso8601String(),
          })
          .eq('id', notificationId);
    } catch (e) {
      _logError('Error marking notification as read', error: e);
    }
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead() async {
    try {
      final uid = await _authService.getCurrentUserId();
      await supabase
          .from('notifications')
          .update({
            'is_read': true,
            'read_at': DateTime.now().toIso8601String(),
          })
          .eq('uid', uid)
          .eq('is_read', false);
    } catch (e) {
      _logError('Error marking all notifications as read', error: e);
    }
  }

  /// Delete notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      await supabase
          .from('notifications')
          .delete()
          .eq('id', notificationId);
    } catch (e) {
      _logError('Error deleting notification', error: e);
    }
  }

  /// Get unread notification count
  Future<int> getUnreadCount() async {
    try {
      final uid = await _authService.getCurrentUserId();
      final response = await supabase
          .from('notifications')
          .select()
          .eq('uid', uid)
          .eq('is_read', false);

      return response.length;
    } catch (e) {
      _logError('Error getting unread count', error: e);
      return 0;
    }
  }

  /// Save a notification to the database and show a local alert for the current user.
  Future<bool> sendPushNotification({
    required String uid,
    required String title,
    required String body,
    Map<String, dynamic>? data,
    String? imageUrl,
  }) async {
    try {
      await supabase.from('notifications').insert({
        'id': generateId(),
        'uid': uid,
        'title': title,
        'body': body,
        'data': data ?? {},
        'image_url': imageUrl,
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      });

      if (_authService.getCurrentUser()?.id == uid) {
        await sendLocalNotification(
          title: title,
          body: body,
          payload: json.encode(data ?? {}),
          imageUrl: imageUrl,
        );
      }

      return true;
    } catch (e) {
      _logError('Error sending notification', error: e);
      return false;
    }
  }

  /// Save notifications for multiple users in the database.
  Future<bool> sendBulkNotification({
    required List<String> uids,
    required String title,
    required String body,
    Map<String, dynamic>? data,
    String? imageUrl,
  }) async {
    try {
      for (final uid in uids) {
        await supabase.from('notifications').insert({
          'id': generateId(),
          'uid': uid,
          'title': title,
          'body': body,
          'data': data ?? {},
          'image_url': imageUrl,
          'is_read': false,
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      return true;
    } catch (e) {
      _logError('Error sending bulk notifications', error: e);
      return false;
    }
  }

  /// Send order status notification
  Future<void> sendOrderStatusNotification({
    required String uid,
    required String orderId,
    required String status,
    required String mealName,
  }) async {
    final title = 'Order Update: $status';
    final body = 'Your order for $mealName is now $status';
    
    await sendPushNotification(
      uid: uid,
      title: title,
      body: body,
      data: {
        'type': 'order',
        'id': orderId,
        'status': status,
      },
    );
  }

  /// Send subscription notification
  Future<void> sendSubscriptionNotification({
    required String uid,
    required String subscriptionId,
    required String planName,
    required String type,
  }) async {
    String title, body;
    
    switch (type) {
      case 'active':
        title = 'Subscription Active';
        body = 'Your $planName subscription is now active!';
        break;
      case 'expiring':
        title = 'Subscription Expiring Soon';
        body = 'Your $planName subscription will expire in 3 days.';
        break;
      case 'cancelled':
        title = 'Subscription Cancelled';
        body = 'Your $planName subscription has been cancelled.';
        break;
      case 'renewed':
        title = 'Subscription Renewed';
        body = 'Your $planName subscription has been renewed successfully!';
        break;
      default:
        title = 'Subscription Update';
        body = 'Your $planName subscription has been updated.';
    }

    await sendPushNotification(
      uid: uid,
      title: title,
      body: body,
      data: {
        'type': 'subscription',
        'id': subscriptionId,
        'action': type,
      },
    );
  }

  /// Send wallet notification
  Future<void> sendWalletNotification({
    required String uid,
    required double amount,
    required String type,
    required String description,
    String? transactionId,
  }) async {
    final title = type == 'credit' 
        ? 'Wallet Credited' 
        : 'Wallet Debited';
    final body = type == 'credit'
        ? '₹$amount added to your wallet for $description'
        : '₹$amount deducted from your wallet for $description';

    await sendPushNotification(
      uid: uid,
      title: title,
      body: body,
      data: {
        'type': 'wallet',
        'id': transactionId ?? '',
        'amount': amount.toString(),
        'action': type,
      },
    );
  }

  /// Send daily meal reminder
  Future<void> sendDailyMealReminder(String uid) async {
    await sendPushNotification(
      uid: uid,
      title: '⏰ Meal Time!',
      body: "Don't forget to order your meal for today!",
      data: {
        'type': 'reminder',
        'action': 'daily_meal',
      },
    );
  }

  /// Send promotional notification
  Future<void> sendPromotionNotification({
    required String uid,
    required String title,
    required String description,
    required String promoCode,
    double? discount,
  }) async {
    final body = discount != null
        ? '$description Get ${discount.toStringAsFixed(0)}% off with code: $promoCode'
        : '$description Promo code: $promoCode';

    await sendPushNotification(
      uid: uid,
      title: title,
      body: body,
      data: {
        'type': 'promotion',
        'code': promoCode,
        'discount': discount?.toString() ?? '',
      },
    );
  }

  /// Cancel all scheduled notifications
  Future<void> cancelAllScheduledNotifications() async {
    await _localNotifications.cancelAll();
  }

  /// Cancel specific scheduled notification
  Future<void> cancelScheduledNotification(int id) async {
    await _localNotifications.cancel(id:id);
  }

  /// Remove device token
  Future<void> removeDeviceToken(String token) async {
    try {
      await supabase
          .from('user_devices')
          .update({'is_active': false})
          .eq('fcm_token', token);
    } catch (e) {
      _logError('Error removing device token', error: e);
    }
  }

  /// Public initialize method for main.dart
  Future<void> initializeNotifications() async {
    await _initializeNotifications();
  }

  // Private logging methods
  void _logInfo(String message) {
    if (kDebugMode) {
      debugPrint('INFO: $message');
    }
  }

  void _logWarning(String message) {
    if (kDebugMode) {
      debugPrint('WARNING: $message');
    }
  }

  void _logError(String message, {dynamic error}) {
    if (kDebugMode) {
      debugPrint('ERROR: $message');
      if (error != null) {
        debugPrint('Error details: $error');
      }
    }
  }
}

// Global navigator key for handling notification navigation
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();