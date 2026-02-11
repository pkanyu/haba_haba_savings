import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Achievement gallery displaying earned badges with unlock animations
class AchievementGalleryWidget extends StatelessWidget {
  const AchievementGalleryWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CustomIconWidget(
                    iconName: 'emoji_events',
                    color: AppTheme.warning,
                    size: 6.w,
                  ),
                  SizedBox(width: 2.w),
                  Text(
                    'Achievements',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () =>
                    Navigator.pushNamed(context, '/insights-dashboard'),
                child: Text(
                  'View All',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          Container(
            height: 20.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 2.w),
              itemCount: _getAchievements().length,
              separatorBuilder: (context, index) => SizedBox(width: 3.w),
              itemBuilder: (context, index) {
                final achievement = _getAchievements()[index];
                return _buildAchievementBadge(
                    context, colorScheme, achievement);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementBadge(
    BuildContext context,
    ColorScheme colorScheme,
    Map<String, dynamic> achievement,
  ) {
    final isUnlocked = achievement["isUnlocked"] as bool;

    return GestureDetector(
      onTap: () => _showAchievementDetails(context, achievement),
      child: Container(
        width: 32.w,
        padding: EdgeInsets.all(3.w),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isUnlocked
                ? (achievement["color"] as Color).withValues(alpha: 0.3)
                : colorScheme.outline.withValues(alpha: 0.2),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: isUnlocked
                  ? (achievement["color"] as Color).withValues(alpha: 0.1)
                  : colorScheme.shadow,
              blurRadius: isUnlocked ? 8 : 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 16.w,
              height: 16.w,
              decoration: BoxDecoration(
                color: isUnlocked
                    ? (achievement["color"] as Color).withValues(alpha: 0.1)
                    : colorScheme.outline.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: CustomIconWidget(
                iconName: achievement["icon"] as String,
                color: isUnlocked
                    ? achievement["color"] as Color
                    : colorScheme.outline.withValues(alpha: 0.5),
                size: 8.w,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              achievement["title"] as String,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isUnlocked
                        ? colorScheme.onSurface
                        : colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (isUnlocked) ...[
              SizedBox(height: 1.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 0.5.h),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Unlocked',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppTheme.success,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showAchievementDetails(
      BuildContext context, Map<String, dynamic> achievement) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            CustomIconWidget(
              iconName: achievement["icon"] as String,
              color: achievement["color"] as Color,
              size: 6.w,
            ),
            SizedBox(width: 3.w),
            Expanded(
              child: Text(
                achievement["title"] as String,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              achievement["description"] as String,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (achievement["isUnlocked"] as bool) ...[
              SizedBox(height: 2.h),
              Container(
                padding: EdgeInsets.all(3.w),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    CustomIconWidget(
                      iconName: 'check_circle',
                      color: AppTheme.success,
                      size: 5.w,
                    ),
                    SizedBox(width: 2.w),
                    Text(
                      'Achievement Unlocked!',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppTheme.success,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close'),
          ),
          if (achievement["isUnlocked"] as bool)
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                // Share achievement functionality would go here
              },
              child: Text('Share'),
            ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _getAchievements() {
    return [
      {
        "title": "First Steps",
        "description":
            "Completed your first roundup transaction and started your savings journey.",
        "icon": "footprint",
        "color": AppTheme.success,
        "isUnlocked": true,
      },
      {
        "title": "Streak Master",
        "description":
            "Maintained a 7-day consecutive savings streak through roundups.",
        "icon": "local_fire_department",
        "color": AppTheme.warning,
        "isUnlocked": true,
      },
      {
        "title": "Goal Crusher",
        "description":
            "Reached your first KES 1,000 savings milestone ahead of schedule.",
        "icon": "emoji_events",
        "color": AppTheme.primary,
        "isUnlocked": true,
      },
      {
        "title": "Smart Saver",
        "description":
            "Optimized your roundup settings and increased monthly savings by 25%.",
        "icon": "psychology",
        "color": AppTheme.secondary,
        "isUnlocked": false,
      },
      {
        "title": "Consistency King",
        "description": "Maintained regular savings for 30 consecutive days.",
        "icon": "schedule",
        "color": AppTheme.accent,
        "isUnlocked": false,
      },
    ];
  }
}
