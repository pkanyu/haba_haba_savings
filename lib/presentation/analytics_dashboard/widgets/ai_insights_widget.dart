import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// AI Insights section with personality analysis and recommendations
class AIInsightsWidget extends StatelessWidget {
  const AIInsightsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CustomIconWidget(
                iconName: 'psychology',
                color: AppTheme.secondary,
                size: 6.w,
              ),
              SizedBox(width: 2.w),
              Text(
                'AI Insights',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          _buildInsightCard(
            context,
            colorScheme,
            'Spending Personality',
            'You\'re a "Balanced Saver" - you maintain good spending discipline while enjoying occasional treats. Your roundup savings show consistent growth patterns.',
            'lightbulb',
            AppTheme.secondary.withValues(alpha: 0.1),
          ),
          SizedBox(height: 2.h),
          _buildInsightCard(
            context,
            colorScheme,
            'Optimization Strategy',
            'Consider increasing your roundup aggression to "Balanced" mode. This could boost your monthly savings by an estimated KES 850 without impacting your lifestyle.',
            'trending_up',
            AppTheme.success.withValues(alpha: 0.1),
          ),
          SizedBox(height: 2.h),
          _buildInsightCard(
            context,
            colorScheme,
            'Future Prediction',
            'Based on your current patterns, you\'re on track to save KES 18,500 by year-end. Your weekend spending tends to be 40% higher - perfect for roundup opportunities.',
            'auto_graph',
            AppTheme.accent.withValues(alpha: 0.1),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightCard(
    BuildContext context,
    ColorScheme colorScheme,
    String title,
    String description,
    String iconName,
    Color backgroundColor,
  ) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: backgroundColor.withValues(alpha: 0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow,
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(2.w),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: CustomIconWidget(
                  iconName: iconName,
                  color: _getIconColor(iconName),
                  size: 5.w,
                ),
              ),
              SizedBox(width: 3.w),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          Text(
            description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.8),
                  height: 1.5,
                ),
          ),
        ],
      ),
    );
  }

  Color _getIconColor(String iconName) {
    switch (iconName) {
      case 'lightbulb':
        return AppTheme.secondary;
      case 'trending_up':
        return AppTheme.success;
      case 'auto_graph':
        return AppTheme.accent;
      default:
        return AppTheme.primary;
    }
  }
}
