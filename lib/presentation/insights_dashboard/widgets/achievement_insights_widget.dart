import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Widget displaying achievement insights with animated progress rings
class AchievementInsightsWidget extends StatefulWidget {
  final List<Map<String, dynamic>> achievements;
  final VoidCallback? onViewAll;

  const AchievementInsightsWidget({
    super.key,
    required this.achievements,
    this.onViewAll,
  });

  @override
  State<AchievementInsightsWidget> createState() =>
      _AchievementInsightsWidgetState();
}

class _AchievementInsightsWidgetState extends State<AchievementInsightsWidget>
    with TickerProviderStateMixin {
  late List<AnimationController> _progressControllers;
  late List<Animation<double>> _progressAnimations;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    _progressControllers = widget.achievements.map((achievement) {
      return AnimationController(
        duration: const Duration(milliseconds: 1500),
        vsync: this,
      );
    }).toList();

    _progressAnimations = _progressControllers.map((controller) {
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: controller, curve: Curves.easeOutCubic),
      );
    }).toList();

    // Start animations with staggered delay
    for (int i = 0; i < _progressControllers.length; i++) {
      Future.delayed(Duration(milliseconds: i * 200), () {
        if (mounted) {
          _progressControllers[i].forward();
        }
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _progressControllers) {
      controller.dispose();
    }
    super.dispose();
  }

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
                      color: AppTheme.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: CustomIconWidget(
                      iconName: 'emoji_events',
                      color: AppTheme.success,
                      size: 20,
                    ),
                  ),
                  SizedBox(width: 3.w),
                  Text(
                    'Achievement Insights',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: widget.onViewAll,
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

          // Achievements grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 3.w,
              mainAxisSpacing: 2.h,
              childAspectRatio: 1.1,
            ),
            itemCount: widget.achievements.length,
            itemBuilder: (context, index) {
              return _buildAchievementCard(
                  context, widget.achievements[index], index);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementCard(
      BuildContext context, Map<String, dynamic> achievement, int index) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final progress = (achievement['progress'] as double) / 100;
    final isCompleted = achievement['completed'] as bool;

    return Container(
      padding: EdgeInsets.all(3.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _getAchievementColor(achievement['category'] as String)
                .withValues(alpha: 0.1),
            _getAchievementColor(achievement['category'] as String)
                .withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getAchievementColor(achievement['category'] as String)
              .withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // Progress ring with icon
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 15.w,
                height: 15.w,
                child: AnimatedBuilder(
                  animation: _progressAnimations[index],
                  builder: (context, child) {
                    return CircularProgressIndicator(
                      value: _progressAnimations[index].value * progress,
                      strokeWidth: 3,
                      backgroundColor:
                          colorScheme.outline.withValues(alpha: 0.2),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _getAchievementColor(achievement['category'] as String),
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: EdgeInsets.all(2.w),
                decoration: BoxDecoration(
                  color: _getAchievementColor(achievement['category'] as String)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: CustomIconWidget(
                  iconName:
                      _getAchievementIcon(achievement['category'] as String),
                  color:
                      _getAchievementColor(achievement['category'] as String),
                  size: 20,
                ),
              ),
              if (isCompleted)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: EdgeInsets.all(0.5.w),
                    decoration: BoxDecoration(
                      color: AppTheme.success,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: CustomIconWidget(
                      iconName: 'check',
                      color: AppTheme.surface,
                      size: 12,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 1.h),

          // Achievement title
          Text(
            achievement['title'] as String,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 0.5.h),

          // Progress text
          Text(
            isCompleted
                ? 'Completed!'
                : '${(achievement['progress'] as double).toInt()}% complete',
            style: theme.textTheme.bodySmall?.copyWith(
              color: isCompleted
                  ? AppTheme.success
                  : colorScheme.onSurface.withValues(alpha: 0.6),
              fontWeight: isCompleted ? FontWeight.w600 : FontWeight.w400,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Color _getAchievementColor(String category) {
    switch (category.toLowerCase()) {
      case 'savings':
        return AppTheme.primary;
      case 'streak':
        return AppTheme.warning;
      case 'milestone':
        return AppTheme.success;
      case 'goal':
        return AppTheme.accent;
      default:
        return AppTheme.neutralMedium;
    }
  }

  String _getAchievementIcon(String category) {
    switch (category.toLowerCase()) {
      case 'savings':
        return 'savings';
      case 'streak':
        return 'local_fire_department';
      case 'milestone':
        return 'flag';
      case 'goal':
        return 'star';
      default:
        return 'emoji_events';
    }
  }
}
