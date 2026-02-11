import 'package:telephony_fix/telephony.dart'; // Changed from telephony
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'dart:convert';
import 'dart:ui' show Color;
import 'package:flutter/widgets.dart';

// ============================================================
// BACKGROUND SMS HANDLER - RE-ENABLED with telephony_fix
// ============================================================
// The telephony_fix package fixes the isolate/tree-shaking bug
// that caused crashes in release mode with the original package.
// ============================================================

/// CRITICAL: This must be a TOP-LEVEL function (not inside a class)
/// CRITICAL: Must have @pragma('vm:entry-point') annotation
/// This runs when SMS arrives and app is killed/background
/// Runs in separate isolate - must initialize Flutter bindings first
@pragma('vm:entry-point')
Future<void> backgroundMessageHandler(SmsMessage message) async {
  print('📬 BACKGROUND: SMS received from ${message.address}');

  // CRITICAL: Initialize Flutter bindings for background isolate
  WidgetsFlutterBinding.ensureInitialized();

  final address = message.address?.toUpperCase() ?? '';
  final body = message.body ?? '';

  // Only process M-Pesa messages
  if (!address.contains('MPESA') && !address.contains('M-PESA')) {
    print('📬 BACKGROUND: Not M-Pesa, ignoring');
    return;
  }

  print('📬 BACKGROUND: M-Pesa message detected!');
  print(
      '📬 BACKGROUND: Body preview: ${body.substring(0, body.length > 50 ? 50 : body.length)}...');

  // Parse the message
  final transaction = BackgroundSmsParser.parse(body);
  if (transaction == null) {
    print('📬 BACKGROUND: Could not parse transaction');
    return;
  }

  if (!transaction['is_spending']) {
    print('📬 BACKGROUND: Not a spending transaction, ignoring');
    return;
  }

  print(
      '📬 BACKGROUND: Spending detected - ${transaction['amount']} to ${transaction['recipient']}');

  // Calculate roundup
  final amount = transaction['amount'] as double;
  final roundup = BackgroundSmsParser.calculateRoundup(amount);
  final toSave = roundup - amount;

  if (toSave <= 0) {
    print('📬 BACKGROUND: No roundup needed');
    return;
  }

  print('📬 BACKGROUND: Roundup $amount → $roundup, save $toSave');

  // Store for when app opens - APPEND to list instead of overwriting
  try {
    final prefs = await SharedPreferences.getInstance();

    // Get existing pending transactions
    final existingJson = prefs.getString('pending_savings_list');
    List<Map<String, dynamic>> pendingList = [];

    if (existingJson != null) {
      try {
        final decoded = jsonDecode(existingJson);
        if (decoded is List) {
          pendingList = List<Map<String, dynamic>>.from(
              decoded.map((item) => Map<String, dynamic>.from(item)));
        }
      } catch (e) {
        print('📬 BACKGROUND: Could not parse existing list, starting fresh');
      }
    }

    // Add new transaction to list
    pendingList.add({
      'amount_spent': amount,
      'amount_to_save': toSave,
      'rounded_to': roundup,
      'recipient': transaction['recipient'],
      'mpesa_code': transaction['code'],
      'timestamp': DateTime.now().toIso8601String(),
    });

    // Keep only last 20 transactions to prevent memory issues
    if (pendingList.length > 20) {
      pendingList = pendingList.sublist(pendingList.length - 20);
    }

    await prefs.setString('pending_savings_list', jsonEncode(pendingList));
    print(
        '📬 BACKGROUND: Saved pending transaction (${pendingList.length} total in queue)');
  } catch (e) {
    print('❌ BACKGROUND: Failed to save to SharedPreferences: $e');
  }

  // Show notification directly (not via service singleton)
  await _showBackgroundNotification(
    amountSpent: amount,
    amountToSave: toSave,
    recipient: transaction['recipient'] as String,
    mpesaCode: transaction['code'] as String,
  );
}

/// Show notification from background isolate
/// Must initialize plugin here since we're in a separate isolate
Future<void> _showBackgroundNotification({
  required double amountSpent,
  required double amountToSave,
  required String recipient,
  required String mpesaCode,
}) async {
  try {
    print('🔔 BACKGROUND: Initializing notification plugin...');

    final FlutterLocalNotificationsPlugin notifications =
        FlutterLocalNotificationsPlugin();

    // Initialize for this isolate
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await notifications.initialize(initSettings);
    print('🔔 BACKGROUND: Plugin initialized');

    // Create/ensure channel exists
    const channel = AndroidNotificationChannel(
      'haba_savings_channel',
      'Savings Notifications',
      description: 'Notifications for M-Pesa roundup savings',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    final androidPlugin = notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(channel);
      print('🔔 BACKGROUND: Channel created');
    }

    // Payload for when user taps
    final payload = jsonEncode({
      'type': 'savings',
      'amount_spent': amountSpent,
      'amount_to_save': amountToSave,
      'recipient': recipient,
      'mpesa_code': mpesaCode,
    });

    // Notification details
    final androidDetails = AndroidNotificationDetails(
      'haba_savings_channel',
      'Savings Notifications',
      channelDescription: 'Notifications for M-Pesa roundup savings',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: const Color(0xFF00A651),
      playSound: true,
      enableVibration: true,
      fullScreenIntent: true, // Makes it more prominent
      category: AndroidNotificationCategory.message,
      visibility: NotificationVisibility.public,
      styleInformation: BigTextStyleInformation(
        'You spent KES ${amountSpent.toStringAsFixed(0)} at $recipient. Tap to save the change!',
        contentTitle:
            '💰 Round up & save KES ${amountToSave.toStringAsFixed(0)}?',
        summaryText: 'Haba Haba Savings',
      ),
    );

    final notificationDetails = NotificationDetails(android: androidDetails);

    final notificationId = mpesaCode.hashCode.abs() %
        2147483647; // Deterministic ID from mpesa_code

    print('🔔 BACKGROUND: Showing notification ID: $notificationId');
    print(
        '🔔 BACKGROUND: Amount: $amountSpent, Save: $amountToSave, Recipient: $recipient');

    await notifications.show(
      notificationId,
      '💰 Round up & save KES ${amountToSave.toStringAsFixed(0)}?',
      'You spent KES ${amountSpent.toStringAsFixed(0)} at $recipient. Tap to save!',
      notificationDetails,
      payload: payload,
    );

    print('🔔 BACKGROUND: Notification shown successfully!');
  } catch (e, stack) {
    print('❌ BACKGROUND: Notification error: $e');
    print('❌ BACKGROUND STACK: $stack');
  }
}

/// Lightweight parser for background processing
/// Must be static/simple since it runs in isolate
class BackgroundSmsParser {
  static Map<String, dynamic>? parse(String body) {
    // Skip non-transactions
    if (body.contains('failed') ||
        body.contains('cancelled') ||
        !body.toLowerCase().contains('confirmed')) {
      return null;
    }

    // Skip payment processors (our own Paystack transactions)
    final upperBody = body.toUpperCase();
    if (upperBody.contains('PAYSTACK') ||
        upperBody.contains('FLUTTERWAVE') ||
        upperBody.contains('CELLULANT')) {
      return null;
    }

    // Skip Fuliza-only notifications
    if (body.contains('Fuliza M-Pesa outstanding') &&
        !body.contains('paid to') &&
        !body.contains('sent to')) {
      return null;
    }

    // Extract transaction code
    final codeMatch =
        RegExp(r'^([A-Z0-9]{10})\s+Confirmed', caseSensitive: false)
            .firstMatch(body);
    if (codeMatch == null) return null;
    final code = codeMatch.group(1)!;

    // Try to extract amount and recipient
    double? amount;
    String? recipient;
    bool isSpending = false;

    // "paid to" pattern (Buy Goods / Till)
    final paidMatch = RegExp(
      r'Ksh\s?([\d,]+\.?\d*)\s+paid\s+to\s+([A-Z0-9][A-Z0-9\s\.]+?)(?:\s*\.|\s+on)',
      caseSensitive: false,
    ).firstMatch(body);

    // "sent to" pattern (Send Money)
    final sentMatch = RegExp(
      r'Ksh\s?([\d,]+\.?\d*)\s+sent\s+to\s+([A-Z][A-Za-z\s]+?)(?:\s+on|\s+\d)',
      caseSensitive: false,
    ).firstMatch(body);

    // Withdrawal pattern
    final withdrawMatch = RegExp(
      r'Withdraw\s+Ksh\s?([\d,]+\.?\d*)',
      caseSensitive: false,
    ).firstMatch(body);

    if (paidMatch != null) {
      amount = double.tryParse(paidMatch.group(1)!.replaceAll(',', ''));
      recipient = paidMatch.group(2)?.trim();
      isSpending = true;
    } else if (sentMatch != null) {
      amount = double.tryParse(sentMatch.group(1)!.replaceAll(',', ''));
      recipient = sentMatch.group(2)?.trim();
      isSpending = true;
    } else if (withdrawMatch != null) {
      amount = double.tryParse(withdrawMatch.group(1)!.replaceAll(',', ''));
      recipient = 'Agent Withdrawal';
      isSpending = true;
    }

    if (amount == null || amount <= 0) return null;

    return {
      'code': code,
      'amount': amount,
      'recipient': recipient ?? 'Unknown',
      'is_spending': isSpending,
    };
  }

  /// Simple roundup calculation for background
  /// Rounds to nearest 10 for small amounts, 50 for larger
  static double calculateRoundup(double amount) {
    if (amount <= 100) {
      return ((amount / 10).ceil() * 10).toDouble();
    } else if (amount <= 500) {
      return ((amount / 50).ceil() * 50).toDouble();
    } else {
      return ((amount / 100).ceil() * 100).toDouble();
    }
  }
}

// ============================================================
// MAIN SMS SERVICE CLASS
// ============================================================

class SmsService {
  static final SmsService _instance = SmsService._internal();
  factory SmsService() => _instance;
  SmsService._internal();

  final Telephony _telephony = Telephony.instance;
  bool _isListening = false;
  final Set<String> _processedCodes = {};

  // For polling fallback
  DateTime? _lastCheckedTime;

  // Notification plugin for foreground notifications
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  // ============ Initialization ============

  Future<void> initialize() async {
    print('📱 Initializing SMS Service with telephony_fix...');

    // Initialize notifications
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create notification channel
    const channel = AndroidNotificationChannel(
      'haba_savings_channel',
      'Savings Notifications',
      description: 'Notifications for M-Pesa roundup savings',
      importance: Importance.high,
    );

    final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(channel);
    }

    print('✅ SMS Service initialized');
  }

  void _onNotificationTapped(NotificationResponse response) {
    print('🔔 Notification tapped: ${response.payload}');
    // Handle notification tap - navigate to savings screen
    // This will be handled by the app's navigation
  }

  // ============ Permissions ============

  Future<bool> requestSmsPermission() async {
    print('📱 Requesting SMS permissions...');

    // Request via telephony first (handles Android-specific flow)
    final telephonyGranted = await _telephony.requestSmsPermissions ?? false;

    if (!telephonyGranted) {
      // Fallback to permission_handler
      final status = await Permission.sms.request();
      if (!status.isGranted) {
        print('❌ SMS permission denied');
        return false;
      }
    }

    // Also request notification permission for Android 13+
    final notificationStatus = await Permission.notification.request();
    if (!notificationStatus.isGranted) {
      print('⚠️ Notification permission denied - notifications won\'t show');
    }

    print('✅ SMS permissions granted');
    return true;
  }

  Future<bool> hasSmsPermission() async {
    final status = await Permission.sms.status;
    return status.isGranted;
  }

  // ============ Fetch Historical SMS ============

  Future<List<MpesaTransaction>> fetchRecentMpesaMessages({
    int maxCount = 100,
    DateTime? since,
  }) async {
    print('📥 Fetching M-Pesa messages...');

    final hasPermission = await hasSmsPermission();
    if (!hasPermission) {
      print('❌ No SMS permission');
      return [];
    }

    try {
      // Build filter for M-Pesa messages
      List<SmsFilter> filters = [
        SmsFilter.where(SmsColumn.ADDRESS).like('MPESA'),
      ];

      final messages = await _telephony.getInboxSms(
        columns: [
          SmsColumn.ADDRESS,
          SmsColumn.BODY,
          SmsColumn.DATE,
          SmsColumn.ID,
        ],
        filter: filters.isNotEmpty ? filters[0] : null,
        sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.DESC)],
      );

      print('📬 Found ${messages.length} M-Pesa messages');

      final List<MpesaTransaction> transactions = [];

      for (final message in messages) {
        // Filter by date if specified
        if (since != null && message.date != null) {
          final messageDate =
              DateTime.fromMillisecondsSinceEpoch(message.date!);
          if (messageDate.isBefore(since)) {
            continue;
          }
        }

        final transaction = parseMpesaMessage(message);
        if (transaction != null) {
          transactions.add(transaction);
          if (transactions.length >= maxCount) break;
        }
      }

      print('✅ Parsed ${transactions.length} valid transactions');
      return transactions;
    } catch (e) {
      print('❌ Error fetching SMS: $e');
      return [];
    }
  }

  /// Fetch only spending transactions (for savings calculation)
  Future<List<MpesaTransaction>> fetchSpendingTransactions({
    int maxCount = 50,
    DateTime? since,
  }) async {
    final all = await fetchRecentMpesaMessages(
      maxCount: maxCount * 2, // Fetch more to filter
      since: since,
    );

    return all.where((t) => t.isSpending).take(maxCount).toList();
  }

  /// Check for new transactions since last check (polling fallback)
  Future<List<MpesaTransaction>> checkForNewTransactions() async {
    final since =
        _lastCheckedTime ?? DateTime.now().subtract(const Duration(minutes: 5));
    _lastCheckedTime = DateTime.now();

    final transactions = await fetchSpendingTransactions(
      maxCount: 10,
      since: since,
    );

    // Filter out already processed
    final newTransactions = transactions
        .where((t) => !_processedCodes.contains(t.transactionCode))
        .toList();

    // Mark as processed
    for (final t in newTransactions) {
      _processedCodes.add(t.transactionCode);
    }

    // Limit memory usage
    if (_processedCodes.length > 500) {
      final toRemove = _processedCodes.take(250).toList();
      _processedCodes.removeAll(toRemove);
    }

    return newTransactions;
  }

  /// Check for pending notifications stored by background handler
  /// Returns a single pending transaction (first in queue) - for backwards compatibility
  Future<Map<String, dynamic>?> checkPendingBackgroundNotification() async {
    final all = await getAllPendingTransactions();
    return all.isNotEmpty ? all.first : null;
  }

  /// Get ALL pending transactions from background
  /// Returns list of transactions with their amounts to save
  /// Automatically cleans up expired transactions (> 24 hours old)
  Future<List<Map<String, dynamic>>> getAllPendingTransactions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pendingJson = prefs.getString('pending_savings_list');

      if (pendingJson != null) {
        final decoded = jsonDecode(pendingJson);
        if (decoded is List) {
          final allTransactions = List<Map<String, dynamic>>.from(
              decoded.map((item) => Map<String, dynamic>.from(item)));

          // Filter out expired transactions (> 24 hours old)
          final now = DateTime.now();
          final validTransactions = allTransactions.where((tx) {
            final timestampStr = tx['timestamp'] as String?;
            if (timestampStr == null) return true; // Keep if no timestamp

            try {
              final timestamp = DateTime.parse(timestampStr);
              final age = now.difference(timestamp);
              return age.inHours < 24; // Keep if less than 24 hours old
            } catch (e) {
              return true; // Keep if can't parse
            }
          }).toList();

          // If we removed any, save the cleaned list
          if (validTransactions.length != allTransactions.length) {
            final removed = allTransactions.length - validTransactions.length;
            print('🧹 Cleaned $removed expired transactions (> 24 hours old)');

            if (validTransactions.isEmpty) {
              await prefs.remove('pending_savings_list');
            } else {
              await prefs.setString(
                  'pending_savings_list', jsonEncode(validTransactions));
            }
          }

          return validTransactions;
        }
      }
    } catch (e) {
      print('❌ Error getting pending transactions: $e');
    }
    return [];
  }

  /// Get a specific pending transaction by mpesa_code
  Future<Map<String, dynamic>?> getPendingTransactionByCode(
      String mpesaCode) async {
    final all = await getAllPendingTransactions();
    try {
      return all.firstWhere((tx) => tx['mpesa_code'] == mpesaCode);
    } catch (e) {
      return null; // Not found
    }
  }

  /// Get aggregated totals for all pending transactions
  Future<Map<String, dynamic>> getPendingTransactionsSummary() async {
    final pending = await getAllPendingTransactions();

    if (pending.isEmpty) {
      return {
        'count': 0,
        'total_to_save': 0.0,
        'total_spent': 0.0,
        'transactions': [],
      };
    }

    double totalToSave = 0;
    double totalSpent = 0;

    for (final tx in pending) {
      totalToSave += (tx['amount_to_save'] as num?)?.toDouble() ?? 0;
      totalSpent += (tx['amount_spent'] as num?)?.toDouble() ?? 0;
    }

    return {
      'count': pending.length,
      'total_to_save': totalToSave,
      'total_spent': totalSpent,
      'transactions': pending,
    };
  }

  /// Clear all pending transactions (call after user saves or dismisses)
  /// Also cancels all related notifications
  Future<void> clearPendingTransactions() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Get the transactions before clearing so we can cancel their notifications
      final pendingJson = prefs.getString('pending_savings_list');
      List<String> mpesaCodes = [];

      if (pendingJson != null) {
        try {
          final decoded = jsonDecode(pendingJson);
          if (decoded is List) {
            mpesaCodes = decoded
                .map((tx) => tx['mpesa_code'] as String?)
                .where((code) => code != null)
                .cast<String>()
                .toList();
          }
        } catch (e) {
          print('⚠️ Error parsing pending for notification cancel: $e');
        }
      }

      // Clear the pending list
      final removed = await prefs.remove('pending_savings_list');
      print('🗑️ Removed pending_savings_list: $removed');

      // Force commit to disk
      await prefs.reload();

      // Verify it's actually cleared
      final verifyJson = prefs.getString('pending_savings_list');
      if (verifyJson != null) {
        print('⚠️ WARNING: pending_savings_list still exists after removal!');
        print('⚠️ Content: $verifyJson');
        // Try setting to empty array instead
        await prefs.setString('pending_savings_list', '[]');
        print('🔄 Set to empty array instead');
      } else {
        print('✅ Verified: pending_savings_list is cleared');
      }

      // Cancel all notifications for these transactions
      if (mpesaCodes.isNotEmpty) {
        await cancelNotificationsForTransactions(mpesaCodes);
        print('🔕 Cancelled ${mpesaCodes.length} notifications');
      }
    } catch (e) {
      print('❌ Error clearing pending transactions: $e');
    }
  }

  /// Remove a specific transaction from pending list by mpesa_code
  Future<void> removePendingTransaction(String mpesaCode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pending = await getAllPendingTransactions();

      pending.removeWhere((tx) => tx['mpesa_code'] == mpesaCode);

      if (pending.isEmpty) {
        await prefs.remove('pending_savings_list');
      } else {
        await prefs.setString('pending_savings_list', jsonEncode(pending));
      }
      print('✅ Removed transaction $mpesaCode from pending');

      // Also cancel the notification for this transaction
      await cancelNotificationForTransaction(mpesaCode);
    } catch (e) {
      print('❌ Error removing pending transaction: $e');
    }
  }

  /// Cancel a notification by mpesa_code
  Future<void> cancelNotificationForTransaction(String mpesaCode) async {
    try {
      final notificationId = mpesaCode.hashCode.abs() % 2147483647;
      await _notifications.cancel(notificationId);
      print('🔕 Cancelled notification for $mpesaCode (ID: $notificationId)');
    } catch (e) {
      print('⚠️ Could not cancel notification: $e');
    }
  }

  /// Cancel notifications for multiple transactions
  Future<void> cancelNotificationsForTransactions(
      List<String> mpesaCodes) async {
    for (final code in mpesaCodes) {
      await cancelNotificationForTransaction(code);
    }
  }

  /// Check if a transaction was already saved (not in pending list)
  Future<bool> isTransactionAlreadySaved(String mpesaCode) async {
    final pending = await getAllPendingTransactions();
    return !pending.any((tx) => tx['mpesa_code'] == mpesaCode);
  }

  /// Debug: Print current pending state
  Future<void> debugPrintPendingState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pendingJson = prefs.getString('pending_savings_list');

      print('═══════════════════════════════════════');
      print('📋 DEBUG: Pending Transactions State');
      print('═══════════════════════════════════════');

      if (pendingJson == null) {
        print('✅ pending_savings_list is NULL (cleared)');
      } else if (pendingJson == '[]') {
        print('✅ pending_savings_list is empty array');
      } else {
        print('⚠️ pending_savings_list has content:');
        try {
          final decoded = jsonDecode(pendingJson);
          if (decoded is List) {
            print('   Count: ${decoded.length}');
            for (int i = 0; i < decoded.length; i++) {
              final tx = decoded[i];
              print(
                  '   [$i] ${tx['mpesa_code']} - KES ${tx['amount_to_save']} - ${tx['recipient']}');
              print('       Timestamp: ${tx['timestamp']}');
            }
          }
        } catch (e) {
          print('   Raw JSON: $pendingJson');
        }
      }
      print('═══════════════════════════════════════');
    } catch (e) {
      print('❌ Debug error: $e');
    }
  }

  // ============ Message Parsing ============

  MpesaTransaction? parseMpesaMessage(SmsMessage message) {
    final body = message.body ?? '';
    final address = message.address?.toUpperCase() ?? '';

    // Skip if not M-Pesa
    if (!address.contains('MPESA') && !address.contains('M-PESA')) {
      return null;
    }

    // Skip failed/cancelled transactions
    if (body.toLowerCase().contains('failed') ||
        body.toLowerCase().contains('cancelled') ||
        body.toLowerCase().contains('could not be processed')) {
      return null;
    }

    // Must be confirmed
    if (!body.toLowerCase().contains('confirmed')) {
      return null;
    }

    // Skip payment processor transactions (our own Paystack deposits)
    final upperBody = body.toUpperCase();
    if (upperBody.contains('PAYSTACK') ||
        upperBody.contains('FLUTTERWAVE') ||
        upperBody.contains('CELLULANT')) {
      print('⏭️ Skipping payment processor transaction');
      return null;
    }

    // Skip Fuliza-only notifications
    if (body.contains('Fuliza M-Pesa outstanding') &&
        !body.contains('paid to') &&
        !body.contains('sent to')) {
      return null;
    }

    try {
      // Extract transaction code (10 alphanumeric characters at start)
      final codeMatch =
          RegExp(r'^([A-Z0-9]{10})\s+Confirmed', caseSensitive: false)
              .firstMatch(body);
      final String? transactionCode = codeMatch?.group(1);

      if (transactionCode == null) {
        return null;
      }

      // Determine transaction type and extract amount
      double? amount;
      TransactionType type;
      String? recipient;

      // Pattern for "paid to" (Buy Goods / Till)
      final paidToMatch = RegExp(
        r'Ksh\s?([\d,]+\.?\d*)\s+paid\s+to\s+([A-Z0-9][A-Z0-9\s\.]+?)(?:\s*\.|\s+on)',
        caseSensitive: false,
      ).firstMatch(body);

      // Pattern for "sent to" (Send Money)
      final sentToMatch = RegExp(
        r'Ksh\s?([\d,]+\.?\d*)\s+sent\s+to\s+([A-Z][A-Za-z\s]+?)(?:\s+on|\s+\d)',
        caseSensitive: false,
      ).firstMatch(body);

      // Pattern for withdrawal
      final withdrawMatch = RegExp(
        r'Withdraw\s+Ksh\s?([\d,]+\.?\d*)',
        caseSensitive: false,
      ).firstMatch(body);

      if (paidToMatch != null) {
        type = TransactionType.sent;
        amount = _parseAmount(paidToMatch.group(1));
        recipient = paidToMatch.group(2)?.trim();
        print('💳 Parsed BUY GOODS: $amount to $recipient');
      } else if (sentToMatch != null) {
        type = TransactionType.sent;
        amount = _parseAmount(sentToMatch.group(1));
        recipient = sentToMatch.group(2)?.trim();
        print('💸 Parsed SEND MONEY: $amount to $recipient');
      } else if (withdrawMatch != null) {
        type = TransactionType.sent;
        amount = _parseAmount(withdrawMatch.group(1));
        recipient = 'Agent Withdrawal';
        print('🏧 Parsed WITHDRAWAL: $amount');
      } else if (body.contains('received') ||
          body.contains('You have received')) {
        type = TransactionType.received;
        final receivedMatch = RegExp(
          r'received\s+Ksh\s?([\d,]+\.?\d*)',
          caseSensitive: false,
        ).firstMatch(body);
        if (receivedMatch != null) {
          amount = _parseAmount(receivedMatch.group(1));
        }
        recipient = 'Received';
        print('📥 Parsed RECEIVED: $amount');
      } else {
        return null;
      }

      if (amount == null || amount <= 0) {
        return null;
      }

      // Extract transaction date from SMS body
      DateTime transactionDate = _extractTransactionDate(body, message);

      // Extract balance
      double? balance;
      final balanceMatch = RegExp(
        r'New M-PESA balance is Ksh\s?([\d,]+\.?\d*)',
        caseSensitive: false,
      ).firstMatch(body);
      if (balanceMatch != null) {
        balance = _parseAmount(balanceMatch.group(1));
      }

      return MpesaTransaction(
        transactionCode: transactionCode,
        amount: amount,
        type: type,
        recipient: recipient ?? 'Unknown',
        timestamp: transactionDate,
        balance: balance,
        rawMessage: body,
      );
    } catch (e) {
      print('❌ Error parsing message: $e');
      return null;
    }
  }

  /// Extract the actual transaction date from SMS body
  DateTime _extractTransactionDate(String body, SmsMessage message) {
    try {
      // Pattern: "on 1/12/25 at 12:10 PM" or "on 27/11/25 at 11:39 PM"
      final pattern = RegExp(
        r'on\s+(\d{1,2})/(\d{1,2})/(\d{2,4})\s+at\s+(\d{1,2}):(\d{2})\s*(AM|PM)?',
        caseSensitive: false,
      );

      final match = pattern.firstMatch(body);
      if (match != null) {
        int day = int.parse(match.group(1)!);
        int month = int.parse(match.group(2)!);
        int year = int.parse(match.group(3)!);
        int hour = int.parse(match.group(4)!);
        int minute = int.parse(match.group(5)!);
        String? amPm = match.group(6);

        if (year < 100) {
          year += 2000;
        }

        if (amPm != null) {
          amPm = amPm.toUpperCase();
          if (amPm == 'PM' && hour != 12) {
            hour += 12;
          } else if (amPm == 'AM' && hour == 12) {
            hour = 0;
          }
        }

        return DateTime(year, month, day, hour, minute);
      }

      if (message.date != null) {
        return DateTime.fromMillisecondsSinceEpoch(message.date!);
      }

      return DateTime.now();
    } catch (e) {
      if (message.date != null) {
        return DateTime.fromMillisecondsSinceEpoch(message.date!);
      }
      return DateTime.now();
    }
  }

  double? _parseAmount(String? amountStr) {
    if (amountStr == null) return null;
    try {
      final cleaned = amountStr.replaceAll(',', '').trim();
      return double.parse(cleaned);
    } catch (e) {
      return null;
    }
  }

  // ============ Real-time Listening ============

  void listenToIncomingSms({
    required Function(MpesaTransaction) onMpesaTransaction,
  }) {
    if (_isListening) {
      print('⚠️ Already listening for SMS');
      return;
    }

    _isListening = true;
    print(
        '👂 Starting SMS listener with telephony_fix (background ENABLED)...');

    _telephony.listenIncomingSms(
      onNewMessage: (SmsMessage message) {
        print('📬 FOREGROUND: SMS received!');
        print('📬 From: ${message.address}');

        final address = message.address?.toUpperCase() ?? '';
        if (address.contains('MPESA') || address.contains('M-PESA')) {
          print('💰 M-Pesa message detected!');
          final transaction = parseMpesaMessage(message);
          if (transaction != null && transaction.isSpending) {
            print(
                '✅ Spending: ${transaction.transactionCode} - KES ${transaction.amount}');
            onMpesaTransaction(transaction);
          }
        }
      },
      // ENABLED: Background handler with telephony_fix
      onBackgroundMessage: backgroundMessageHandler,
      listenInBackground: true,
    );

    print('✅ SMS listener started (foreground + background mode)');
  }

  void stopListening() {
    _isListening = false;
    print('🛑 SMS listener stopped');
  }

  // ============ Method Aliases (for compatibility) ============

  /// Alias for hasSmsPermission
  Future<bool> hasPermissions() => hasSmsPermission();

  /// Alias for requestSmsPermission
  Future<bool> requestPermissions() => requestSmsPermission();

  /// Check for a single new transaction (returns first one found, or null)
  /// This is for compatibility with code expecting a single transaction
  Future<MpesaTransaction?> checkForNewTransaction() async {
    final transactions = await checkForNewTransactions();
    return transactions.isNotEmpty ? transactions.first : null;
  }

  /// Debug helper to print recent SMS messages
  Future<void> debugPrintRecentSms({int count = 10}) async {
    print('🔍 DEBUG: Fetching last $count M-Pesa messages...');

    final hasPermission = await hasSmsPermission();
    if (!hasPermission) {
      print('❌ DEBUG: No SMS permission');
      return;
    }

    try {
      final messages = await _telephony.getInboxSms(
        columns: [
          SmsColumn.ADDRESS,
          SmsColumn.BODY,
          SmsColumn.DATE,
        ],
        filter: SmsFilter.where(SmsColumn.ADDRESS).like('MPESA'),
        sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.DESC)],
      );

      print('📬 DEBUG: Found ${messages.length} total M-Pesa messages');

      final toShow = messages.take(count);
      for (final msg in toShow) {
        final date = msg.date != null
            ? DateTime.fromMillisecondsSinceEpoch(msg.date!)
            : null;
        print('---');
        print('📅 Date: $date');
        print('📱 From: ${msg.address}');
        print(
            '📝 Body: ${msg.body?.substring(0, (msg.body?.length ?? 0) > 100 ? 100 : msg.body?.length ?? 0)}...');

        // Try to parse it
        final parsed = parseMpesaMessage(msg);
        if (parsed != null) {
          print(
              '✅ Parsed: ${parsed.transactionCode} - KES ${parsed.amount} to ${parsed.recipient}');
        } else {
          print('⚠️ Could not parse this message');
        }
      }
    } catch (e) {
      print('❌ DEBUG Error: $e');
    }
  }

  /// Alias for fetchRecentMpesaMessages - used by splash screen
  /// Returns raw SmsMessage objects
  Future<List<SmsMessage>> getRecentMpesaMessages({int limit = 20}) async {
    final hasPermission = await hasSmsPermission();
    if (!hasPermission) {
      print('❌ No SMS permission');
      return [];
    }

    try {
      final messages = await _telephony.getInboxSms(
        columns: [
          SmsColumn.ADDRESS,
          SmsColumn.BODY,
          SmsColumn.DATE,
          SmsColumn.ID,
        ],
        filter: SmsFilter.where(SmsColumn.ADDRESS).like('MPESA'),
        sortOrder: [OrderBy(SmsColumn.DATE, sort: Sort.DESC)],
      );

      return messages.take(limit).toList();
    } catch (e) {
      print('❌ Error fetching SMS: $e');
      return [];
    }
  }

  /// Parse M-Pesa message from body string with optional date
  /// Used by splash screen for historical import
  MpesaTransaction? parseMpesaMessageFromBody(String body,
      {DateTime? smsDate}) {
    // Skip failed/cancelled transactions
    if (body.toLowerCase().contains('failed') ||
        body.toLowerCase().contains('cancelled') ||
        body.toLowerCase().contains('could not be processed')) {
      return null;
    }

    // Must be confirmed
    if (!body.toLowerCase().contains('confirmed')) {
      return null;
    }

    // Skip payment processor transactions
    final upperBody = body.toUpperCase();
    if (upperBody.contains('PAYSTACK') ||
        upperBody.contains('FLUTTERWAVE') ||
        upperBody.contains('CELLULANT')) {
      return null;
    }

    // Skip Fuliza-only notifications
    if (body.contains('Fuliza M-Pesa outstanding') &&
        !body.contains('paid to') &&
        !body.contains('sent to')) {
      return null;
    }

    try {
      // Extract transaction code
      final codeMatch =
          RegExp(r'^([A-Z0-9]{10})\s+Confirmed', caseSensitive: false)
              .firstMatch(body);
      final String? transactionCode = codeMatch?.group(1);

      if (transactionCode == null) {
        return null;
      }

      // Determine transaction type and extract amount
      double? amount;
      TransactionType type;
      String? recipient;

      // Pattern for "paid to" (Buy Goods / Till)
      final paidToMatch = RegExp(
        r'Ksh\s?([\d,]+\.?\d*)\s+paid\s+to\s+([A-Z0-9][A-Z0-9\s\.]+?)(?:\s*\.|\s+on)',
        caseSensitive: false,
      ).firstMatch(body);

      // Pattern for "sent to" (Send Money)
      final sentToMatch = RegExp(
        r'Ksh\s?([\d,]+\.?\d*)\s+sent\s+to\s+([A-Z][A-Za-z\s]+?)(?:\s+on|\s+\d)',
        caseSensitive: false,
      ).firstMatch(body);

      // Pattern for withdrawal
      final withdrawMatch = RegExp(
        r'Withdraw\s+Ksh\s?([\d,]+\.?\d*)',
        caseSensitive: false,
      ).firstMatch(body);

      if (paidToMatch != null) {
        type = TransactionType.sent;
        amount = _parseAmount(paidToMatch.group(1));
        recipient = paidToMatch.group(2)?.trim();
      } else if (sentToMatch != null) {
        type = TransactionType.sent;
        amount = _parseAmount(sentToMatch.group(1));
        recipient = sentToMatch.group(2)?.trim();
      } else if (withdrawMatch != null) {
        type = TransactionType.sent;
        amount = _parseAmount(withdrawMatch.group(1));
        recipient = 'Agent Withdrawal';
      } else if (body.contains('received') ||
          body.contains('You have received')) {
        type = TransactionType.received;
        final receivedMatch = RegExp(
          r'received\s+Ksh\s?([\d,]+\.?\d*)',
          caseSensitive: false,
        ).firstMatch(body);
        if (receivedMatch != null) {
          amount = _parseAmount(receivedMatch.group(1));
        }
        recipient = 'Received';
      } else {
        return null;
      }

      if (amount == null || amount <= 0) {
        return null;
      }

      // Use provided date or try to extract from body
      DateTime transactionDate =
          smsDate ?? _extractTransactionDateFromBody(body) ?? DateTime.now();

      // Extract balance
      double? balance;
      final balanceMatch = RegExp(
        r'New M-PESA balance is Ksh\s?([\d,]+\.?\d*)',
        caseSensitive: false,
      ).firstMatch(body);
      if (balanceMatch != null) {
        balance = _parseAmount(balanceMatch.group(1));
      }

      return MpesaTransaction(
        transactionCode: transactionCode,
        amount: amount,
        type: type,
        recipient: recipient ?? 'Unknown',
        timestamp: transactionDate,
        balance: balance,
        rawMessage: body,
      );
    } catch (e) {
      print('❌ Error parsing message body: $e');
      return null;
    }
  }

  /// Extract transaction date from SMS body text
  DateTime? _extractTransactionDateFromBody(String body) {
    try {
      final pattern = RegExp(
        r'on\s+(\d{1,2})/(\d{1,2})/(\d{2,4})\s+at\s+(\d{1,2}):(\d{2})\s*(AM|PM)?',
        caseSensitive: false,
      );

      final match = pattern.firstMatch(body);
      if (match != null) {
        int day = int.parse(match.group(1)!);
        int month = int.parse(match.group(2)!);
        int year = int.parse(match.group(3)!);
        int hour = int.parse(match.group(4)!);
        int minute = int.parse(match.group(5)!);
        String? amPm = match.group(6);

        if (year < 100) {
          year += 2000;
        }

        if (amPm != null) {
          amPm = amPm.toUpperCase();
          if (amPm == 'PM' && hour != 12) {
            hour += 12;
          } else if (amPm == 'AM' && hour == 12) {
            hour = 0;
          }
        }

        return DateTime(year, month, day, hour, minute);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ============ Foreground Notifications ============

  Future<void> showSavingsNotification({
    required double amountSpent,
    required double amountToSave,
    required String recipient,
    required String mpesaCode,
  }) async {
    final payload = jsonEncode({
      'type': 'savings',
      'amount_spent': amountSpent,
      'amount_to_save': amountToSave,
      'recipient': recipient,
      'mpesa_code': mpesaCode,
    });

    final androidDetails = AndroidNotificationDetails(
      'haba_savings_channel',
      'Savings Notifications',
      channelDescription: 'Notifications for M-Pesa roundup savings',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: const Color(0xFF00A651),
      styleInformation: BigTextStyleInformation(
        'You spent KES ${amountSpent.toStringAsFixed(0)} at $recipient. Tap to save the change!',
        contentTitle:
            '💰 Round up & save KES ${amountToSave.toStringAsFixed(0)}?',
        summaryText: 'Haba Haba Savings',
      ),
    );

    final notificationDetails = NotificationDetails(android: androidDetails);

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      '💰 Round up & save KES ${amountToSave.toStringAsFixed(0)}?',
      'You spent KES ${amountSpent.toStringAsFixed(0)} at $recipient. Tap to save!',
      notificationDetails,
      payload: payload,
    );
  }
}

// ============ Data Models ============

enum TransactionType { sent, received }

class MpesaTransaction {
  final String transactionCode;
  final double amount;
  final TransactionType type;
  final String recipient;
  final DateTime timestamp;
  final double? balance;
  final String rawMessage;

  MpesaTransaction({
    required this.transactionCode,
    required this.amount,
    required this.type,
    required this.recipient,
    required this.timestamp,
    this.balance,
    required this.rawMessage,
  });

  bool get isSpending => type == TransactionType.sent;

  String get formattedTime {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';

    return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
  }

  @override
  String toString() {
    return 'MpesaTransaction{code: $transactionCode, amount: $amount, type: $type, recipient: $recipient}';
  }
}
