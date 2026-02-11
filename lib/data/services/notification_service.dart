import 'dart:convert';
import 'dart:ui' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service for showing local notifications
/// Used when M-Pesa SMS arrives while app is in background/killed
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  // Notification channel for Android
  static const String _channelId = 'haba_savings_channel';
  static const String _channelName = 'Savings Notifications';
  static const String _channelDesc = 'Notifications for M-Pesa roundup savings';

  // Keys for storing pending notification data
  static const String _pendingSavingsKey = 'pending_savings_notification';

  /// Initialize the notification service
  Future<void> initialize({
    required Function(String? payload) onNotificationTapped,
  }) async {
    // Android settings
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS settings
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        print('🔔 Notification tapped! Payload: ${response.payload}');
        onNotificationTapped(response.payload);
      },
    );

    // Create notification channel for Android
    await _createNotificationChannel();

    print('✅ Notification service initialized');
  }

  /// Create Android notification channel
  Future<void> _createNotificationChannel() async {
    const androidChannel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDesc,
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);
  }

  /// Request notification permission (iOS and Android 13+)
  Future<bool> requestPermission() async {
    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }

    return true;
  }

  /// Show a savings notification when M-Pesa transaction detected
  Future<void> showSavingsNotification({
    required double amountSpent,
    required double amountToSave,
    required String recipient,
    required String mpesaCode,
    required double roundedTo,
  }) async {
    print('🔔 showSavingsNotification called');
    print('🔔 amountSpent: $amountSpent, amountToSave: $amountToSave');

    try {
      // Store the notification data for when user taps
      await _storePendingSavings(
        amountSpent: amountSpent,
        amountToSave: amountToSave,
        recipient: recipient,
        mpesaCode: mpesaCode,
        roundedTo: roundedTo,
      );
      print('🔔 Pending savings stored');

      // Create payload with transaction data
      final payload = jsonEncode({
        'type': 'savings',
        'amount_spent': amountSpent,
        'amount_to_save': amountToSave,
        'recipient': recipient,
        'mpesa_code': mpesaCode,
        'rounded_to': roundedTo,
        'timestamp': DateTime.now().toIso8601String(),
      });
      print('🔔 Payload created');

      // Android notification details
      final androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        color: const Color(0xFF00A651),
        playSound: true,
        enableVibration: true,
        styleInformation: BigTextStyleInformation(
          'You spent KES ${amountSpent.toStringAsFixed(0)} at $recipient. Tap to save the change!',
          contentTitle:
              '💰 Round up & save KES ${amountToSave.toStringAsFixed(0)}?',
        ),
      );
      print('🔔 Android details created');

      // iOS notification details
      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      // Format the notification text
      final title =
          '💰 Round up & save KES ${amountToSave.toStringAsFixed(0)}?';
      final body =
          'You spent KES ${amountSpent.toStringAsFixed(0)} at $recipient. '
          'Tap to save the change!';

      final notificationId = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      print('🔔 About to show notification with ID: $notificationId');
      print('🔔 Title: $title');
      print('🔔 Body: $body');

      await _notifications.show(
        notificationId,
        title,
        body,
        notificationDetails,
        payload: payload,
      );

      print('🔔 Notification shown successfully!');
    } catch (e, stack) {
      print('❌ showSavingsNotification ERROR: $e');
      print('❌ STACK: $stack');
      rethrow;
    }
  }

  /// Store pending savings data (for when user taps notification)
  Future<void> _storePendingSavings({
    required double amountSpent,
    required double amountToSave,
    required String recipient,
    required String mpesaCode,
    required double roundedTo,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode({
      'amount_spent': amountSpent,
      'amount_to_save': amountToSave,
      'recipient': recipient,
      'mpesa_code': mpesaCode,
      'rounded_to': roundedTo,
      'timestamp': DateTime.now().toIso8601String(),
    });
    await prefs.setString(_pendingSavingsKey, data);
  }

  /// Get pending savings data (when user opens app from notification)
  static Future<Map<String, dynamic>?> getPendingSavings() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_pendingSavingsKey);
    if (data == null) return null;

    try {
      return jsonDecode(data) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  /// Clear pending savings (after user acts on it)
  static Future<void> clearPendingSavings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingSavingsKey);
  }

  /// Check if there are pending savings to process
  static Future<bool> hasPendingSavings() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_pendingSavingsKey);
  }

  /// Cancel all notifications
  Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }
}
