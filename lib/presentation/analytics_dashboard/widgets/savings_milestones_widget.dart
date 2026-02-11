import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Savings milestones timeline with achievement badges and progress indicators
class SavingsMilestonesWidget extends StatelessWidget {
  const SavingsMilestonesWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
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
          Row(
            children: [
              CustomIconWidget(
                iconName: 'flag',
                color: AppTheme.warning,
                size: 6.w,
              ),
              SizedBox(width: 2.w),
              Text(
                'Savings Milestones',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
              ),
            ],
          ),
          SizedBox(height: 3.h),
          ..._getMilestones()
              .map((milestone) => _buildMilestoneItem(
                    context,
                    colorScheme,
                    milestone,
                  ))
              .toList(),
        ],
      ),
    );
  }

  Widget _buildMilestoneItem(
    BuildContext context,
    ColorScheme colorScheme,
    Map<String, dynamic> milestone,
  ) {
    final isAchieved = milestone["isAchieved"] as bool;
    final progress = milestone["progress"] as double;

    return Container(
      margin: EdgeInsets.only(bottom: 3.h),
      child: Row(
        children: [
          // Timeline indicator
          Column(
            children: [
              Container(
                width: 8.w,
                height: 8.w,
                decoration: BoxDecoration(
                  color: isAchieved
                      ? AppTheme.success
                      : progress > 0
                          ? AppTheme.warning
                          : colorScheme.outline.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colorScheme.surface,
                    width: 2,
                  ),
                ),
                child: isAchieved
                    ? CustomIconWidget(
                        iconName: 'check',
                        color: Colors.white,
                        size: 4.w,
                      )
                    : progress > 0
                        ? CustomIconWidget(
                            iconName: 'schedule',
                            color: Colors.white,
                            size: 4.w,
                          )
                        : CustomIconWidget(
                            iconName: 'radio_button_unchecked',
                            color: colorScheme.outline,
                            size: 4.w,
                          ),
              ),
              if (milestone != _getMilestones().last)
                Container(
                  width: 2,
                  height: 4.h,
                  color: colorScheme.outline.withValues(alpha: 0.2),
                ),
            ],
          ),
          SizedBox(width: 4.w),
          // Milestone content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        milestone["title"] as String,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isAchieved
                                  ? AppTheme.success
                                  : colorScheme.onSurface,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isAchieved)
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 2.w, vertical: 1.w),
                        decoration: BoxDecoration(
                          color: AppTheme.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CustomIconWidget(
                              iconName: 'emoji_events',
                              color: AppTheme.success,
                              size: 3.w,
                            ),
                            SizedBox(width: 1.w),
                            Text(
                              'Achieved',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: AppTheme.success,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                SizedBox(height: 1.h),
                Text(
                  milestone["description"] as String,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                ),
                if (!isAchieved && progress > 0) ...[
                  SizedBox(height: 1.h),
                  Row(
                    children: [
                      Expanded(
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor:
                              colorScheme.outline.withValues(alpha: 0.2),
                          valueColor:
                              AlwaysStoppedAnimation<Color>(AppTheme.warning),
                          minHeight: 1.w,
                        ),
                      ),
                      SizedBox(width: 2.w),
                      Text(
                        '${(progress * 100).toInt()}%',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppTheme.warning,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _getMilestones() {
    return [
      {
        "title": "First KES 1,000",
        "description":
            "Your first milestone - every journey begins with a single step!",
        "isAchieved": true,
        "progress": 1.0,
        "targetAmount": 1000,
      },
      {
        "title": "KES 5,000 Saved",
        "description": "Building momentum with consistent roundup savings.",
        "isAchieved": true,
        "progress": 1.0,
        "targetAmount": 5000,
      },
      {
        "title": "KES 10,000 Goal",
        "description": "Halfway to your emergency fund target - keep it up!",
        "isAchieved": true,
        "progress": 1.0,
        "targetAmount": 10000,
      },
      {
        "title": "KES 20,000 Target",
        "description":
            "Your next major milestone - 62% complete based on current trends.",
        "isAchieved": false,
        "progress": 0.62,
        "targetAmount": 20000,
      },
      {
        "title": "KES 50,000 Dream",
        "description":
            "The ultimate savings goal - your financial security foundation.",
        "isAchieved": false,
        "progress": 0.0,
        "targetAmount": 50000,
      },
    ];
  }
}
