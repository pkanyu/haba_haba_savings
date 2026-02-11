// FIXED VERSION - Dec 2, 2025
// - Added WidgetsBindingObserver for app lifecycle (real-time refresh)
// - Uses TransactionFlowService which requires Paystack before saving
// - No historical SMS imports
// - Added periodic SMS checking for faster detection
// - Added background SMS notification support
import 'dart:async';
import 'dart:convert';
import 'dart:io'; // For SocketException
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:provider/provider.dart';

import '../components/pending_savings_sheet.dart';

import '../../core/app_export.dart';
import '../../widgets/custom_bottom_bar.dart';
import './widgets/greeting_header_widget.dart';
import './widgets/quick_actions_sheet_widget.dart';
import './widgets/savings_goal_widget.dart';
import './widgets/stats_cards_widget.dart';
import '../../data/services/sms_service.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/transaction_flow_service.dart';
import '../../data/services/paystack_service.dart';
import '../../data/services/notification_service.dart';
import '../../data/services/supabase_service.dart';
import '../components/sms_permission_dialog.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/user_provider.dart';
import '../../data/models/transaction_model.dart';

/// Main Dashboard screen - Primary hub for savings progress and transactions
class MainDashboard extends StatefulWidget {
  const MainDashboard({super.key});

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  // Services
  final SmsService _smsService = SmsService();
  final TransactionFlowService _transactionFlowService =
      TransactionFlowService();
  final NotificationService _notificationService = NotificationService();

  // Periodic SMS check timer
  Timer? _smsCheckTimer;
  bool _isCheckingSms = false;

  // State
  bool _smsPermissionGranted = false;
  bool _isProcessingTransaction = false;
  bool _isRefreshing = false;
  int _currentBottomNavIndex = 0;
  bool _pendingSheetShown = false; // Prevent showing sheet multiple times
  bool _openedViaNotification =
      false; // Prevents aggregate sheet when opening via notification

  // User data
  String _userName = '';
  String _userPhone = '';
  String _userEmail = '';
  double _goalTarget = 5000.0;

  // Animation
  late AnimationController _celebrationController;
  late Animation<double> _celebrationAnimation;

  @override
  void initState() {
    super.initState();

    // Register lifecycle observer for app resume
    WidgetsBinding.instance.addObserver(this);

    _celebrationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _celebrationAnimation = CurvedAnimation(
      parent: _celebrationController,
      curve: Curves.elasticOut,
    );

    _initializeUserData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _celebrationController.dispose();
    _smsService.stopListening();
    _smsCheckTimer?.cancel();
    super.dispose();
  }

  /// Called when app lifecycle changes (resume, pause, etc.)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      print('📱 App resumed');
      _onAppResume();
    }
  }

  /// Handle app resume - check for pending payments and new SMS
  Future<void> _onAppResume() async {
    // First, check if there's a pending Paystack payment to verify
    final hasPending = await PaystackService.hasPendingPayment();
    if (hasPending) {
      print('💳 Found pending payment on disk - verifying...');
      await _verifyPendingPayment();
    }

    // Then check for new SMS transactions
    await _checkForNewSmsOnResume();
  }

  /// Auto-verify pending Paystack payment
  Future<void> _verifyPendingPayment() async {
    final paystackService = PaystackService();

    final canVerify = await PaystackService.canVerifyPendingPayment();
    if (!canVerify) {
      print('⏳ Skipping verification - too soon');
      return;
    }

    // Show loading indicator
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Color(0xFF00A651)),
                  SizedBox(height: 16),
                  Text('Verifying payment...'),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final result = await paystackService.verifyPendingPayment();

    // Close loading
    if (mounted) Navigator.of(context, rootNavigator: true).pop();

    if (result.success && result.transactionData != null) {
      print('✅ Payment verified! Saving transaction(s)...');

      try {
        final data = result.transactionData!;
        final transactionProvider = context.read<TransactionProvider>();

        // Check if this is a batch payment
        final isBatch = data['type'] == 'batch_savings';

        if (isBatch && data['transactions'] != null) {
          // BATCH PAYMENT - save each individual transaction
          final transactions = data['transactions'] as List;
          print('📦 Batch payment with ${transactions.length} transactions');

          int savedCount = 0;
          for (final tx in transactions) {
            try {
              final amountSpent = (tx['amount_spent'] as num?)?.toDouble() ?? 0;
              final amountToSave =
                  (tx['amount_to_save'] as num?)?.toDouble() ?? 0;
              final roundedTo = amountSpent + amountToSave;
              final mpesaCode = tx['mpesa_code'] as String? ?? '';
              final recipient = tx['recipient'] as String? ?? 'Unknown';

              final transaction = TransactionModel(
                id: '',
                userId: AuthService.instance.userId,
                phoneNumber: data['phoneNumber'] ?? _userPhone,
                amountSpent: amountSpent,
                amountSaved: amountToSave,
                roundedTo: roundedTo,
                aiReason:
                    'Batch roundup from $recipient | Ref: ${result.reference}',
                status: 'completed',
                mpesaTransactionId: mpesaCode,
                createdAt: DateTime.now(),
              );

              // Try to update existing transaction first (created as pending)
              if (mpesaCode.isNotEmpty) {
                final existingUpdated =
                    await _updateExistingTransaction(mpesaCode);
                if (!existingUpdated) {
                  // Only create new if no existing transaction found
                  await transactionProvider.addTransaction(transaction);
                }
              } else {
                await transactionProvider.addTransaction(transaction);
              }
              savedCount++;
              print('  ✅ Saved: $mpesaCode - KES $amountToSave');
            } catch (e) {
              print('  ⚠️ Error saving transaction: $e');
            }
          }
          print(
              '💾 Saved $savedCount/${transactions.length} transactions to database');

          // Show success message
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                    '🎉 Saved KES ${data['amount']?.toStringAsFixed(0) ?? ''} from ${transactions.length} purchases!'),
                backgroundColor: const Color(0xFF00A651),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        } else {
          // SINGLE PAYMENT - save one transaction
          final transaction = TransactionModel(
            id: '',
            userId: AuthService.instance.userId,
            phoneNumber: data['phoneNumber'] ?? _userPhone,
            amountSpent: (data['original_amount'] as num?)?.toDouble() ?? 0,
            amountSaved: (data['amount'] as num?)?.toDouble() ?? 0,
            roundedTo: (data['rounded_to'] as num?)?.toDouble() ?? 0,
            aiReason:
                '${data['ai_reason'] ?? 'Roundup'} | Ref: ${result.reference}',
            status: 'completed',
            mpesaTransactionId: data['mpesa_code'] ?? result.reference ?? '',
            createdAt: DateTime.now(),
          );

          // Try to update existing transaction first (created as pending)
          final mpesaCode = data['mpesa_code'] ?? '';
          if (mpesaCode.isNotEmpty) {
            // Update existing pending transaction to completed
            final existingUpdated = await _updateExistingTransaction(mpesaCode);
            if (!existingUpdated) {
              // Only create new if no existing transaction found
              await transactionProvider.addTransaction(transaction);
            }
          } else {
            await transactionProvider.addTransaction(transaction);
          }
          print('💾 Transaction saved to database');

          // Show success message
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                    '🎉 Saved KES ${data['amount']?.toStringAsFixed(0) ?? ''}!'),
                backgroundColor: const Color(0xFF00A651),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      } catch (e) {
        print('⚠️ Error saving transaction: $e');
      }

      // Refresh data to show new transaction
      await _refreshData();
      _triggerCelebration();
    } else if (result.message == 'TOO_SOON' ||
        result.message == 'STILL_PENDING') {
      print('⏳ Payment still in progress, will check again later');
    } else if (result.message == 'Payment was not completed') {
      // User cancelled payment
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment cancelled'),
            backgroundColor: Color(0xFFF59E0B), // Amber/warning color
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else if (result.message != 'No pending payment') {
      // Payment actually failed
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${result.message}'),
            backgroundColor: const Color(0xFFEF4444),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Update existing pending transaction to completed
  Future<bool> _updateExistingTransaction(String mpesaCode) async {
    try {
      final supabaseService = SupabaseService();
      final existing =
          await supabaseService.getTransactionByMpesaCode(mpesaCode);
      if (existing != null) {
        await supabaseService.updateTransactionStatus(existing.id, 'completed');
        print('✅ Updated existing transaction ${existing.id} to completed');
        return true;
      }
      return false;
    } catch (e) {
      print('⚠️ Error updating existing transaction: $e');
      return false;
    }
  }

  /// Check for new M-Pesa SMS when app comes back to foreground
  /// This handles the case where SMS arrives while app is backgrounded
  Future<void> _checkForNewSmsOnResume() async {
    if (!_smsPermissionGranted) {
      await _refreshData();
      return;
    }

    // Check for new SMS since last check
    final newTransaction = await _smsService.checkForNewTransaction();

    if (newTransaction != null) {
      print(
          '🎉 Found new transaction on resume: ${newTransaction.transactionCode}');
      _handleMpesaTransaction(newTransaction);
    } else {
      print('📭 No new transactions found');
      await _refreshData();
    }
  }

  Future<void> _initializeUserData() async {
    try {
      final profile = await AuthService.instance.getUserProfile();

      if (profile != null) {
        setState(() {
          _userName = profile.fullName?.split(' ').first ?? 'Friend';
          _userPhone = profile.phoneNumber ?? '';
          _userEmail = profile.email ?? 'user@habahaba.com';
          _goalTarget = profile.savingsGoal;
        });

        print('👤 User: $_userName, Phone: $_userPhone');

        // Initialize notification service
        await _initializeNotifications();

        await _loadRealData();
        await _checkSmsPermission();

        // CRITICAL: Check for pending payments on cold start
        await _checkPendingPaymentOnStartup();

        // Check for background transactions (from notification tap)
        await _checkPendingBackgroundTransaction();

        // Check for pending savings AFTER all initialization
        // But SKIP if we opened via notification (that flow handles its own UI)
        if (mounted && _smsPermissionGranted && !_openedViaNotification) {
          await Future.delayed(const Duration(milliseconds: 500));
          await _checkPendingTransactions();
        }
      } else {
        _showReauthDialog();
      }
    } on SocketException catch (_) {
      // No internet connection
      if (mounted) {
        _showNoInternetDialog();
      }
    } on TimeoutException catch (_) {
      // Connection timeout
      if (mounted) {
        _showNoInternetDialog();
      }
    } catch (e) {
      print('❌ Error initializing: $e');
      // Check if it's a network-related error
      final errorStr = e.toString().toLowerCase();
      if (errorStr.contains('socket') ||
          errorStr.contains('connection') ||
          errorStr.contains('network') ||
          errorStr.contains('failed host lookup') ||
          errorStr.contains('unreachable')) {
        if (mounted) {
          _showNoInternetDialog();
        }
      } else {
        // Show generic error with retry option
        if (mounted) {
          _showErrorDialog('Something went wrong. Please try again.');
        }
      }
    }
  }

  /// Initialize notification service
  Future<void> _initializeNotifications() async {
    await _notificationService.initialize(
      onNotificationTapped: (payload) {
        print('🔔 Notification tapped with payload: $payload');
        // Handle notification tap - will show savings dialog
        _handleNotificationTap(payload);
      },
    );
    await _notificationService.requestPermission();
  }

  /// Handle when user taps a savings notification
  void _handleNotificationTap(String? payload) async {
    if (payload == null) {
      print('⚠️ Notification tap with null payload');
      return;
    }

    print('🔔 Notification tapped with payload: $payload');

    // CRITICAL: Set flag to prevent aggregate sheet from showing
    // This notification tap will handle this transaction directly
    _openedViaNotification = true;
    _pendingSheetShown = true; // Also prevent sheet from showing

    try {
      final payloadData = jsonDecode(payload) as Map<String, dynamic>;

      if (payloadData['type'] == 'savings') {
        print('💰 Processing savings notification...');

        final result =
            await _transactionFlowService.processFromNotificationPayload(
          context: context,
          payload: payloadData,
          userEmail: _userEmail,
          userPhoneNumber: _userPhone,
        );

        print(
            '📊 Result: success=${result.success}, isPending=${result.isPending}, message=${result.message}');

        // Handle different result states
        if (result.isPending) {
          // Payment opened in browser
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('💳 Complete payment in browser...'),
              backgroundColor: const Color(0xFF0284C7),
              duration: const Duration(seconds: 3),
            ),
          );
        } else if (result.success) {
          // Payment completed
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🎉 ${result.message}'),
              backgroundColor: const Color(0xFF00A651),
            ),
          );

          _loadRealData();
          _triggerCelebration();

          // After processing, check if there are MORE pending transactions
          // Reset the flag so user can see remaining ones
          final remaining = await _smsService.getAllPendingTransactions();
          if (remaining.isNotEmpty && mounted) {
            print('📋 ${remaining.length} more pending transactions remain');
            // Reset flags to allow showing sheet for remaining
            _openedViaNotification = false;
            _pendingSheetShown = false;
            await _checkPendingTransactions();
          }
        } else {
          // Payment failed
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ ${result.message}'),
              backgroundColor: const Color(0xFFEF4444),
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Error handling notification payload: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error processing notification'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }

  /// Check for pending background transaction (from notification)
  Future<void> _checkPendingBackgroundTransaction() async {
    final hasPending = await NotificationService.hasPendingSavings();
    if (hasPending) {
      print('📬 Found pending background transaction');
      final data = await NotificationService.getPendingSavings();
      if (data != null) {
        // Small delay to ensure UI is ready
        await Future.delayed(const Duration(milliseconds: 500));

        if (mounted) {
          _showBackgroundSavingsDialog(
            amountSpent: (data['amount_spent'] as num).toDouble(),
            amountToSave: (data['amount_to_save'] as num).toDouble(),
            recipient: data['recipient'] as String,
            mpesaCode: data['mpesa_code'] as String,
            roundedTo: (data['rounded_to'] as num).toDouble(),
          );
        }
      }
    }
  }

  /// Show dialog for background-detected transaction
  void _showBackgroundSavingsDialog({
    required double amountSpent,
    required double amountToSave,
    required String recipient,
    required String mpesaCode,
    required double roundedTo,
  }) {
    showDialog(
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
            const Expanded(child: Text('Save the Change?')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'While you were away, you spent:',
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.store, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recipient,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'KES ${amountSpent.toStringAsFixed(2)}',
                          style:
                              TextStyle(color: Colors.grey[600], fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Round up & save'),
                  Text(
                    'KES ${amountToSave.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00A651),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${amountSpent.toStringAsFixed(0)} → ${roundedTo.toStringAsFixed(0)}',
              style: TextStyle(color: Colors.grey[500], fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await NotificationService.clearPendingSavings();
            },
            child: Text('Skip', style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(context);
              await NotificationService.clearPendingSavings();

              // Process the savings
              _processBackgroundSavings(
                amountSpent: amountSpent,
                amountToSave: amountToSave,
                recipient: recipient,
                mpesaCode: mpesaCode,
                roundedTo: roundedTo,
              );
            },
            icon: const Icon(Icons.savings, size: 18),
            label: Text('Save KES ${amountToSave.toStringAsFixed(0)}'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00A651),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  /// Process background savings (initiate Paystack payment)
  Future<void> _processBackgroundSavings({
    required double amountSpent,
    required double amountToSave,
    required String recipient,
    required String mpesaCode,
    required double roundedTo,
  }) async {
    setState(() => _isProcessingTransaction = true);

    final paystackService = PaystackService();

    final result = await paystackService.chargeSavings(
      context: context,
      amount: amountToSave,
      email: _userEmail,
      phoneNumber: _userPhone,
      metadata: {
        'original_amount': amountSpent,
        'rounded_to': roundedTo,
        'mpesa_code': mpesaCode,
        'recipient': recipient,
        'ai_reason': 'Background roundup',
      },
    );

    setState(() => _isProcessingTransaction = false);

    if (result.isPending) {
      print('💳 Payment pending - will verify on return');
    } else if (!result.success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${result.message}'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  /// Check for pending Paystack payment on app startup (cold start)
  /// This runs ONCE when app first loads, handles app-killed scenario
  Future<void> _checkPendingPaymentOnStartup() async {
    final hasPending = await PaystackService.hasPendingPayment();
    if (hasPending) {
      final ref = await PaystackService.getPendingReference();
      final canVerify = await PaystackService.canVerifyPendingPayment();

      print('🚀 COLD START: Found pending payment: $ref');
      print('🚀 COLD START: Can verify now: $canVerify');

      if (canVerify && mounted) {
        // Small delay to ensure UI is ready
        await Future.delayed(const Duration(milliseconds: 500));
        await _verifyPendingPayment();
      } else {
        print('⏳ COLD START: Will verify later (too soon)');
      }
    } else {
      print('🚀 COLD START: No pending payments');
    }
  }

  void _showReauthDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Session Expired'),
        content: const Text('Please sign in again to continue.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pushNamedAndRemoveUntil(
                  context, AppRoutes.authentication, (route) => false);
            },
            child: const Text('Sign In'),
          ),
        ],
      ),
    );
  }

  void _showNoInternetDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.wifi_off, color: Colors.orange),
            ),
            const SizedBox(width: 12),
            const Text('No Internet'),
          ],
        ),
        content: const Text(
          'Please check your internet connection and try again.',
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _initializeUserData(); // Retry
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00A651),
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.error_outline, color: Colors.red),
            ),
            const SizedBox(width: 12),
            const Text('Error'),
          ],
        ),
        content: Text(message, style: const TextStyle(fontSize: 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _initializeUserData();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00A651),
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  /// Check for pending background transactions when app opens
  Future<void> _checkPendingTransactions() async {
    // Skip if opened via notification - that flow handles its own UI
    if (_openedViaNotification) {
      print('📋 Skipping aggregate sheet - opened via notification');
      return;
    }

    if (_pendingSheetShown) {
      print('📋 Pending sheet already shown this session');
      return;
    }

    print('🔍 Checking for pending transactions...');
    await _smsService.debugPrintPendingState();

    final pending = await _smsService.getAllPendingTransactions();
    print('📋 Found ${pending.length} pending transactions');

    if (pending.isEmpty || !mounted) {
      print('📋 No pending transactions to show');
      return;
    }

    double totalToSave = 0;
    for (final tx in pending) {
      totalToSave += (tx['amount_to_save'] as num?)?.toDouble() ?? 0;
    }

    print('💰 Total to save: KES $totalToSave');

    if (totalToSave <= 0) return;

    _pendingSheetShown = true;

    await showPendingSavingsSheet(
      context: context,
      transactions: pending,
      onSaveAll: _handleSaveAllPending,
      onDismissAll: () {
        print(
            '📋 User chose "Maybe later" - keeping ${pending.length} pending');
      },
      onDismissSingle: (mpesaCode) async {
        await _smsService.removePendingTransaction(mpesaCode);
        print('🗑️ Dismissed transaction: $mpesaCode');
      },
    );
  }

  /// Handle "Save All" from aggregated sheet
  Future<void> _handleSaveAllPending(
    List<Map<String, dynamic>> transactions,
    double totalAmount,
  ) async {
    print('📦 Saving all ${transactions.length} transactions...');

    final result = await _transactionFlowService.processBatchSavings(
      context: context,
      transactions: transactions,
      totalAmount: totalAmount,
      userEmail: _userEmail,
      userPhoneNumber: _userPhone,
    );

    print(
        '📊 Batch result: success=${result.success}, isPending=${result.isPending}');

    if (result.isPending) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('💳 Complete payment in browser...'),
          backgroundColor: const Color(0xFF0284C7),
          duration: const Duration(seconds: 3),
        ),
      );
    } else if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🎉 ${result.message}'),
          backgroundColor: const Color(0xFF00A651),
        ),
      );
      _loadRealData();
      _triggerCelebration();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ ${result.message}'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }

  Future<void> _loadRealData() async {
    if (_userPhone.isEmpty) return;

    final transactionProvider = context.read<TransactionProvider>();
    await transactionProvider.loadTransactions(phoneNumber: _userPhone);
    transactionProvider.subscribeToRealTimeUpdates();
  }

  Future<void> _refreshData() async {
    if (_userPhone.isEmpty) return;

    final transactionProvider = context.read<TransactionProvider>();
    await transactionProvider.loadTransactions(phoneNumber: _userPhone);

    // Update UI
    if (mounted) setState(() {});
  }

  Future<void> _checkSmsPermission() async {
    final hasPermission = await _smsService.hasPermissions();

    setState(() {
      _smsPermissionGranted = hasPermission;
    });

    if (!hasPermission) {
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) _showPermissionDialog();
      });
    } else {
      _startListeningToSms();
    }
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => SmsPermissionDialog(
        onGranted: () async {
          Navigator.pop(context);
          final granted = await _smsService.requestPermissions();
          if (granted) {
            setState(() => _smsPermissionGranted = true);
            _startListeningToSms();
          }
        },
        onDenied: () => Navigator.pop(context),
      ),
    );
  }

  void _startListeningToSms() {
    // DEBUG: Print recent SMS to verify inbox access
    _smsService.debugPrintRecentSms();

    // Real-time listener (works when app is in foreground)
    _smsService.listenToIncomingSms(
      onMpesaTransaction: (transaction) {
        print(
            '💰 M-Pesa detected (real-time): KES ${transaction.amount} to ${transaction.recipient}');
        _handleMpesaTransaction(transaction);
      },
    );
    print('👂 SMS listener active');

    // Also start periodic checking every 10 seconds for reliability
    _startPeriodicSmsCheck();
  }

  void _startPeriodicSmsCheck() {
    _smsCheckTimer?.cancel();
    // Check every 15 seconds (was 10) to reduce system load
    _smsCheckTimer = Timer.periodic(const Duration(seconds: 15), (timer) async {
      // Skip if already checking or processing
      if (_isCheckingSms ||
          !_smsPermissionGranted ||
          _isProcessingTransaction) {
        return;
      }

      _isCheckingSms = true;
      print('⏰ Periodic SMS check...');

      try {
        final newTransaction = await _smsService.checkForNewTransaction();

        if (newTransaction != null) {
          print('🎉 Found new transaction: ${newTransaction.transactionCode}');
          _handleMpesaTransaction(newTransaction);
        }
      } catch (e) {
        print('❌ Periodic check error: $e');
      } finally {
        _isCheckingSms = false;
      }
    });
    print('⏰ Periodic SMS check started (every 15 seconds)');
  }

  /// Handle detected M-Pesa transaction - trigger savings flow
  void _handleMpesaTransaction(MpesaTransaction transaction) async {
    // Only process spending transactions
    if (!transaction.isSpending) {
      print('📥 Received money - skipping');
      return;
    }

    if (_isProcessingTransaction) {
      print('⏳ Already processing...');
      return;
    }

    setState(() => _isProcessingTransaction = true);

    // Show detection notification
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '💰 Detected: KES ${transaction.amount.toStringAsFixed(2)} at ${transaction.recipient}',
          ),
          backgroundColor: const Color(0xFF00A651),
          duration: const Duration(seconds: 3),
        ),
      );
    }

    // Process the transaction (includes Paystack payment)
    final result = await _transactionFlowService.processMpesaTransaction(
      context: context,
      mpesaTransaction: transaction,
      userEmail: _userEmail,
      userPhoneNumber: _userPhone,
    );

    setState(() => _isProcessingTransaction = false);

    // Show result
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.success
              ? const Color(0xFF00A651)
              : const Color(0xFFEF4444),
          duration: const Duration(seconds: 4),
        ),
      );
    }

    // Refresh data if successful
    if (result.success && result.saved > 0) {
      await _refreshData();
      _triggerCelebration();
    }
  }

  void _triggerCelebration() {
    _celebrationController.forward(from: 0);
  }

  Future<void> _handleRefresh() async {
    setState(() => _isRefreshing = true);
    await _refreshData();
    setState(() => _isRefreshing = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data refreshed'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showManualSaveDialog() {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Manual Save'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter amount to save:'),
            SizedBox(height: 2.h),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                prefixText: 'KES ',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                hintText: '100',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Implement manual save via Paystack
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Manual save coming soon!'),
                  backgroundColor: Color(0xFF00A651),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00A651)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showSetGoalDialog() {
    final controller =
        TextEditingController(text: _goalTarget.toStringAsFixed(0));

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set Savings Goal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter your savings goal:'),
            SizedBox(height: 2.h),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                prefixText: 'KES ',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newGoal = double.tryParse(controller.text) ?? _goalTarget;
              Navigator.pop(context);

              await AuthService.instance.updateProfile(savingsGoal: newGoal);
              setState(() => _goalTarget = newGoal);

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content:
                        Text('Goal set to KES ${newGoal.toStringAsFixed(0)}'),
                    backgroundColor: const Color(0xFF00A651),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00A651)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _handleBottomNavTap(int index) {
    if (index == _currentBottomNavIndex) return;

    setState(() {
      _currentBottomNavIndex = index;
    });

    // Navigate based on index
    switch (index) {
      case 0:
        // Already on home, do nothing or refresh
        break;
      case 1:
        // Navigate to withdraw screen
        Navigator.pushNamed(context, AppRoutes.withdrawalFlow);
        break;
    }
  }

  void _handleSignOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService.instance.signOut();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
            context, AppRoutes.authentication, (route) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: _buildBody(),
      // NO FAB - removed for MVP
      bottomNavigationBar: CustomBottomBar(
        currentIndex: _currentBottomNavIndex,
        onTap: _handleBottomNavTap,
      ),
    );
  }

  Widget _buildBody() {
    // Use Consumer for reactive updates
    return Consumer<TransactionProvider>(
      builder: (context, provider, child) {
        return RefreshIndicator(
          onRefresh: _handleRefresh,
          color: const Color(0xFF00A651),
          child: CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                floating: true,
                backgroundColor: const Color(0xFFFAFAFA),
                elevation: 0,
                title: Text(
                  'Haba Haba',
                  style: TextStyle(
                    color: const Color(0xFF262626),
                    fontWeight: FontWeight.bold,
                    fontSize: 16.sp,
                  ),
                ),
                actions: [
                  // Live/Off indicator
                  Container(
                    margin: EdgeInsets.only(right: 2.w),
                    padding:
                        EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                    decoration: BoxDecoration(
                      color: _smsPermissionGranted
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _smsPermissionGranted
                              ? Icons.sync
                              : Icons.sync_disabled,
                          size: 14,
                          color: _smsPermissionGranted
                              ? const Color(0xFF00A651)
                              : const Color(0xFF92400E),
                        ),
                        SizedBox(width: 1.w),
                        Text(
                          _smsPermissionGranted ? 'Live' : 'Off',
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w600,
                            color: _smsPermissionGranted
                                ? const Color(0xFF00A651)
                                : const Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.logout, color: Color(0xFF737373)),
                    onPressed: _handleSignOut,
                  ),
                ],
              ),

              // Content
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    GreetingHeaderWidget(
                      userName: _userName,
                      totalSavings: provider.totalSaved,
                      isDemoMode: !_smsPermissionGranted,
                      onDemoModeToggle: () {
                        if (!_smsPermissionGranted) _showPermissionDialog();
                      },
                    ),
                    SizedBox(height: 2.h),
                    AnimatedBuilder(
                      animation: _celebrationAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: 1.0 + (_celebrationAnimation.value * 0.05),
                          child: StatsCardsWidget(
                            totalSaved: provider.totalSaved,
                            currentStreak: provider.currentStreak,
                            monthlyRoundups: provider.thisMonthSaved,
                            onTotalSavedTap: _triggerCelebration,
                            onStreakTap: () {},
                            onRoundupsTap: () {
                              Navigator.pushNamed(
                                  context, AppRoutes.analyticsDashboard);
                            },
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 2.h),
                    SavingsGoalWidget(
                      currentAmount: provider.totalSaved,
                      targetAmount: _goalTarget,
                      goalTitle: 'Emergency Fund',
                      milestones: const [1000, 2500, 5000, 7500],
                      onGoalTap: _showSetGoalDialog,
                    ),
                    SizedBox(height: 2.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Recent Transactions',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pushNamed(
                                  context, AppRoutes.transactionDetails);
                            },
                            child: const Text('View All'),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 1.h),
                  ],
                ),
              ),

              // Transactions list
              if (provider.transactions.isEmpty)
                SliverToBoxAdapter(child: _buildEmptyState())
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) =>
                        _buildTransactionCard(provider.transactions[index]),
                    childCount: provider.transactions.length > 5
                        ? 5
                        : provider.transactions.length,
                  ),
                ),

              SliverToBoxAdapter(child: SizedBox(height: 10.h)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: EdgeInsets.all(6.w),
      child: Column(
        children: [
          SizedBox(height: 4.h),
          Icon(Icons.receipt_long_outlined, size: 48, color: Colors.grey[400]),
          SizedBox(height: 2.h),
          Text(
            'No transactions yet',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w600,
                ),
          ),
          SizedBox(height: 1.h),
          Text(
            _smsPermissionGranted
                ? 'Make an M-Pesa payment\nWe\'ll detect it automatically!'
                : 'Enable SMS permissions to\nstart saving automatically',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
            textAlign: TextAlign.center,
          ),
          if (!_smsPermissionGranted) ...[
            SizedBox(height: 2.h),
            ElevatedButton.icon(
              onPressed: _showPermissionDialog,
              icon: const Icon(Icons.sms),
              label: const Text('Enable SMS'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00A651)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTransactionCard(TransactionModel transaction) {
    // Determine display status
    String displayStatus = transaction.status;
    Color statusBgColor;
    Color statusTextColor;

    switch (transaction.status.toLowerCase()) {
      case 'completed':
        displayStatus = 'completed';
        statusBgColor = const Color(0xFFDCFCE7);
        statusTextColor = const Color(0xFF00A651);
        break;
      case 'failed':
        // Check if it was a user cancellation (from aiReason or message)
        final reason = transaction.aiReason?.toLowerCase() ?? '';
        if (reason.contains('cancel') || reason.contains('user')) {
          displayStatus = 'cancelled';
          statusBgColor = const Color(0xFFFEF3C7);
          statusTextColor = const Color(0xFF92400E);
        } else {
          displayStatus = 'failed';
          statusBgColor = const Color(0xFFFEE2E2);
          statusTextColor = const Color(0xFFDC2626);
        }
        break;
      case 'pending':
        displayStatus = 'pending';
        statusBgColor = const Color(0xFFFEF3C7);
        statusTextColor = const Color(0xFF92400E);
        break;
      case 'cancelled':
        displayStatus = 'cancelled';
        statusBgColor = const Color(0xFFFEF3C7);
        statusTextColor = const Color(0xFF92400E);
        break;
      default:
        displayStatus = transaction.status;
        statusBgColor = const Color(0xFFF3F4F6);
        statusTextColor = const Color(0xFF6B7280);
    }

    // Format amounts - handle 0 values (batch transactions)
    String amountDisplay;
    if (transaction.amountSpent > 0 && transaction.roundedTo > 0) {
      amountDisplay =
          'KES ${transaction.amountSpent.toStringAsFixed(2)} → ${transaction.roundedTo.toStringAsFixed(2)}';
    } else if (transaction.amountSaved > 0) {
      // Batch transaction - show saved amount differently
      amountDisplay = 'Saved KES ${transaction.amountSaved.toStringAsFixed(2)}';
    } else {
      amountDisplay = 'Transaction';
    }

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E5E5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, AppRoutes.transactionDetails),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(2.w),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.arrow_upward,
                  color: Color(0xFF00A651), size: 20),
            ),
            SizedBox(width: 3.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    amountDisplay,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 0.5.h),
                  Text(
                    _formatDate(transaction.createdAt),
                    style:
                        const TextStyle(fontSize: 12, color: Color(0xFF737373)),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '+${transaction.amountSaved.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00A651),
                  ),
                ),
                SizedBox(height: 0.5.h),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.5.h),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    displayStatus,
                    style: TextStyle(
                      fontSize: 10,
                      color: statusTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';

    // Same day
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      final hour = date.hour % 12;
      final displayHour = hour == 0 ? 12 : hour;
      final amPm = date.hour >= 12 ? 'PM' : 'AM';
      return 'Today ${displayHour}:${date.minute.toString().padLeft(2, '0')} $amPm';
    }

    // Yesterday
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    if (date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day) {
      final hour = date.hour % 12;
      final displayHour = hour == 0 ? 12 : hour;
      final amPm = date.hour >= 12 ? 'PM' : 'AM';
      return 'Yesterday ${displayHour}:${date.minute.toString().padLeft(2, '0')} $amPm';
    }

    if (diff.inDays < 7) return '${diff.inDays} days ago';

    return '${date.day}/${date.month}/${date.year}';
  }

  // Error handling helper - converts technical errors to user-friendly messages
  String _getReadableErrorMessage(dynamic error) {
    final errorStr = error.toString().toLowerCase();

    // Network errors
    if (errorStr.contains('socket') ||
        errorStr.contains('connection') ||
        errorStr.contains('network') ||
        errorStr.contains('failed host lookup') ||
        errorStr.contains('unreachable')) {
      return 'No internet connection. Please check your network and try again.';
    }

    // Timeout errors
    if (errorStr.contains('timeout')) {
      return 'Connection timed out. Please try again.';
    }

    // Null/type errors (common in Dart)
    if (errorStr.contains('null') ||
        errorStr.contains('type \'') ||
        errorStr.contains('is not a subtype')) {
      return 'Something went wrong. Please try again.';
    }

    // Auth errors
    if (errorStr.contains('unauthorized') ||
        errorStr.contains('unauthenticated') ||
        errorStr.contains('token')) {
      return 'Session expired. Please log in again.';
    }

    // Server errors
    if (errorStr.contains('500') ||
        errorStr.contains('502') ||
        errorStr.contains('503') ||
        errorStr.contains('server')) {
      return 'Server is temporarily unavailable. Please try again later.';
    }

    // Payment errors
    if (errorStr.contains('payment') && errorStr.contains('failed')) {
      return 'Payment could not be processed. Please try again.';
    }

    // Remove exception prefix
    String cleanError = error.toString();
    if (cleanError.contains('Exception:')) {
      cleanError = cleanError.replaceAll('Exception:', '').trim();
    }

    // Truncate if too long
    if (cleanError.length > 100) {
      return 'An error occurred. Please try again.';
    }

    return cleanError;
  }
}
