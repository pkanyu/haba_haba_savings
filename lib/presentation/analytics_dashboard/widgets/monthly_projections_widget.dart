import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

import '../../../core/app_export.dart';

/// Monthly projections using bar charts with optimistic/realistic scenarios
class MonthlyProjectionsWidget extends StatelessWidget {
  const MonthlyProjectionsWidget({super.key});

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
                iconName: 'bar_chart',
                color: AppTheme.accent,
                size: 6.w,
              ),
              SizedBox(width: 2.w),
              Text(
                'Monthly Projections',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          _buildLegend(context, colorScheme),
          SizedBox(height: 2.h),
          Container(
            height: 25.h,
            child: Semantics(
              label:
                  "Monthly savings projections bar chart showing realistic and optimistic scenarios",
              child: BarChart(
                _buildBarChartData(colorScheme),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend(BuildContext context, ColorScheme colorScheme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildLegendItem(context, colorScheme, 'Realistic', AppTheme.primary),
        SizedBox(width: 6.w),
        _buildLegendItem(context, colorScheme, 'Optimistic', AppTheme.success),
      ],
    );
  }

  Widget _buildLegendItem(BuildContext context, ColorScheme colorScheme,
      String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 3.w,
          height: 3.w,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        SizedBox(width: 2.w),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.8),
              ),
        ),
      ],
    );
  }

  BarChartData _buildBarChartData(ColorScheme colorScheme) {
    return BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: 2000,
      barTouchData: BarTouchData(
        enabled: true,
        touchTooltipData: BarTouchTooltipData(
          tooltipBgColor: colorScheme.inverseSurface,
          tooltipRoundedRadius: 8,
          getTooltipItem: (group, groupIndex, rod, rodIndex) {
            final scenario = rodIndex == 0 ? 'Realistic' : 'Optimistic';
            return BarTooltipItem(
              '$scenario\nKES ${rod.toY.toInt()}',
              TextStyle(
                color: colorScheme.onInverseSurface,
                fontWeight: FontWeight.w600,
                fontSize: 12.sp,
              ),
            );
          },
        ),
      ),
      titlesData: FlTitlesData(
        show: true,
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        topTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              final months = ['Nov', 'Dec', 'Jan', 'Feb', 'Mar', 'Apr'];
              return Text(
                value.toInt() < months.length ? months[value.toInt()] : '',
                style: TextStyle(
                  color: colorScheme.onSurface.withValues(alpha: 0.6),
                  fontSize: 12,
                ),
              );
            },
            reservedSize: 30,
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 500,
            getTitlesWidget: (value, meta) {
              return Text(
                '${(value / 1000).toStringAsFixed(1)}K',
                style: TextStyle(
                  color: colorScheme.onSurface.withValues(alpha: 0.6),
                  fontSize: 12,
                ),
              );
            },
            reservedSize: 40,
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      barGroups: _getBarGroups(),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: 500,
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: colorScheme.outline.withValues(alpha: 0.1),
            strokeWidth: 1,
          );
        },
      ),
    );
  }

  List<BarChartGroupData> _getBarGroups() {
    final realisticData = [1200, 1350, 1400, 1500, 1600, 1700];
    final optimisticData = [1500, 1650, 1750, 1850, 1950, 2000];

    return List.generate(6, (index) {
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: realisticData[index].toDouble(),
            color: AppTheme.primary,
            width: 4.w,
            borderRadius: BorderRadius.circular(2),
          ),
          BarChartRodData(
            toY: optimisticData[index].toDouble(),
            color: AppTheme.success,
            width: 4.w,
            borderRadius: BorderRadius.circular(2),
          ),
        ],
        barsSpace: 1.w,
      );
    });
  }
}