import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Widget displaying key metrics cards with trend indicators
class MetricsCardsWidget extends StatelessWidget {
  const MetricsCardsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Mock metrics data
    final List<Map<String, dynamic>> metricsData = [
      {
        "title": "Total Saved",
        "value": "KES 12,450.00",
        "trend": "+15.2%",
        "isPositive": true,
        "icon": "savings",
        "subtitle": "This month"
      },
      {
        "title": "Daily Average",
        "value": "KES 45.30",
        "trend": "+8.7%",
        "isPositive": true,
        "icon": "trending_up",
        "subtitle": "Roundup amount"
      },
      {
        "title": "Savings Rate",
        "value": "23.5%",
        "trend": "-2.1%",
        "isPositive": false,
        "icon": "percent",
        "subtitle": "Of transactions"
      }
    ];

    return Container(
      height: 16.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 4.w),
        itemCount: metricsData.length,
        separatorBuilder: (context, index) => SizedBox(width: 3.w),
        itemBuilder: (context, index) {
          final metric = metricsData[index];
          return _buildMetricCard(context, metric, colorScheme);
        },
      ),
    );
  }

  Widget _buildMetricCard(BuildContext context, Map<String, dynamic> metric,
      ColorScheme colorScheme) {
    final isPositive = metric["isPositive"] as bool;
    final trendColor = isPositive ? AppTheme.success : AppTheme.error;

    return Container(
      width: 42.w,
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CustomIconWidget(
                iconName: metric["icon"] as String,
                color: colorScheme.primary,
                size: 6.w,
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.w),
                decoration: BoxDecoration(
                  color: trendColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomIconWidget(
                      iconName: isPositive ? "trending_up" : "trending_down",
                      color: trendColor,
                      size: 3.w,
                    ),
                    SizedBox(width: 1.w),
                    Text(
                      metric["trend"] as String,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: trendColor,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                metric["value"] as String,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 0.5.h),
              Text(
                metric["title"] as String,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                metric["subtitle"] as String,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
