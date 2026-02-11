import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'dart:async';

/// Bottom sheet that shows aggregated pending transactions
/// When user has multiple M-Pesa transactions while app was closed
class PendingSavingsSheet extends StatefulWidget {
  final List<Map<String, dynamic>> transactions;
  final Future<void> Function(
      List<Map<String, dynamic>> transactions, double totalAmount) onSaveAll;
  final VoidCallback onDismissAll;
  final Future<void> Function(String mpesaCode) onDismissSingle;
  final Stream<void>?
      refreshStream; // To trigger refresh when new transaction arrives

  const PendingSavingsSheet({
    super.key,
    required this.transactions,
    required this.onSaveAll,
    required this.onDismissAll,
    required this.onDismissSingle,
    this.refreshStream,
  });

  @override
  State<PendingSavingsSheet> createState() => _PendingSavingsSheetState();
}

class _PendingSavingsSheetState extends State<PendingSavingsSheet> {
  late List<Map<String, dynamic>> _transactions;
  bool _isProcessing = false;
  StreamSubscription? _refreshSubscription;

  @override
  void initState() {
    super.initState();
    _transactions = List.from(widget.transactions);

    // Listen for refresh events (new transactions while sheet is open)
    _refreshSubscription = widget.refreshStream?.listen((_) {
      // Parent will update transactions and rebuild
    });
  }

  @override
  void didUpdateWidget(PendingSavingsSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update transactions if parent provides new ones
    if (widget.transactions != oldWidget.transactions) {
      setState(() {
        _transactions = List.from(widget.transactions);
      });
    }
  }

  @override
  void dispose() {
    _refreshSubscription?.cancel();
    super.dispose();
  }

  double get _totalToSave {
    return _transactions.fold(0.0, (sum, tx) {
      return sum + ((tx['amount_to_save'] as num?)?.toDouble() ?? 0);
    });
  }

  double get _totalSpent {
    return _transactions.fold(0.0, (sum, tx) {
      return sum + ((tx['amount_spent'] as num?)?.toDouble() ?? 0);
    });
  }

  Future<void> _handleSaveAll() async {
    if (_isProcessing || _transactions.isEmpty) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await widget.onSaveAll(_transactions, _totalToSave);

      // Close the sheet after successful save
      if (mounted) {
        Navigator.of(context).pop(true); // Return true to indicate success
      }
    } catch (e) {
      print('❌ Error in save all: $e');
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _handleDismissSingle(String mpesaCode) async {
    // Remove from local list immediately for responsive UI
    setState(() {
      _transactions.removeWhere((tx) => tx['mpesa_code'] == mpesaCode);
    });

    // Persist the removal
    await widget.onDismissSingle(mpesaCode);

    // If no transactions left, close the sheet
    if (_transactions.isEmpty && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    // If all transactions were dismissed, don't show anything
    if (_transactions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: EdgeInsets.only(top: 1.5.h),
            width: 12.w,
            height: 0.5.h,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          // Header
          Padding(
            padding: EdgeInsets.all(4.w),
            child: Column(
              children: [
                // Icon with count badge
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: EdgeInsets.all(4.w),
                      decoration: const BoxDecoration(
                        color: Color(0xFFDCFCE7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.savings_outlined,
                        color: Color(0xFF00A651),
                        size: 32,
                      ),
                    ),
                    if (_transactions.length > 1)
                      Positioned(
                        right: -4,
                        top: -4,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Color(0xFF00A651),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${_transactions.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                SizedBox(height: 2.h),

                // Title
                Text(
                  _transactions.length == 1
                      ? 'Round up & save?'
                      : '${_transactions.length} transactions to round up!',
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF171717),
                  ),
                ),

                SizedBox(height: 1.h),

                // Total savings amount
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: const Color(0xFF525252),
                    ),
                    children: [
                      const TextSpan(text: 'Save '),
                      TextSpan(
                        text: 'KES ${_totalToSave.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF00A651),
                          fontSize: 18,
                        ),
                      ),
                      TextSpan(
                        text: _transactions.length == 1
                            ? ' from your purchase'
                            : ' total from ${_transactions.length} purchases',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Transaction list
          Divider(height: 1, color: Colors.grey[200]),

          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: 30.h),
            child: ListView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
              itemCount: _transactions.length,
              itemBuilder: (context, index) {
                final tx = _transactions[index];
                return _TransactionRow(
                  recipient: tx['recipient'] ?? 'Unknown',
                  amountSpent: (tx['amount_spent'] as num?)?.toDouble() ?? 0,
                  amountToSave: (tx['amount_to_save'] as num?)?.toDouble() ?? 0,
                  mpesaCode: tx['mpesa_code'] ?? '',
                  timestamp: tx['timestamp'] as String?,
                  onDismiss: () => _handleDismissSingle(tx['mpesa_code'] ?? ''),
                );
              },
            ),
          ),

          // Buttons
          Padding(
            padding: EdgeInsets.all(4.w),
            child: Column(
              children: [
                // Save All button
                SizedBox(
                  width: double.infinity,
                  height: 6.h,
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : _handleSaveAll,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00A651),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          const Color(0xFF00A651).withOpacity(0.6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: _isProcessing
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            _transactions.length == 1
                                ? 'Save KES ${_totalToSave.toStringAsFixed(0)}'
                                : 'Save All (KES ${_totalToSave.toStringAsFixed(0)})',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),

                SizedBox(height: 1.5.h),

                // Maybe later button
                SizedBox(
                  width: double.infinity,
                  height: 5.h,
                  child: TextButton(
                    onPressed: _isProcessing
                        ? null
                        : () {
                            widget.onDismissAll();
                            Navigator.of(context).pop();
                          },
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF737373),
                    ),
                    child: Text(
                      'Maybe later',
                      style: TextStyle(fontSize: 12.sp),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Bottom safe area
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final String recipient;
  final double amountSpent;
  final double amountToSave;
  final String mpesaCode;
  final String? timestamp;
  final VoidCallback onDismiss;

  const _TransactionRow({
    required this.recipient,
    required this.amountSpent,
    required this.amountToSave,
    required this.mpesaCode,
    required this.onDismiss,
    this.timestamp,
  });

  String _formatTime() {
    if (timestamp == null) return '';

    try {
      final dt = DateTime.parse(timestamp!);
      final now = DateTime.now();
      final diff = now.difference(dt);

      if (diff.inMinutes < 60) {
        return '${diff.inMinutes}m ago';
      } else if (diff.inHours < 24) {
        return '${diff.inHours}h ago';
      } else {
        return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
      }
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 0.5.h),
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E5E5)),
      ),
      child: Row(
        children: [
          // Store icon
          Container(
            padding: EdgeInsets.all(2.w),
            decoration: BoxDecoration(
              color: const Color(0xFFE5E5E5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.store_outlined,
              color: Colors.grey[600],
              size: 18,
            ),
          ),

          SizedBox(width: 3.w),

          // Recipient and amount spent
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipient,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF171717),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 0.3.h),
                Row(
                  children: [
                    Text(
                      'KES ${amountSpent.toStringAsFixed(0)} spent',
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: const Color(0xFF737373),
                      ),
                    ),
                    if (_formatTime().isNotEmpty) ...[
                      Text(
                        ' • ',
                        style: TextStyle(
                          fontSize: 10.sp,
                          color: const Color(0xFF737373),
                        ),
                      ),
                      Text(
                        _formatTime(),
                        style: TextStyle(
                          fontSize: 10.sp,
                          color: const Color(0xFF737373),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // Amount to save badge
          Container(
            padding: EdgeInsets.symmetric(horizontal: 2.5.w, vertical: 0.8.h),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '+${amountToSave.toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF00A651),
              ),
            ),
          ),

          SizedBox(width: 2.w),

          // Dismiss button
          GestureDetector(
            onTap: onDismiss,
            child: Container(
              padding: EdgeInsets.all(1.5.w),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.close,
                size: 16,
                color: Colors.grey[600],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Helper function to show the pending savings sheet
/// Returns true if user saved, false if dismissed
Future<bool> showPendingSavingsSheet({
  required BuildContext context,
  required List<Map<String, dynamic>> transactions,
  required Future<void> Function(
          List<Map<String, dynamic>> transactions, double totalAmount)
      onSaveAll,
  required VoidCallback onDismissAll,
  required Future<void> Function(String mpesaCode) onDismissSingle,
  Stream<void>? refreshStream,
}) async {
  if (transactions.isEmpty) return false;

  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    isDismissible: true,
    enableDrag: true,
    builder: (context) => PendingSavingsSheet(
      transactions: transactions,
      onSaveAll: onSaveAll,
      onDismissAll: onDismissAll,
      onDismissSingle: onDismissSingle,
      refreshStream: refreshStream,
    ),
  );

  return result ?? false;
}
