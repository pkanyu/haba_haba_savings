import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Greeting header widget displaying user welcome message and savings total
class GreetingHeaderWidget extends StatelessWidget {
  final String userName;
  final double totalSavings;
  final bool isDemoMode;
  final VoidCallback? onDemoModeToggle;

  const GreetingHeaderWidget({
    super.key,
    required this.userName,
    required this.totalSavings,
    required this.isDemoMode,
    this.onDemoModeToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Good ${_getTimeOfDay()}, $userName',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w400,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 0.5.h),
                    Text(
                      'KES ${totalSavings.toStringAsFixed(2)}',
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 28.sp,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Total Saved',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              _buildDemoModeToggle(context),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDemoModeToggle(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GestureDetector(
      onTap: onDemoModeToggle,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
        decoration: BoxDecoration(
          color: isDemoMode
              ? AppTheme.warning.withValues(alpha: 0.1)
              : AppTheme.success.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDemoMode ? AppTheme.warning : AppTheme.success,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomIconWidget(
              iconName: isDemoMode ? 'science' : 'verified',
              color: isDemoMode ? AppTheme.warning : AppTheme.success,
              size: 16,
            ),
            SizedBox(width: 1.w),
            Text(
              isDemoMode ? 'Demo' : 'Live',
              style: theme.textTheme.labelSmall?.copyWith(
                color: isDemoMode ? AppTheme.warning : AppTheme.success,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getTimeOfDay() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }
}
