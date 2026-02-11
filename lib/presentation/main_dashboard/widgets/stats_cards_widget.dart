import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Enhanced stats cards showing key savings metrics
class StatsCardsWidget extends StatelessWidget {
  final double totalSaved;
  final int currentStreak;
  final double monthlyRoundups;
  final VoidCallback? onTotalSavedTap;
  final VoidCallback? onStreakTap;
  final VoidCallback? onRoundupsTap;

  const StatsCardsWidget({
    super.key,
    required this.totalSaved,
    required this.currentStreak,
    required this.monthlyRoundups,
    this.onTotalSavedTap,
    this.onStreakTap,
    this.onRoundupsTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              context,
              title: 'Total Saved',
              value: 'KES ${totalSaved.toStringAsFixed(0)}',
              icon: 'savings',
              color: AppTheme.primary,
              onTap: onTotalSavedTap,
            ),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: _buildStatCard(
              context,
              title: 'Streak',
              value: '$currentStreak days',
              icon: 'local_fire_department',
              color: AppTheme.warning,
              onTap: onStreakTap,
            ),
          ),
          SizedBox(width: 3.w),
          Expanded(
            child: _buildStatCard(
              context,
              title: 'This Month',
              value: 'KES ${monthlyRoundups.toStringAsFixed(0)}',
              icon: 'trending_up',
              color: AppTheme.secondary,
              onTap: onRoundupsTap,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    required String icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.all(2.w),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: CustomIconWidget(
                iconName: icon,
                color: color,
                size: 20,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 16.sp,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 0.5.h),
            Text(
              title,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
