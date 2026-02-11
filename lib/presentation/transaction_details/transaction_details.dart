import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';

import '../../core/app_export.dart';
import './widgets/action_buttons_widget.dart';
import './widgets/ai_reasoning_widget.dart';
import './widgets/expandable_section_widget.dart';
import './widgets/transaction_header_widget.dart';
import './widgets/transaction_timeline_widget.dart';

/// Transaction Details screen showing comprehensive M-Pesa roundup transaction information
class TransactionDetails extends StatefulWidget {
  const TransactionDetails({super.key});

  @override
  State<TransactionDetails> createState() => _TransactionDetailsState();
}

class _TransactionDetailsState extends State<TransactionDetails>
    with TickerProviderStateMixin {
  late ScrollController _scrollController;
  late AnimationController _celebrationController;
  late Animation<double> _celebrationAnimation;

  // Mock transaction data
  final Map<String, dynamic> _transactionData = {
    "id": "TXN_20241113_001",
    "originalAmount": 847.50,
    "roundupAmount": 52.50,
    "roundedTo": 900.00,
    "status": "completed",
    "timestamp": DateTime.now().subtract(const Duration(hours: 2)),
    "isDemo": true,
    "mpesaTransactionId": "QK7X8M9N2P",
    "paystackReference": "PST_20241113_847",
    "merchantName": "Naivas Supermarket",
    "category": "Groceries",
    "savingsGoal": "Emergency Fund",
    "goalProgress": 0.68,
    "aiAnalysis": {
      "aggressionLevel": "balanced",
      "reasoning":
          "Based on your spending pattern, I've applied a balanced roundup to the nearest 100 KES. Your grocery purchases typically range between 800-1200 KES, and this roundup aligns with your monthly savings target of 2,500 KES.",
      "personalityInsight":
          "You're building excellent saving habits! Your consistent grocery spending shows disciplined budgeting, and these automatic roundups are helping you reach your emergency fund goal 23% faster than manual savings.",
      "confidenceScore": 0.87,
      "spendingPattern": "Regular grocery shopper with consistent amounts",
    },
    "paymentDetails": {
      "method": "M-Pesa",
      "phoneNumber": "+254712345678",
      "processingFee": 0.00,
      "totalDeducted": 52.50,
    }
  };

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _celebrationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _celebrationAnimation = CurvedAnimation(
      parent: _celebrationController,
      curve: Curves.elasticOut,
    );

    // Trigger celebration animation for completed transactions
    if (_transactionData['status'] == 'completed') {
      Future.delayed(const Duration(milliseconds: 500), () {
        _celebrationController.forward();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _celebrationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: Column(
        children: [
          TransactionHeaderWidget(
            transaction: _transactionData,
            onBackPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  SizedBox(height: 2.h),

                  // Original M-Pesa Transaction Details
                  ExpandableSectionWidget(
                    title: 'Original Transaction',
                    icon: Icons.receipt_long_outlined,
                    iconColor: AppTheme.primary,
                    initiallyExpanded: true,
                    content: _buildOriginalTransactionContent(),
                  ),

                  // AI Roundup Analysis
                  ExpandableSectionWidget(
                    title: 'AI Roundup Analysis',
                    icon: Icons.psychology_outlined,
                    iconColor: AppTheme.secondary,
                    content: AiReasoningWidget(transaction: _transactionData),
                  ),

                  // Payment Processing Details
                  ExpandableSectionWidget(
                    title: 'Payment Processing',
                    icon: Icons.payment_outlined,
                    iconColor: AppTheme.accent,
                    content: _buildPaymentProcessingContent(),
                  ),

                  // Savings Goal Contribution
                  ExpandableSectionWidget(
                    title: 'Savings Goal Impact',
                    icon: Icons.savings_outlined,
                    iconColor: AppTheme.success,
                    content: _buildSavingsGoalContent(),
                  ),

                  // Transaction Timeline
                  ExpandableSectionWidget(
                    title: 'Processing Timeline',
                    icon: Icons.timeline_outlined,
                    iconColor: AppTheme.warning,
                    content: TransactionTimelineWidget(
                        transaction: _transactionData),
                  ),

                  SizedBox(height: 10.h), // Space for action buttons
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: ActionButtonsWidget(
        transaction: _transactionData,
        onRetry: _handleRetry,
        onDispute: _handleDispute,
        onShare: _handleShare,
      ),
    );
  }

  Widget _buildOriginalTransactionContent() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDetailRow(
          'Merchant',
          _transactionData['merchantName'] as String,
          Icons.store_outlined,
          colorScheme,
        ),
        SizedBox(height: 2.h),
        _buildDetailRow(
          'Amount',
          'KES ${(_transactionData['originalAmount'] as double).toStringAsFixed(2)}',
          Icons.attach_money_outlined,
          colorScheme,
        ),
        SizedBox(height: 2.h),
        _buildDetailRow(
          'Category',
          _transactionData['category'] as String,
          Icons.category_outlined,
          colorScheme,
        ),
        SizedBox(height: 2.h),
        _buildDetailRow(
          'M-Pesa ID',
          _transactionData['mpesaTransactionId'] as String,
          Icons.confirmation_number_outlined,
          colorScheme,
        ),
        SizedBox(height: 2.h),
        _buildDetailRow(
          'Time',
          _formatTransactionTime(_transactionData['timestamp'] as DateTime),
          Icons.access_time_outlined,
          colorScheme,
        ),
      ],
    );
  }

  Widget _buildPaymentProcessingContent() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final paymentDetails =
        _transactionData['paymentDetails'] as Map<String, dynamic>;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDetailRow(
          'Payment Method',
          paymentDetails['method'] as String,
          Icons.payment_outlined,
          colorScheme,
        ),
        SizedBox(height: 2.h),
        _buildDetailRow(
          'Phone Number',
          paymentDetails['phoneNumber'] as String,
          Icons.phone_outlined,
          colorScheme,
        ),
        SizedBox(height: 2.h),
        _buildDetailRow(
          'Paystack Reference',
          _transactionData['paystackReference'] as String,
          Icons.receipt_outlined,
          colorScheme,
        ),
        SizedBox(height: 2.h),
        _buildDetailRow(
          'Processing Fee',
          'KES ${(paymentDetails['processingFee'] as double).toStringAsFixed(2)}',
          Icons.money_off_outlined,
          colorScheme,
        ),
        SizedBox(height: 2.h),
        Container(
          padding: EdgeInsets.all(3.w),
          decoration: BoxDecoration(
            color: AppTheme.success.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: AppTheme.success.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              CustomIconWidget(
                iconName: 'check_circle_outline',
                color: AppTheme.success,
                size: 20,
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: Text(
                  'Payment processed successfully via Paystack integration',
                  style: GoogleFonts.inter(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.success,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSavingsGoalContent() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final goalProgress = _transactionData['goalProgress'] as double;
    final savingsGoal = _transactionData['savingsGoal'] as String;
    final roundupAmount = _transactionData['roundupAmount'] as double;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CustomIconWidget(
              iconName: 'flag_outlined',
              color: AppTheme.success,
              size: 20,
            ),
            SizedBox(width: 3.w),
            Expanded(
              child: Text(
                savingsGoal,
                style: GoogleFonts.inter(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            Text(
              '${(goalProgress * 100).toInt()}%',
              style: GoogleFonts.inter(
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                color: AppTheme.success,
              ),
            ),
          ],
        ),
        SizedBox(height: 2.h),
        LinearProgressIndicator(
          value: goalProgress,
          backgroundColor: colorScheme.outline.withValues(alpha: 0.2),
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.success),
          minHeight: 8,
        ),
        SizedBox(height: 2.h),
        Container(
          padding: EdgeInsets.all(3.w),
          decoration: BoxDecoration(
            color: AppTheme.success.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Contribution Impact',
                style: GoogleFonts.inter(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              SizedBox(height: 1.h),
              Text(
                'This KES ${roundupAmount.toStringAsFixed(2)} roundup brings you 2.1% closer to your emergency fund goal. At this rate, you\'ll reach your target 3 months ahead of schedule!',
                style: GoogleFonts.inter(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w400,
                  color: colorScheme.onSurface.withValues(alpha: 0.8),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(
    String label,
    String value,
    IconData icon,
    ColorScheme colorScheme,
  ) {
    return Row(
      children: [
        CustomIconWidget(
          iconName: icon.codePoint.toString(),
          color: colorScheme.primary,
          size: 18,
        ),
        SizedBox(width: 3.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w400,
                  color: colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              SizedBox(height: 0.5.h),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatTransactionTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minutes ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
  }

  void _handleRetry() {
    HapticFeedback.mediumImpact();
    // Retry logic would be implemented here
  }

  void _handleDispute() {
    HapticFeedback.lightImpact();
    // Dispute logic would be implemented here
  }

  void _handleShare() {
    HapticFeedback.lightImpact();
    // Share logic would be implemented here
  }
}
