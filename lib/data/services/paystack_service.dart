import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

/// Paystack payment service
/// Uses backend for initialization and URL launcher for checkout
/// Auto-verifies payment when user returns to app
/// CRITICAL: Persists pending payment to disk to survive app kill
class PaystackService {
  final ApiService _apiService = ApiService();

  // SharedPreferences keys
  static const String _pendingRefKey = 'pending_payment_reference';
  static const String _pendingDataKey = 'pending_payment_data';
  static const String _pendingTimeKey = 'pending_payment_opened_at';

  // Minimum time (in seconds) before we try to verify
  // This prevents verifying before user has time to pay
  static const int _minSecondsBeforeVerify = 15;

  /// Initialize Paystack
  void initialize() {
    print('✅ Paystack ready');
  }

  /// Check if there's a pending payment (from disk)
  static Future<bool> hasPendingPayment() async {
    final prefs = await SharedPreferences.getInstance();
    final ref = prefs.getString(_pendingRefKey);
    return ref != null && ref.isNotEmpty;
  }

  /// Check if enough time has passed to verify
  /// Returns false if we JUST opened the browser (user hasn't had time to pay)
  static Future<bool> canVerifyPendingPayment() async {
    final prefs = await SharedPreferences.getInstance();
    final ref = prefs.getString(_pendingRefKey);
    if (ref == null || ref.isEmpty) return false;

    final openedAtMillis = prefs.getInt(_pendingTimeKey) ?? 0;
    final openedAt = DateTime.fromMillisecondsSinceEpoch(openedAtMillis);
    final elapsed = DateTime.now().difference(openedAt).inSeconds;

    print(
        '⏱️ Payment opened ${elapsed}s ago (need ${_minSecondsBeforeVerify}s)');

    return elapsed >= _minSecondsBeforeVerify;
  }

  /// Get pending reference from disk
  static Future<String?> getPendingReference() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pendingRefKey);
  }

  /// Get pending transaction data from disk
  static Future<Map<String, dynamic>?> getPendingTransactionData() async {
    final prefs = await SharedPreferences.getInstance();
    final dataJson = prefs.getString(_pendingDataKey);
    if (dataJson == null) return null;
    try {
      return jsonDecode(dataJson) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  /// Save pending payment to disk (survives app kill)
  static Future<void> _savePendingPayment(
      String reference, Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingRefKey, reference);
    await prefs.setString(_pendingDataKey, jsonEncode(data));
    await prefs.setInt(_pendingTimeKey, DateTime.now().millisecondsSinceEpoch);
    print('💾 Saved pending payment to disk: $reference');
  }

  /// Clear pending payment from disk
  static Future<void> clearPendingPayment() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingRefKey);
    await prefs.remove(_pendingDataKey);
    await prefs.remove(_pendingTimeKey);
    print('🗑️ Cleared pending payment from disk');
  }

  /// Verify pending payment (called on app startup/resume)
  Future<PaymentResult> verifyPendingPayment() async {
    final reference = await getPendingReference();

    if (reference == null || reference.isEmpty) {
      return PaymentResult(
        success: false,
        reference: null,
        message: 'No pending payment',
      );
    }

    // Check if enough time has passed
    final canVerify = await canVerifyPendingPayment();
    if (!canVerify) {
      print('⏳ Too soon to verify - user may still be paying');
      return PaymentResult(
        success: false,
        reference: reference,
        message: 'TOO_SOON',
      );
    }

    final transactionData = await getPendingTransactionData();
    print('🔄 Auto-verifying payment: $reference');

    try {
      final verifyResponse = await _apiService.verifyPayment(reference);
      print('📡 Verify response: $verifyResponse');

      final status = verifyResponse['data']?['status'];

      if (status == 'success') {
        print('✅ Payment verified successfully!');
        final data = Map<String, dynamic>.from(transactionData ?? {});
        data['reference'] = reference;
        await clearPendingPayment();
        return PaymentResult(
          success: true,
          reference: reference,
          message: 'Payment successful!',
          transactionData: data,
        );
      } else if (status == 'abandoned' || status == 'failed') {
        print('❌ Payment failed or abandoned: $status');
        await clearPendingPayment();
        return PaymentResult(
          success: false,
          reference: reference,
          message: 'Payment was not completed',
        );
      } else {
        // Still pending - DON'T clear, check again later
        print('⏳ Payment still pending: $status');
        return PaymentResult(
          success: false,
          reference: reference,
          message: 'STILL_PENDING',
        );
      }
    } catch (e) {
      print('❌ Verification error: $e');
      // Don't clear on error - might be network issue
      return PaymentResult(
        success: false,
        reference: reference,
        message: 'Error verifying payment: $e',
      );
    }
  }

  /// Charge user for savings amount
  /// Opens Paystack checkout in browser, auto-verifies on return
  Future<PaymentResult> chargeSavings({
    required BuildContext context,
    required double amount,
    required String email,
    required String phoneNumber,
    required Map<String, dynamic> metadata,
  }) async {
    try {
      print('💳 Initializing payment for KES $amount...');
      print('📱 Phone: $phoneNumber, Email: $email');

      // Step 1: Initialize payment on backend
      final initResponse = await _apiService.initializePayment(
        amount: amount,
        email: email,
        phoneNumber: phoneNumber,
        metadata: metadata,
      );

      print('📡 Backend response: $initResponse');

      if (initResponse['status'] != true) {
        throw Exception(
            initResponse['message'] ?? 'Payment initialization failed');
      }

      final authorizationUrl = initResponse['data']['authorization_url'];
      final reference = initResponse['data']['reference'];

      print('✅ Payment initialized: $reference');
      print('🔗 Authorization URL: $authorizationUrl');

      // Step 2: Show payment dialog
      final shouldProceed = await _showPaymentConfirmDialog(
        context: context,
        amount: amount,
        phoneNumber: phoneNumber,
      );

      if (!shouldProceed) {
        return PaymentResult(
          success: false,
          reference: reference,
          message: 'Payment cancelled by user',
          isCancelled: true,
        );
      }

      // Step 3: Store pending payment to DISK (survives app kill)
      await _savePendingPayment(reference, {
        'amount': amount,
        'email': email,
        'phoneNumber': phoneNumber,
        ...metadata,
      });

      // Step 4: Open Paystack checkout page
      final uri = Uri.parse(authorizationUrl);

      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );

        // Return pending - will be verified on app startup/resume
        return PaymentResult(
          success: false,
          reference: reference,
          message: 'PENDING_VERIFICATION',
          isPending: true,
        );
      } else {
        await clearPendingPayment();
        throw Exception('Could not open payment page');
      }
    } catch (e) {
      print('❌ Payment error: $e');
      await clearPendingPayment();
      return PaymentResult(
        success: false,
        reference: null,
        message: e.toString(),
      );
    }
  }

  /// Show confirmation dialog before payment
  Future<bool> _showPaymentConfirmDialog({
    required BuildContext context,
    required double amount,
    required String phoneNumber,
  }) async {
    // Format phone for display
    final displayPhone =
        phoneNumber.startsWith('254') ? '+$phoneNumber' : phoneNumber;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.savings, color: Color(0xFF00A651)),
            ),
            const SizedBox(width: 12),
            const Text('Save Money'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Round up and save',
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: const Color(0xFF00A651).withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Text(
                    'KES ${amount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00A651),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.phone_android,
                          size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        displayPhone,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 20, color: Colors.blue[700]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'You\'ll receive an M-Pesa prompt on your phone. Enter your PIN to complete.',
                      style: TextStyle(color: Colors.blue[700], fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.payment, size: 18),
            label: const Text('Pay via M-Pesa'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00A651),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  /// Withdraw money to M-Pesa
  Future<WithdrawalResult> withdrawToMpesa({
    required String phoneNumber,
    required double amount,
    String? userId,
  }) async {
    try {
      print('💸 Initiating withdrawal: KES $amount to $phoneNumber');

      final response = await _apiService.withdrawToMpesa(
        phoneNumber: phoneNumber,
        amount: amount,
        userId: userId,
        reason: 'Haba Haba Savings Withdrawal',
      );

      if (response['success'] == true) {
        print('✅ Withdrawal successful!');
        return WithdrawalResult(
          success: true,
          reference: response['reference'],
          message: 'Money sent to M-Pesa successfully!',
        );
      } else {
        throw Exception(response['error'] ?? 'Withdrawal failed');
      }
    } catch (e) {
      print('❌ Withdrawal error: $e');
      return WithdrawalResult(
        success: false,
        reference: null,
        message: e.toString(),
      );
    }
  }
}

/// Payment result model
class PaymentResult {
  final bool success;
  final String? reference;
  final String message;
  final bool isPending;
  final bool isCancelled;
  final Map<String, dynamic>? transactionData;

  PaymentResult({
    required this.success,
    this.reference,
    required this.message,
    this.isPending = false,
    this.isCancelled = false,
    this.transactionData,
  });
}

/// Withdrawal result model
class WithdrawalResult {
  final bool success;
  final String? reference;
  final String message;

  WithdrawalResult({
    required this.success,
    this.reference,
    required this.message,
  });
}
