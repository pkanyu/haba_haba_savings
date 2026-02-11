import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Action buttons widget for transaction details
class ActionButtonsWidget extends StatelessWidget {
  final Map<String, dynamic> transaction;
  final VoidCallback? onRetry;
  final VoidCallback? onDispute;
  final VoidCallback? onShare;

  const ActionButtonsWidget({
    super.key,
    required this.transaction,
    this.onRetry,
    this.onDispute,
    this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final status = (transaction['status'] as String?) ?? 'pending';
    final isDemo = transaction['isDemo'] as bool? ?? false;

    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: colorScheme.outline.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            if (status == 'failed') ...[
              _buildRetryButton(context, colorScheme),
              SizedBox(height: 2.h),
            ],
            Row(
              children: [
                if (isDemo && status != 'completed') ...[
                  Expanded(
                    child: _buildDisputeButton(context, colorScheme),
                  ),
                  SizedBox(width: 3.w),
                ],
                Expanded(
                  child: _buildShareButton(context, colorScheme),
                ),
                SizedBox(width: 3.w),
                _buildCopyButton(context, colorScheme),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRetryButton(BuildContext context, ColorScheme colorScheme) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onRetry ?? () => _handleRetry(context),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.warning,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 2.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CustomIconWidget(
              iconName: 'refresh',
              color: Colors.white,
              size: 20,
            ),
            SizedBox(width: 2.w),
            Text(
              'Retry Transaction',
              style: GoogleFonts.inter(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDisputeButton(BuildContext context, ColorScheme colorScheme) {
    return OutlinedButton(
      onPressed: onDispute ?? () => _handleDispute(context),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.error,
        side: BorderSide(color: AppTheme.error, width: 1.5),
        padding: EdgeInsets.symmetric(vertical: 1.5.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomIconWidget(
            iconName: 'report_problem',
            color: AppTheme.error,
            size: 18,
          ),
          SizedBox(width: 2.w),
          Text(
            'Dispute',
            style: GoogleFonts.inter(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShareButton(BuildContext context, ColorScheme colorScheme) {
    return ElevatedButton(
      onPressed: onShare ?? () => _handleShare(context),
      style: ElevatedButton.styleFrom(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        padding: EdgeInsets.symmetric(vertical: 1.5.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomIconWidget(
            iconName: 'share',
            color: colorScheme.onPrimary,
            size: 18,
          ),
          SizedBox(width: 2.w),
          Text(
            'Share',
            style: GoogleFonts.inter(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCopyButton(BuildContext context, ColorScheme colorScheme) {
    return GestureDetector(
      onTap: () => _handleCopy(context),
      child: Container(
        padding: EdgeInsets.all(3.w),
        decoration: BoxDecoration(
          color: colorScheme.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: colorScheme.primary.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: CustomIconWidget(
          iconName: 'content_copy',
          color: colorScheme.primary,
          size: 20,
        ),
      ),
    );
  }

  void _handleRetry(BuildContext context) {
    // Show retry confirmation dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Retry Transaction',
          style: GoogleFonts.inter(
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'Are you sure you want to retry this failed transaction?',
          style: GoogleFonts.inter(
            fontSize: 13.sp,
            fontWeight: FontWeight.w400,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Transaction retry initiated'),
                  backgroundColor: AppTheme.success,
                ),
              );
            },
            child: Text('Retry'),
          ),
        ],
      ),
    );
  }

  void _handleDispute(BuildContext context) {
    // Show dispute dialog for demo mode
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Dispute Transaction',
          style: GoogleFonts.inter(
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This is a demo transaction. In live mode, disputes would be reviewed by our support team.',
              style: GoogleFonts.inter(
                fontSize: 13.sp,
                fontWeight: FontWeight.w400,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              'Common dispute reasons:',
              style: GoogleFonts.inter(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 1.h),
            Text(
              '• Incorrect roundup calculation\n• Unauthorized transaction\n• Technical error',
              style: GoogleFonts.inter(
                fontSize: 11.sp,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Dispute submitted for review'),
                  backgroundColor: AppTheme.warning,
                ),
              );
            },
            child: Text('Submit Dispute'),
          ),
        ],
      ),
    );
  }

  void _handleShare(BuildContext context) {
    final roundupAmount = transaction['roundupAmount'] as double? ?? 0.0;
    final status = transaction['status'] as String? ?? 'pending';

    String shareText;
    if (status == 'completed') {
      shareText =
          '🎉 Just saved KES ${roundupAmount.toStringAsFixed(2)} with Haba Haba! Every small amount counts towards my financial goals. #HabaHabaSavings #SmartSaving';
    } else {
      shareText =
          '💰 Building my savings with Haba Haba! AI-powered roundups make saving effortless. #HabaHabaSavings #FinancialGoals';
    }

    // In a real app, this would use share_plus package
    Clipboard.setData(ClipboardData(text: shareText));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Share text copied to clipboard'),
        backgroundColor: AppTheme.success,
      ),
    );
  }

  void _handleCopy(BuildContext context) {
    final roundupAmount = transaction['roundupAmount'] as double? ?? 0.0;
    final copyText = 'KES ${roundupAmount.toStringAsFixed(2)}';

    Clipboard.setData(ClipboardData(text: copyText));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Amount copied to clipboard'),
        backgroundColor: AppTheme.success,
      ),
    );
  }
}
