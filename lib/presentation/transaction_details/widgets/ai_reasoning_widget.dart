import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Widget displaying AI reasoning and personality insights
class AiReasoningWidget extends StatelessWidget {
  final Map<String, dynamic> transaction;

  const AiReasoningWidget({
    super.key,
    required this.transaction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final aiData = transaction['aiAnalysis'] as Map<String, dynamic>? ?? {};
    final aggressionLevel = aiData['aggressionLevel'] as String? ?? 'balanced';
    final reasoning = aiData['reasoning'] as String? ??
        'Standard roundup calculation applied';
    final personalityInsight = aiData['personalityInsight'] as String? ??
        'Building consistent saving habits';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: EdgeInsets.all(2.w),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.secondary,
                    AppTheme.secondary.withValues(alpha: 0.8)
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: CustomIconWidget(
                iconName: 'psychology',
                color: Colors.white,
                size: 20,
              ),
            ),
            SizedBox(width: 3.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Analysis',
                    style: GoogleFonts.inter(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    'Powered by Haba Haba Intelligence',
                    style: GoogleFonts.inter(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w400,
                      color: AppTheme.secondary,
                    ),
                  ),
                ],
              ),
            ),
            _buildAggressionBadge(aggressionLevel, colorScheme),
          ],
        ),
        SizedBox(height: 3.h),
        _buildReasoningCard(reasoning, colorScheme),
        SizedBox(height: 2.h),
        _buildPersonalityInsightCard(personalityInsight, colorScheme),
        SizedBox(height: 2.h),
        _buildCalculationBreakdown(colorScheme),
      ],
    );
  }

  Widget _buildAggressionBadge(String level, ColorScheme colorScheme) {
    Color badgeColor;
    String displayText;

    switch (level.toLowerCase()) {
      case 'conservative':
        badgeColor = AppTheme.success;
        displayText = 'Conservative';
        break;
      case 'aggressive':
        badgeColor = AppTheme.warning;
        displayText = 'Aggressive';
        break;
      case 'balanced':
      default:
        badgeColor = AppTheme.secondary;
        displayText = 'Balanced';
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.5.h),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: badgeColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Text(
        displayText,
        style: GoogleFonts.inter(
          fontSize: 10.sp,
          fontWeight: FontWeight.w600,
          color: badgeColor,
        ),
      ),
    );
  }

  Widget _buildReasoningCard(String reasoning, ColorScheme colorScheme) {
    return Container(
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: AppTheme.secondary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.secondary.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CustomIconWidget(
                iconName: 'lightbulb_outline',
                color: AppTheme.secondary,
                size: 16,
              ),
              SizedBox(width: 2.w),
              Text(
                'AI Reasoning',
                style: GoogleFonts.inter(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.secondary,
                ),
              ),
            ],
          ),
          SizedBox(height: 1.h),
          Text(
            reasoning,
            style: GoogleFonts.inter(
              fontSize: 12.sp,
              fontWeight: FontWeight.w400,
              color: colorScheme.onSurface.withValues(alpha: 0.8),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalityInsightCard(String insight, ColorScheme colorScheme) {
    return Container(
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: AppTheme.accent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.accent.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CustomIconWidget(
                iconName: 'insights',
                color: AppTheme.accent,
                size: 16,
              ),
              SizedBox(width: 2.w),
              Text(
                'Personality Insight',
                style: GoogleFonts.inter(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.accent,
                ),
              ),
            ],
          ),
          SizedBox(height: 1.h),
          Text(
            insight,
            style: GoogleFonts.inter(
              fontSize: 12.sp,
              fontWeight: FontWeight.w400,
              color: colorScheme.onSurface.withValues(alpha: 0.8),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalculationBreakdown(ColorScheme colorScheme) {
    final originalAmount = transaction['originalAmount'] as double? ?? 0.0;
    final roundupAmount = transaction['roundupAmount'] as double? ?? 0.0;
    final roundedTo = transaction['roundedTo'] as double? ?? 0.0;

    return Container(
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.outline.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Calculation Breakdown',
            style: GoogleFonts.inter(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          SizedBox(height: 2.h),
          _buildCalculationRow('Original Amount',
              'KES ${originalAmount.toStringAsFixed(2)}', colorScheme),
          SizedBox(height: 1.h),
          _buildCalculationRow(
              'Rounded To', 'KES ${roundedTo.toStringAsFixed(2)}', colorScheme),
          SizedBox(height: 1.h),
          Divider(color: colorScheme.outline.withValues(alpha: 0.2)),
          SizedBox(height: 1.h),
          _buildCalculationRow('Roundup Amount',
              'KES ${roundupAmount.toStringAsFixed(2)}', colorScheme,
              isTotal: true),
        ],
      ),
    );
  }

  Widget _buildCalculationRow(
      String label, String value, ColorScheme colorScheme,
      {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11.sp,
            fontWeight: isTotal ? FontWeight.w600 : FontWeight.w400,
            color: isTotal
                ? colorScheme.onSurface
                : colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 11.sp,
            fontWeight: FontWeight.w600,
            color: isTotal ? AppTheme.success : colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
