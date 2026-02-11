import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Timeline widget showing transaction processing steps
class TransactionTimelineWidget extends StatelessWidget {
  final Map<String, dynamic> transaction;

  const TransactionTimelineWidget({
    super.key,
    required this.transaction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final status = (transaction['status'] as String?) ?? 'pending';
    final timelineSteps = _getTimelineSteps(status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Processing Timeline',
          style: GoogleFonts.inter(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        SizedBox(height: 2.h),
        ...timelineSteps.asMap().entries.map((entry) {
          final index = entry.key;
          final step = entry.value;
          final isLast = index == timelineSteps.length - 1;

          return _buildTimelineStep(
            context,
            step,
            isLast,
            colorScheme,
          );
        }).toList(),
      ],
    );
  }

  Widget _buildTimelineStep(
    BuildContext context,
    Map<String, dynamic> step,
    bool isLast,
    ColorScheme colorScheme,
  ) {
    final isCompleted = step['completed'] as bool;
    final title = step['title'] as String;
    final subtitle = step['subtitle'] as String;
    final timestamp = step['timestamp'] as String?;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isCompleted
                    ? AppTheme.success
                    : colorScheme.outline.withValues(alpha: 0.3),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isCompleted
                      ? AppTheme.success
                      : colorScheme.outline.withValues(alpha: 0.5),
                  width: 2,
                ),
              ),
              child: isCompleted
                  ? CustomIconWidget(
                      iconName: 'check',
                      color: Colors.white,
                      size: 14,
                    )
                  : Container(),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 4.h,
                color: isCompleted
                    ? AppTheme.success.withValues(alpha: 0.3)
                    : colorScheme.outline.withValues(alpha: 0.2),
              ),
          ],
        ),
        SizedBox(width: 3.w),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 2.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: isCompleted
                        ? colorScheme.onSurface
                        : colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                SizedBox(height: 0.5.h),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w400,
                    color: colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                if (timestamp != null && isCompleted) ...[
                  SizedBox(height: 0.5.h),
                  Text(
                    timestamp,
                    style: GoogleFonts.inter(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w400,
                      color: colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Map<String, dynamic>> _getTimelineSteps(String status) {
    final now = DateTime.now();
    final baseSteps = [
      {
        'title': 'Transaction Detected',
        'subtitle': 'M-Pesa transaction identified for roundup',
        'completed': true,
        'timestamp':
            '${now.subtract(const Duration(minutes: 5)).hour.toString().padLeft(2, '0')}:${now.subtract(const Duration(minutes: 5)).minute.toString().padLeft(2, '0')}',
      },
      {
        'title': 'AI Analysis',
        'subtitle': 'Roundup amount calculated based on spending pattern',
        'completed': true,
        'timestamp':
            '${now.subtract(const Duration(minutes: 4)).hour.toString().padLeft(2, '0')}:${now.subtract(const Duration(minutes: 4)).minute.toString().padLeft(2, '0')}',
      },
      {
        'title': 'Payment Processing',
        'subtitle': 'Paystack processing roundup payment',
        'completed': status == 'completed',
        'timestamp': status == 'completed'
            ? '${now.subtract(const Duration(minutes: 2)).hour.toString().padLeft(2, '0')}:${now.subtract(const Duration(minutes: 2)).minute.toString().padLeft(2, '0')}'
            : null,
      },
    ];

    if (status == 'completed') {
      baseSteps.add({
        'title': 'Savings Updated',
        'subtitle': 'Amount added to your savings goal',
        'completed': true,
        'timestamp':
            '${now.subtract(const Duration(minutes: 1)).hour.toString().padLeft(2, '0')}:${now.subtract(const Duration(minutes: 1)).minute.toString().padLeft(2, '0')}',
      });
    } else if (status == 'failed') {
      baseSteps[2] = {
        'title': 'Payment Failed',
        'subtitle': 'Transaction could not be processed',
        'completed': false,
        'timestamp': null,
      };
    }

    return baseSteps;
  }
}
