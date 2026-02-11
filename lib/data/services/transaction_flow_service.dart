import 'package:flutter/material.dart';
import 'sms_service.dart';
import 'supabase_service.dart';
import 'paystack_service.dart';
import '../models/transaction_model.dart';

/// Unified transaction flow service
/// Handles both single notification taps AND batch "Save All" flows
class TransactionFlowService {
  final SmsService _smsService = SmsService();
  final SupabaseService _supabaseService = SupabaseService();
  final PaystackService _paystackService = PaystackService();

  // ============================================================
  // SINGLE TRANSACTION FLOW (from notification tap)
  // ============================================================

  /// Process a single transaction from notification payload
  /// Called when user taps a specific notification
  Future<TransactionFlowResult> processFromNotificationPayload({
    required BuildContext context,
    required Map<String, dynamic> payload,
    required String userEmail,
    required String userPhoneNumber,
  }) async {
    try {
      print('\n════════════════════════════════════════');
      print('📱 Processing notification payload...');
      print('════════════════════════════════════════');
      print('📦 Payload received: $payload');

      // Extract data from payload
      final mpesaCode = payload['mpesa_code'] as String?;
      final amountSpent = (payload['amount_spent'] as num?)?.toDouble();
      final amountToSave = (payload['amount_to_save'] as num?)?.toDouble();
      final recipient = payload['recipient'] as String? ?? 'Unknown';

      print('📋 Extracted values:');
      print('   mpesa_code: $mpesaCode');
      print('   amount_spent: $amountSpent');
      print('   amount_to_save: $amountToSave');
      print('   recipient: $recipient');

      if (mpesaCode == null || amountSpent == null || amountToSave == null) {
        print('❌ Invalid payload - missing required fields');
        return TransactionFlowResult(
          success: false,
          message: 'Invalid notification data',
          saved: 0,
        );
      }

      print('💰 Amount spent: KES $amountSpent');
      print('💵 Amount to save: KES $amountToSave');
      print('🏪 Recipient: $recipient');
      print('🔖 M-Pesa code: $mpesaCode');

      if (amountToSave <= 0) {
        print('⏭️ No savings needed - amount is zero or negative');
        await _smsService.removePendingTransaction(mpesaCode);
        return TransactionFlowResult(
          success: true,
          message: 'No savings needed - amount already rounded!',
          saved: 0,
        );
      }

      // Calculate rounded amount
      final roundedTo = amountSpent + amountToSave;
      print('🎯 Rounded to: KES $roundedTo');

      // Create pending transaction in Supabase
      print('💾 Creating pending transaction in Supabase...');

      final pendingTransaction = TransactionModel(
        id: '',
        phoneNumber: userPhoneNumber,
        amountSpent: amountSpent,
        amountSaved: amountToSave,
        roundedTo: roundedTo,
        aiReason: 'Roundup from $recipient',
        status: 'pending',
        mpesaTransactionId: mpesaCode,
        createdAt: DateTime.now(),
      );

      final savedTransaction =
          await _supabaseService.createTransaction(pendingTransaction);

      if (savedTransaction == null) {
        print('❌ Failed to create transaction in Supabase');
        throw Exception('Failed to save transaction to database');
      }

      print('✅ Transaction created with ID: ${savedTransaction.id}');

      // Charge via Paystack
      print('💳 Initiating Paystack payment for KES $amountToSave...');

      final paymentResult = await _paystackService.chargeSavings(
        context: context,
        amount: amountToSave,
        email: userEmail,
        phoneNumber: userPhoneNumber,
        metadata: {
          'type': 'single_savings',
          'original_amount': amountSpent,
          'rounded_to': roundedTo,
          'ai_reason': 'Single roundup from notification',
          'mpesa_code': mpesaCode,
          'transaction_id': savedTransaction.id,
          'recipient': recipient,
        },
      );

      print(
          '📡 Payment result: success=${paymentResult.success}, message=${paymentResult.message}');

      // Check if payment is pending verification (browser opened)
      final messageUpper = paymentResult.message.toUpperCase();
      final isPendingPayment = messageUpper.contains('PENDING') ||
          messageUpper.contains('VERIFICATION');

      if (isPendingPayment) {
        print('⏳ Payment pending verification - browser opened');
        print('🔔 Removing from pending list...');
        await _smsService.removePendingTransaction(mpesaCode);

        return TransactionFlowResult(
          success: true,
          message:
              'Complete payment in browser to save KES ${amountToSave.toStringAsFixed(0)}',
          saved: amountToSave,
          isPending: true,
        );
      }

      if (!paymentResult.success) {
        // Check if user cancelled
        final isCancelled =
            paymentResult.message.toLowerCase().contains('cancel');
        print(
            '❌ Payment ${isCancelled ? "cancelled" : "failed"}: ${paymentResult.message}');

        await _supabaseService.updateTransactionStatus(
          savedTransaction.id,
          isCancelled ? 'cancelled' : 'failed',
        );

        return TransactionFlowResult(
          success: false,
          message: isCancelled
              ? 'Payment cancelled'
              : 'Payment failed: ${paymentResult.message}',
          saved: 0,
        );
      }

      print('✅ Payment successful!');

      // Update to completed
      await _supabaseService.updateTransactionStatus(
        savedTransaction.id,
        'completed',
      );

      // Remove from pending list (this also cancels notification)
      print('🧹 Removing from pending list...');
      await _smsService.removePendingTransaction(mpesaCode);

      print('🎉 Single transaction flow complete!');
      print('════════════════════════════════════════\n');

      return TransactionFlowResult(
        success: true,
        message:
            'Saved KES ${amountToSave.toStringAsFixed(0)} from $recipient!',
        saved: amountToSave,
        transactionId: savedTransaction.id,
      );
    } catch (e, stackTrace) {
      print('❌ Notification flow error: $e');
      print('📚 Stack trace: $stackTrace');
      return TransactionFlowResult(
        success: false,
        message: 'Error: ${e.toString()}',
        saved: 0,
      );
    }
  }

  // ============================================================
  // BATCH TRANSACTION FLOW (from aggregated sheet)
  // ============================================================

  /// Process multiple transactions with a single Paystack payment
  /// Called when user taps "Save All" on aggregated sheet
  Future<TransactionFlowResult> processBatchSavings({
    required BuildContext context,
    required List<Map<String, dynamic>> transactions,
    required double totalAmount,
    required String userEmail,
    required String userPhoneNumber,
  }) async {
    try {
      print('\n════════════════════════════════════════');
      print('📦 Processing batch savings...');
      print('════════════════════════════════════════');
      print('📊 Total transactions: ${transactions.length}');
      print('💰 Total to save: KES $totalAmount');

      if (transactions.isEmpty || totalAmount <= 0) {
        print('⏭️ Nothing to process');
        return TransactionFlowResult(
          success: true,
          message: 'No savings to process',
          saved: 0,
        );
      }

      // Collect all mpesa codes for metadata
      final mpesaCodes = transactions
          .map((tx) => tx['mpesa_code'] as String?)
          .where((code) => code != null)
          .cast<String>()
          .toList();

      print('🔖 M-Pesa codes: $mpesaCodes');

      // Create a summary of transactions for metadata
      final transactionSummary = transactions
          .map((tx) => {
                'mpesa_code': tx['mpesa_code'],
                'amount_spent': tx['amount_spent'],
                'amount_to_save': tx['amount_to_save'],
                'recipient': tx['recipient'],
              })
          .toList();

      // Step 1: Initiate single Paystack payment for total amount
      print('💳 Initiating Paystack payment for total KES $totalAmount...');

      final paymentResult = await _paystackService.chargeSavings(
        context: context,
        amount: totalAmount,
        email: userEmail,
        phoneNumber: userPhoneNumber,
        metadata: {
          'type': 'batch_savings',
          'transaction_count': transactions.length,
          'mpesa_codes': mpesaCodes.join(','),
          'transactions': transactionSummary,
        },
      );

      print(
          '📡 Payment result: success=${paymentResult.success}, message=${paymentResult.message}');

      // Handle PENDING state (user redirected to browser for payment)
      final messageUpper = paymentResult.message.toUpperCase();
      final isPendingPayment = messageUpper.contains('PENDING') ||
          messageUpper.contains('VERIFICATION');

      if (isPendingPayment) {
        print('⏳ Payment pending verification - browser opened');

        // DON'T save to database yet - will be saved when payment verifies
        // The transaction details are in the metadata that was passed to Paystack
        // and will be retrieved during verification

        // Clear pending transactions from SMS queue (they're now in payment metadata)
        print('🧹 Clearing pending transactions (payment initiated)...');
        await _smsService.debugPrintPendingState();
        await _smsService.clearPendingTransactions();
        await _smsService.debugPrintPendingState();

        // Cancel notifications for these transactions
        for (final code in mpesaCodes) {
          await _smsService.cancelNotificationForTransaction(code);
        }
        print('🔕 Cancelled ${mpesaCodes.length} notifications');

        return TransactionFlowResult(
          success: true,
          message:
              'Complete payment in browser to save KES ${totalAmount.toStringAsFixed(0)}',
          saved: totalAmount,
          isPending: true,
        );
      }

      if (!paymentResult.success) {
        // Check if user cancelled
        final isCancelled =
            paymentResult.message.toLowerCase().contains('cancel');
        print(
            '❌ Batch payment ${isCancelled ? "cancelled" : "failed"}: ${paymentResult.message}');
        return TransactionFlowResult(
          success: false,
          message: isCancelled
              ? 'Payment cancelled'
              : 'Payment failed: ${paymentResult.message}',
          saved: 0,
        );
      }

      print('✅ Batch payment successful!');

      // Step 2: Save each transaction to Supabase
      print('💾 Saving ${transactions.length} transactions to database...');

      int savedCount = 0;
      final List<String> savedIds = [];

      for (final tx in transactions) {
        try {
          final amountSpent = (tx['amount_spent'] as num?)?.toDouble() ?? 0;
          final amountToSave = (tx['amount_to_save'] as num?)?.toDouble() ?? 0;
          final roundedTo = (tx['rounded_to'] as num?)?.toDouble() ??
              (amountSpent + amountToSave);
          final mpesaCode = tx['mpesa_code'] as String? ??
              'batch_${DateTime.now().millisecondsSinceEpoch}';
          final recipient = tx['recipient'] as String? ?? 'Unknown';

          final transaction = TransactionModel(
            id: '',
            phoneNumber: userPhoneNumber,
            amountSpent: amountSpent,
            amountSaved: amountToSave,
            roundedTo: roundedTo,
            aiReason: 'Batch roundup from $recipient',
            status: 'completed',
            mpesaTransactionId: mpesaCode,
            createdAt: DateTime.now(),
          );

          final saved = await _supabaseService.createTransaction(transaction);

          if (saved != null) {
            savedCount++;
            savedIds.add(saved.id);
            print('  ✅ Saved: $mpesaCode - KES $amountToSave');
          } else {
            print('  ⚠️ Failed to save: $mpesaCode');
          }
        } catch (e) {
          print('  ❌ Error saving transaction: $e');
        }
      }

      // Step 3: Clear all pending transactions and cancel notifications
      print('🧹 Clearing pending transactions...');
      await _smsService.debugPrintPendingState();
      await _smsService.clearPendingTransactions();
      await _smsService.debugPrintPendingState();

      // Verify clearing worked
      final remainingAfterClear = await _smsService.getAllPendingTransactions();
      print(
          '📋 Remaining after clear: ${remainingAfterClear.length} transactions');

      print(
          '🎉 Batch flow complete! Saved $savedCount/${transactions.length} transactions');
      print('════════════════════════════════════════\n');

      return TransactionFlowResult(
        success: true,
        message:
            'Saved KES ${totalAmount.toStringAsFixed(0)} from ${transactions.length} purchases!',
        saved: totalAmount,
        transactionId: savedIds.isNotEmpty ? savedIds.first : null,
        batchCount: savedCount,
      );
    } catch (e, stackTrace) {
      print('❌ Batch flow error: $e');
      print('📚 Stack trace: $stackTrace');
      return TransactionFlowResult(
        success: false,
        message: 'Error: ${e.toString()}',
        saved: 0,
      );
    }
  }

  // ============================================================
  // ORIGINAL SINGLE TRANSACTION FLOW (for foreground detection)
  // ============================================================

  /// Process a detected M-Pesa transaction (from foreground SMS listener)
  /// This is the main entry point when app detects SMS in foreground
  Future<TransactionFlowResult> processMpesaTransaction({
    required BuildContext context,
    required MpesaTransaction mpesaTransaction,
    required String userEmail,
    required String userPhoneNumber,
  }) async {
    return processTransaction(
      context: context,
      amountSpent: mpesaTransaction.amount,
      recipient: mpesaTransaction.recipient ?? 'Unknown',
      mpesaCode: mpesaTransaction.transactionCode,
      userEmail: userEmail,
      userPhoneNumber: userPhoneNumber,
    );
  }

  /// Process a single transaction (original flow for foreground SMS)
  /// This is the flow that runs when app detects SMS in foreground
  Future<TransactionFlowResult> processTransaction({
    required BuildContext context,
    required double amountSpent,
    required String recipient,
    required String mpesaCode,
    required String userEmail,
    required String userPhoneNumber,
  }) async {
    try {
      print('\n════════════════════════════════════════');
      print('📄 Starting transaction flow (foreground)...');
      print('════════════════════════════════════════');
      print('💰 Amount spent: KES $amountSpent');
      print('🏪 Recipient: $recipient');
      print('🔖 M-Pesa code: $mpesaCode');

      // Step 1: Get AI roundup recommendation
      print('🤖 Step 1: Getting AI roundup recommendation...');

      final aiResult = await _getAiRoundup(amountSpent, recipient);
      final roundedTo = aiResult['rounded_to'] as double;
      final amountToSave = aiResult['amount_to_save'] as double;
      final aiReason = aiResult['reason'] as String;

      print('🎯 Rounded to: KES $roundedTo');
      print('💵 Amount to save: KES $amountToSave');
      print('💡 AI reason: $aiReason');

      if (amountToSave <= 0) {
        print('⏭️ No savings needed');
        return TransactionFlowResult(
          success: true,
          message: 'No savings needed - amount already rounded!',
          saved: 0,
        );
      }

      // Step 2: Create pending transaction
      print('💾 Step 2: Creating pending transaction...');

      final pendingTransaction = TransactionModel(
        id: '',
        phoneNumber: userPhoneNumber,
        amountSpent: amountSpent,
        amountSaved: amountToSave,
        roundedTo: roundedTo,
        aiReason: aiReason,
        status: 'pending',
        mpesaTransactionId: mpesaCode,
        createdAt: DateTime.now(),
      );

      final savedTransaction =
          await _supabaseService.createTransaction(pendingTransaction);

      if (savedTransaction == null) {
        throw Exception('Failed to save transaction to database');
      }

      print('✅ Transaction saved with ID: ${savedTransaction.id}');

      // Step 3: Charge via Paystack
      print('💳 Step 3: Initiating Paystack payment...');

      final paymentResult = await _paystackService.chargeSavings(
        context: context,
        amount: amountToSave,
        email: userEmail,
        phoneNumber: userPhoneNumber,
        metadata: {
          'type': 'single_savings',
          'original_amount': amountSpent,
          'rounded_to': roundedTo,
          'ai_reason': aiReason,
          'mpesa_code': mpesaCode,
          'transaction_id': savedTransaction.id,
        },
      );

      print(
          '📡 Payment result: success=${paymentResult.success}, message=${paymentResult.message}');

      // Check if payment is pending
      final messageUpper = paymentResult.message.toUpperCase();
      final isPendingPayment = messageUpper.contains('PENDING') ||
          messageUpper.contains('VERIFICATION');

      if (isPendingPayment) {
        print('⏳ Payment pending verification');
        return TransactionFlowResult(
          success: true,
          message:
              'Complete payment in browser to save KES ${amountToSave.toStringAsFixed(0)}',
          saved: amountToSave,
          isPending: true,
        );
      }

      if (!paymentResult.success) {
        final isCancelled =
            paymentResult.message.toLowerCase().contains('cancel');
        print('❌ Payment ${isCancelled ? "cancelled" : "failed"}');
        await _supabaseService.updateTransactionStatus(
          savedTransaction.id,
          isCancelled ? 'cancelled' : 'failed',
        );
        return TransactionFlowResult(
          success: false,
          message: isCancelled
              ? 'Payment cancelled'
              : 'Payment failed: ${paymentResult.message}',
          saved: 0,
        );
      }

      // Step 4: Update to completed
      print('✅ Step 4: Payment successful! Updating status...');
      await _supabaseService.updateTransactionStatus(
        savedTransaction.id,
        'completed',
      );

      print('🎉 Foreground transaction flow complete!');
      print('════════════════════════════════════════\n');

      return TransactionFlowResult(
        success: true,
        message:
            'Saved KES ${amountToSave.toStringAsFixed(0)} from $recipient!',
        saved: amountToSave,
        transactionId: savedTransaction.id,
      );
    } catch (e, stackTrace) {
      print('❌ Transaction flow error: $e');
      print('📚 Stack trace: $stackTrace');
      return TransactionFlowResult(
        success: false,
        message: 'Error: ${e.toString()}',
        saved: 0,
      );
    }
  }

  /// Get AI roundup recommendation (with fallback)
  Future<Map<String, dynamic>> _getAiRoundup(
      double amount, String recipient) async {
    try {
      // Try to get AI recommendation (implement your AI service call here)
      // For now, use simple rounding logic as fallback
      return _calculateSimpleRoundup(amount, recipient);
    } catch (e) {
      print('⚠️ AI roundup failed, using fallback: $e');
      return _calculateSimpleRoundup(amount, recipient);
    }
  }

  /// Simple roundup calculation (fallback)
  Map<String, dynamic> _calculateSimpleRoundup(
      double amount, String recipient) {
    double roundedTo;

    if (amount <= 10) {
      roundedTo = 10;
    } else if (amount <= 50) {
      roundedTo = ((amount / 10).ceil() * 10).toDouble();
    } else if (amount <= 100) {
      roundedTo = ((amount / 10).ceil() * 10).toDouble();
    } else if (amount <= 500) {
      roundedTo = ((amount / 50).ceil() * 50).toDouble();
    } else if (amount <= 1000) {
      roundedTo = ((amount / 100).ceil() * 100).toDouble();
    } else {
      roundedTo = ((amount / 100).ceil() * 100).toDouble();
    }

    // Ensure we always save at least 1 KES
    if (roundedTo <= amount) {
      if (amount <= 10) {
        roundedTo = amount + 10 - (amount % 10);
        if (roundedTo == amount) roundedTo = amount + 10;
      } else {
        roundedTo = amount + 10;
      }
    }

    final amountToSave = roundedTo - amount;

    return {
      'rounded_to': roundedTo,
      'amount_to_save': amountToSave,
      'reason':
          'Rounded ${amount.toStringAsFixed(0)} to ${roundedTo.toStringAsFixed(0)}',
    };
  }
}

/// Transaction flow result
class TransactionFlowResult {
  final bool success;
  final String message;
  final double saved;
  final String? transactionId;
  final int? batchCount;
  final bool isPending;

  TransactionFlowResult({
    required this.success,
    required this.message,
    required this.saved,
    this.transactionId,
    this.batchCount,
    this.isPending = false,
  });
}
