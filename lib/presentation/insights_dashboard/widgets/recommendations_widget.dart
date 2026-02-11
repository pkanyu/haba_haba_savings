import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Widget displaying personalized AI recommendations
class RecommendationsWidget extends StatelessWidget {
  final List<Map<String, dynamic>> recommendations;
  final VoidCallback? onViewAll;

  const RecommendationsWidget({
    super.key,
    required this.recommendations,
    this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(1.5.w),
                    decoration: BoxDecoration(
                      color: AppTheme.accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: CustomIconWidget(
                      iconName: 'lightbulb',
                      color: AppTheme.accent,
                      size: 20,
                    ),
                  ),
                  SizedBox(width: 3.w),
                  Text(
                    'Recommendations',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: onViewAll,
                child: Text(
                  'View All',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.accent,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 2.h),

          // Recommendations list
          ...recommendations
              .take(4)
              .map((recommendation) =>
                  _buildRecommendationCard(context, recommendation))
              .toList(),
        ],
      ),
    );
  }

  Widget _buildRecommendationCard(
      BuildContext context, Map<String, dynamic> recommendation) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 2.h),
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        color: _getPriorityColor(recommendation['priority'] as String)
            .withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getPriorityColor(recommendation['priority'] as String)
              .withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with priority and category
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.5.h),
                decoration: BoxDecoration(
                  color: _getPriorityColor(recommendation['priority'] as String)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  recommendation['priority'] as String,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color:
                        _getPriorityColor(recommendation['priority'] as String),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Spacer(),
              CustomIconWidget(
                iconName:
                    _getCategoryIcon(recommendation['category'] as String),
                color: _getPriorityColor(recommendation['priority'] as String),
                size: 20,
              ),
            ],
          ),
          SizedBox(height: 1.h),

          // Title and description
          Text(
            recommendation['title'] as String,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          SizedBox(height: 0.5.h),
          Text(
            recommendation['description'] as String,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.7),
              height: 1.4,
            ),
          ),
          SizedBox(height: 1.h),

          // Impact and action
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.5.h),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomIconWidget(
                      iconName: 'trending_up',
                      color: AppTheme.success,
                      size: 14,
                    ),
                    SizedBox(width: 1.w),
                    Text(
                      recommendation['impact'] as String,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.success,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () =>
                    _handleRecommendationAction(context, recommendation),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
                  decoration: BoxDecoration(
                    color: AppTheme.accent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Apply',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTheme.surface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return AppTheme.error;
      case 'medium':
        return AppTheme.warning;
      case 'low':
        return AppTheme.success;
      default:
        return AppTheme.neutralMedium;
    }
  }

  String _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'savings':
        return 'savings';
      case 'spending':
        return 'trending_down';
      case 'goals':
        return 'flag';
      case 'ai':
        return 'smart_toy';
      default:
        return 'lightbulb';
    }
  }

  void _handleRecommendationAction(
      BuildContext context, Map<String, dynamic> recommendation) {
    // Handle recommendation action based on type
    final category = recommendation['category'] as String;
    switch (category.toLowerCase()) {
      case 'savings':
        Navigator.pushNamed(context, '/main-dashboard');
        break;
      case 'spending':
        Navigator.pushNamed(context, '/analytics-dashboard');
        break;
      case 'goals':
        Navigator.pushNamed(context, '/main-dashboard');
        break;
      default:
        Navigator.pushNamed(context, '/insights-dashboard');
        break;
    }
  }
}
