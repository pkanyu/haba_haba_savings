import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// PieChart breaking down spending categories with tap-to-highlight segments
class SpendingPieChartWidget extends StatefulWidget {
  const SpendingPieChartWidget({super.key});

  @override
  State<SpendingPieChartWidget> createState() => _SpendingPieChartWidgetState();
}

class _SpendingPieChartWidgetState extends State<SpendingPieChartWidget> {
  int touchedIndex = -1;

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Spending Categories',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
              ),
              CustomIconWidget(
                iconName: 'pie_chart',
                color: colorScheme.primary,
                size: 5.w,
              ),
            ],
          ),
          SizedBox(height: 3.h),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  height: 25.h,
                  child: Semantics(
                    label:
                        "Spending categories pie chart showing distribution of expenses",
                    child: PieChart(
                      _buildPieChartData(colorScheme),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 4.w),
              Expanded(
                flex: 2,
                child: _buildLegend(colorScheme),
              ),
            ],
          ),
        ],
      ),
    );
  }

  PieChartData _buildPieChartData(ColorScheme colorScheme) {
    return PieChartData(
      pieTouchData: PieTouchData(
        touchCallback: (FlTouchEvent event, pieTouchResponse) {
          setState(() {
            if (!event.isInterestedForInteractions ||
                pieTouchResponse == null ||
                pieTouchResponse.touchedSection == null) {
              touchedIndex = -1;
              return;
            }
            touchedIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
          });
        },
      ),
      borderData: FlBorderData(show: false),
      sectionsSpace: 2,
      centerSpaceRadius: 8.w,
      sections: _buildPieChartSections(colorScheme),
    );
  }

  List<PieChartSectionData> _buildPieChartSections(ColorScheme colorScheme) {
    final categories = _getSpendingCategories();

    return categories.asMap().entries.map((entry) {
      final index = entry.key;
      final category = entry.value;
      final isTouched = index == touchedIndex;
      final fontSize = isTouched ? 14.sp : 12.sp;
      final radius = isTouched ? 12.w : 10.w;

      return PieChartSectionData(
        color: category["color"] as Color,
        value: category["percentage"] as double,
        title: isTouched ? '${category["percentage"]}%' : '',
        radius: radius,
        titleStyle: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: colorScheme.onPrimary,
        ),
        badgeWidget: isTouched ? _buildBadge(category, colorScheme) : null,
        badgePositionPercentageOffset: 1.3,
      );
    }).toList();
  }

  Widget _buildBadge(Map<String, dynamic> category, ColorScheme colorScheme) {
    return Container(
      padding: EdgeInsets.all(2.w),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow,
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomIconWidget(
            iconName: category["icon"] as String,
            color: category["color"] as Color,
            size: 4.w,
          ),
          SizedBox(height: 1.w),
          Text(
            'KES ${category["amount"]}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend(ColorScheme colorScheme) {
    final categories = _getSpendingCategories();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: categories.map((category) {
        return Container(
          margin: EdgeInsets.only(bottom: 2.h),
          child: Row(
            children: [
              Container(
                width: 3.w,
                height: 3.w,
                decoration: BoxDecoration(
                  color: category["color"] as Color,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 2.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category["name"] as String,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'KES ${category["amount"]}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurface.withValues(alpha: 0.7),
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  List<Map<String, dynamic>> _getSpendingCategories() {
    return [
      {
        "name": "Food & Dining",
        "amount": "4,200",
        "percentage": 35.0,
        "color": AppTheme.primary,
        "icon": "restaurant",
      },
      {
        "name": "Transport",
        "amount": "2,800",
        "percentage": 23.0,
        "color": AppTheme.secondary,
        "icon": "directions_bus",
      },
      {
        "name": "Shopping",
        "amount": "2,100",
        "percentage": 18.0,
        "color": AppTheme.accent,
        "icon": "shopping_bag",
      },
      {
        "name": "Utilities",
        "amount": "1,500",
        "percentage": 12.0,
        "color": AppTheme.warning,
        "icon": "electrical_services",
      },
      {
        "name": "Entertainment",
        "amount": "900",
        "percentage": 8.0,
        "color": AppTheme.success,
        "icon": "movie",
      },
      {
        "name": "Others",
        "amount": "500",
        "percentage": 4.0,
        "color": AppTheme.neutralMedium,
        "icon": "more_horiz",
      },
    ];
  }
}
